import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '/events/ny_events.dart';
import '/helpers/ny_helpers.dart';
import '/nylo.dart';
import '/screenshot/src/screenshot.dart';
import 'driver/native_screen_policy_driver.dart';
import 'driver/screen_policy_driver.dart';
import 'privacy_view_reason.dart';
import 'screen_capture.dart';
import 'screen_policy.dart';

/// Combines visible policies into a single native request and dispatches
/// capture events to pages, policies and app listeners.
///
/// Internal to Nylo. Apps use [ScreenPolicy], `.screenPolicy()` on routes,
/// and `ScreenPolicyScope`.
class ScreenPolicyController with WidgetsBindingObserver {
  ScreenPolicyController._();

  /// The app's controller.
  static final ScreenPolicyController instance = ScreenPolicyController._();

  /// How long navigation waits for the phone to confirm a block.
  static const Duration confirmTimeout = Duration(seconds: 1);

  /// Screenshot reports within this interval count as one capture.
  static const Duration duplicateWindow = Duration(seconds: 1);

  ScreenPolicyDriver _driver = NativeScreenPolicyDriver();

  /// The connection to the phone. Tests swap in a fake.
  ScreenPolicyDriver get driver => _driver;

  set driver(ScreenPolicyDriver value) {
    _captures?.cancel();
    _captures = null;
    _driver = value;
    _sent = null;
    _blocking = false;
    _capabilities = null;
    _detectingSent = null;
    if (_holds.isNotEmpty || _detectCaptures) _start();
    _scheduleSync();
    _syncDetecting();
  }

  /// The app's policy, from `configure(screenPolicy:)`.
  ScreenPolicy? appPolicy;

  /// Called for every capture, after pages and listeners.
  void Function(ScreenCapture capture)? onCapture;

  bool _detectCaptures = false;

  /// Whether captures are reported to the app.
  bool get detectCaptures => _detectCaptures;

  set detectCaptures(bool value) {
    _detectCaptures = value;
    if (value) _start();
    _syncDetecting();
  }

  bool _allowIos = true;

  /// See [ScreenPolicy.allowIosScreenshotBlocking].
  bool get allowIosScreenshotBlocking => _allowIos;

  set allowIosScreenshotBlocking(bool value) {
    if (_allowIos == value) return;
    _allowIos = value;
    if (!value) {
      _logOnce(
        'ios-off',
        'iOS screenshot blocking is switched off. Screenshot notifications '
            'require capture detection.',
      );
    }
    _scheduleSync();
  }

  final List<ScreenPolicyHoldHandle> _holds = [];
  final List<ScreenPolicyPageHandle> _pages = [];
  int _order = 0;

  ScreenPolicyRequest _target = ScreenPolicyRequest.off;
  ScreenPolicyRequest? _sent;
  bool _blocking = false;
  bool _sending = false;
  final List<Completer<void>> _appliedWaiters = [];
  ScreenPolicyCapabilities? _capabilities;
  bool? _detectingSent;
  bool _recording = false;
  AppLifecycleState? _lifecycle;
  bool _observing = false;
  StreamSubscription<NativeScreenCapture>? _captures;
  final Map<ScreenCaptureKind, DateTime> _lastReport = {};
  final List<Completer<void>> _activeWaiters = [];
  final Set<String> _logged = {};
  Object? _pictureKey;

  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  final ValueNotifier<bool> _confirmed = ValueNotifier<bool>(true);

  /// Ticks whenever the privacy view may need to change.
  ValueListenable<int> get changes => _changes;

  /// Whether the latest request has finished, even if blocking failed.
  ValueListenable<bool> get confirmed => _confirmed;

  /// Whether a screen policy applies right now.
  bool get isActive => _visibleHolds.isNotEmpty;

  /// Whether captures now hide the page.
  bool get canBlockScreenshots => isActive && _sent == _target && _blocking;

  /// Whether a recording or mirroring is under way, as far as Nylo knows.
  bool get isRecording => _recording;

  /// The capabilities reported by the platform driver.
  ScreenPolicyCapabilities? get capabilities => _capabilities;

  /// The latest requested policy, which may still be pending.
  @visibleForTesting
  ScreenPolicyRequest get target => _target;

  static bool get _isIos =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  List<ScreenPolicyHoldHandle> get _visibleHolds {
    final List<ScreenPolicyHoldHandle> holds = _holds
        .where((h) => h._visible && screenPolicyApplies(h._policy))
        .toList();
    holds.sort((a, b) => a._order.compareTo(b._order));
    return holds;
  }

  /// Adds a hold for [policy]. It counts while [visible], until released.
  ScreenPolicyHoldHandle hold(
    ScreenPolicy policy, {
    PrivacyViewBuilder? pageView,
    bool visible = true,
  }) {
    final ScreenPolicyHoldHandle handle = ScreenPolicyHoldHandle._(
      this,
      policy,
      pageView,
    );
    _holds.add(handle);
    _start();
    handle.visible = visible;
    return handle;
  }

  /// Registers a page that hears captures while visible.
  ScreenPolicyPageHandle registerPage({
    required void Function(ScreenCapture capture) onScreenCapture,
    required ScreenPolicy? Function() policy,
  }) {
    final ScreenPolicyPageHandle handle = ScreenPolicyPageHandle._(
      this,
      onScreenCapture,
      policy,
    );
    _pages.add(handle);
    return handle;
  }

  /// Waits up to [confirmTimeout] for an in-flight policy update to finish.
  ///
  /// Completion does not guarantee that the platform blocked captures.
  /// Check [canBlockScreenshots] for the current result.
  Future<void> waitUntilApplied({String? route}) async {
    // Nothing on its way to the phone means nothing to wait for.
    if (_sent == _target || !_sending) return;
    final Completer<void> waiter = Completer<void>();
    _appliedWaiters.add(waiter);
    try {
      await waiter.future.timeout(confirmTimeout);
    } on TimeoutException {
      _logOnce(
        'timeout-${route ?? ''}',
        'The screen policy wasn\'t confirmed within ${confirmTimeout.inMilliseconds} ms, so ${route ?? 'the page'} opened without it.',
      );
    } catch (_) {}
  }

  void _start() {
    if (!_observing) {
      _observing = true;
      WidgetsBinding.instance.addObserver(this);
      _lifecycle = WidgetsBinding.instance.lifecycleState;
    }
    _captures ??= _driver.captures.listen(
      _handleNativeCapture,
      onError: (Object _) {},
    );
    if (_capabilities == null) {
      _capabilities = ScreenPolicyCapabilities.none;
      _driver
          .capabilities()
          .then((ScreenPolicyCapabilities caps) {
            _capabilities = caps;
            if (caps.isRecording && !_recording) {
              _handleNativeCapture(
                NativeScreenCapture(
                  type: ScreenCaptureKind.recordingStarted.name,
                  at: DateTime.now(),
                ),
              );
            }
          })
          .catchError((Object _) {});
    }
  }

  void _holdsChanged() {
    _scheduleSync();
    _notify();
  }

  int _toolPauses = 0;

  /// Whether a tool has temporarily suspended screen policies.
  bool get pausedForTools => _toolPauses > 0;

  /// Temporarily suspends screen policies for Playbook and Metro captures.
  ///
  /// Call the returned function in a `finally` block. Policies resume once
  /// every caller has released its pause. Release builds ignore this call.
  Future<void Function()> pauseForTools() async {
    if (kReleaseMode) return () {};
    _toolPauses++;
    _scheduleSync();
    _notify();
    await waitUntilApplied();
    bool resumed = false;
    return () {
      if (resumed) return;
      resumed = true;
      _toolPauses--;
      _scheduleSync();
      _notify();
    };
  }

  ScreenPolicyRequest _buildPolicyRequest() {
    final List<ScreenPolicyHoldHandle> holds = _visibleHolds;
    if (holds.isEmpty || pausedForTools) return ScreenPolicyRequest.off;
    final bool shots = holds.any((h) => h._policy.preventScreenshots);
    final bool recordings = holds.any((h) => h._policy.preventScreenRecording);
    return ScreenPolicyRequest(
      active: true,
      secure: shots || recordings,
      blockIos: shots && _allowIos,
      coverRecording: shots || recordings,
    );
  }

  void _scheduleSync() {
    final ScreenPolicyRequest desired = _buildPolicyRequest();
    if (desired == _target) return;
    _target = desired;
    _confirmed.value = _sent == _target;
    if (desired == ScreenPolicyRequest.off && !pausedForTools) {
      // Lift the block after this frame, so moving between two pages with
      // policies never lifts it in between.
      SchedulerBinding.instance.endOfFrame.then((_) {
        if (_target == ScreenPolicyRequest.off) _applyPendingRequest();
      });
    } else {
      _applyPendingRequest();
    }
  }

  /// Applies requests serially, picking up any changes made during each call.
  Future<void> _applyPendingRequest() async {
    if (_sending) return;
    _sending = true;
    try {
      while (_sent != _target) {
        final ScreenPolicyRequest request = _target;
        try {
          _blocking = await _driver.apply(request);
        } catch (e) {
          _blocking = false;
          _logOnce('apply-error', 'The screen policy couldn\'t be applied: $e');
        }
        _sent = request;
        _logPlatformLimitations(request);
      }
    } finally {
      _sending = false;
    }
    _confirmed.value = true;
    for (final Completer<void> waiter in _appliedWaiters) {
      if (!waiter.isCompleted) waiter.complete();
    }
    _appliedWaiters.clear();
    _notify();
  }

  void _logPlatformLimitations(ScreenPolicyRequest request) {
    if (!request.active) return;
    final List<ScreenPolicyHoldHandle> holds = _visibleHolds;
    if (_isAndroid &&
        holds.any(
          (h) =>
              h._policy.preventScreenRecording && !h._policy.preventScreenshots,
        )) {
      _logOnce(
        'android-recordings-only',
        'A screen policy blocks only recordings, but Android blocks screenshots too.',
      );
    }
    if (_isIos && request.blockIos && !_blocking) {
      final String version = _capabilities?.osVersion ?? '';
      _logOnce(
        'ios-no-block',
        'Screenshots can\'t be blocked on this iPhone${version.isEmpty ? '' : ' (iOS $version)'}: it needs iOS 27 or later and a working method. The page is covered while recording and screenshots are reported instead.',
      );
    }
  }

  void _syncDetecting() {
    final bool want = _detectCaptures;
    if (_detectingSent == want) return;
    _detectingSent = want;
    _driver.setDetecting(want).catchError((Object _) {});
    if (want && _isAndroid) {
      _driver
          .capabilities()
          .then((ScreenPolicyCapabilities caps) {
            if (!caps.canDetectScreenshots) {
              _logOnce(
                'android-capture-permission',
                'Screenshot events need this line in android/app/src/main/AndroidManifest.xml (Android 14 and later):\n<uses-permission android:name="android.permission.DETECT_SCREEN_CAPTURE" />',
              );
            }
            if (!caps.canDetectRecording) {
              _logOnce(
                'android-recording-permission',
                'Recording events need this line in android/app/src/main/AndroidManifest.xml (Android 15 and later):\n<uses-permission android:name="android.permission.DETECT_SCREEN_RECORDING" />',
              );
            }
          })
          .catchError((Object _) {});
    }
  }

  void _handleNativeCapture(NativeScreenCapture report, {bool? blocked}) {
    final ScreenCaptureKind? kind = ScreenCaptureKind.values
        .where((k) => k.name == report.type)
        .firstOrNull;
    if (kind == null) return;

    if (kind == ScreenCaptureKind.screenshot) {
      final DateTime? last = _lastReport[kind];
      if (last != null && report.at.difference(last).abs() < duplicateWindow) {
        return;
      }
      _lastReport[kind] = report.at;
    } else {
      final bool starting = kind == ScreenCaptureKind.recordingStarted;
      if (starting == _recording) return;
      _recording = starting;
      if (starting) FocusManager.instance.primaryFocus?.unfocus();
      _notify();
    }

    if (!_detectCaptures) return;
    _dispatchCapture(
      ScreenCapture(
        kind: kind,
        at: report.at,
        route: _topRoute ?? Nylo.getCurrentRouteName(),
        policyActive: isActive,
        blocked: blocked ?? (isActive && _blocking),
        appActive: _whenAppActive(),
      ),
    );
  }

  /// Reports a capture as if the phone sent it. Ignored in release builds.
  void simulateCapture(ScreenCaptureKind kind, {bool? blocked}) {
    if (kReleaseMode) return;
    _start();
    _handleNativeCapture(
      NativeScreenCapture(type: kind.name, at: DateTime.now()),
      blocked: blocked,
    );
  }

  void _dispatchCapture(ScreenCapture capture) {
    final Set<Type> called = {};

    // Handlers start in order but don't wait for each other, so a page that
    // awaits `capture.appActive` doesn't hold up the rest.
    for (final ScreenPolicyPageHandle page in _visiblePages) {
      _runCaptureHandler(() => page._onScreenCapture(capture));
      final ScreenPolicy? policy = page._policy();
      if (screenPolicyApplies(policy) && called.add(policy!.runtimeType)) {
        _runCaptureHandler(() => policy.onCapture(capture));
      }
    }
    for (final ScreenPolicyHoldHandle hold in _visibleHolds.reversed) {
      if (called.add(hold._policy.runtimeType)) {
        _runCaptureHandler(() => hold._policy.onCapture(capture));
      }
    }
    _runCaptureHandler(
      () => NyEventBus().broadcast(ScreenCaptureEvent(), {'capture': capture}),
    );
    final void Function(ScreenCapture)? app = onCapture;
    if (app != null) _runCaptureHandler(() => app(capture));
  }

  void _runCaptureHandler(FutureOr<void> Function() handler) {
    void report(Object e, StackTrace stack) =>
        NyLogger.error('A screen capture handler failed: $e\n$stack');
    try {
      final FutureOr<void> result = handler();
      if (result is Future<void>) result.catchError(report);
    } catch (e, stack) {
      report(e, stack);
    }
  }

  /// Visible pages ordered from most recently shown to least recently shown.
  List<ScreenPolicyPageHandle> get _visiblePages =>
      _pages.where((page) => page._visible).toList()
        ..sort((a, b) => b._order.compareTo(a._order));

  /// The first named route among the visible pages.
  String? get _topRoute {
    for (final ScreenPolicyPageHandle page in _visiblePages) {
      if (page.route != null) return page.route;
    }
    return null;
  }

  Future<void> _whenAppActive() {
    if (_lifecycle == null || _lifecycle == AppLifecycleState.resumed) {
      return Future<void>.value();
    }
    final Completer<void> waiter = Completer<void>();
    _activeWaiters.add(waiter);
    return waiter.future;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    if (state == AppLifecycleState.resumed) {
      for (final Completer<void> waiter in _activeWaiters) {
        if (!waiter.isCompleted) waiter.complete();
      }
      _activeWaiters.clear();
    }
    _notify();
  }

  /// Why the privacy view should show now, or null if it shouldn't.
  PrivacyViewReason? get privacyViewReason {
    final List<ScreenPolicyHoldHandle> holds = _visibleHolds;
    if (holds.isEmpty || pausedForTools) return null;
    if (_isIos &&
        _lifecycle != null &&
        _lifecycle != AppLifecycleState.resumed) {
      return PrivacyViewReason.appSwitcher;
    }
    if (_recording) {
      final bool prevents = holds.any(
        (h) => h._policy.preventScreenshots || h._policy.preventScreenRecording,
      );
      if (!prevents) return null;
      if (_blocking && _sent == _target) {
        // The recording is already blank: show it only if the policy wants
        // the phone itself covered too.
        return holds.last._policy.showPrivacyViewWhileRecording
            ? PrivacyViewReason.recording
            : null;
      }
      return PrivacyViewReason.recording;
    }
    return null;
  }

  /// Builds the privacy view for the newest hold: its page's, then its
  /// policy's, then the app policy's. Null means a plain screen.
  Widget? buildPrivacyView(BuildContext context, PrivacyViewReason reason) {
    final List<ScreenPolicyHoldHandle> holds = _visibleHolds;
    if (holds.isEmpty) return null;
    final ScreenPolicyHoldHandle top = holds.last;
    return top._pageView?.call(context, reason) ??
        top._policy.privacyView(context, reason) ??
        appPolicy?.privacyView(context, reason);
  }

  /// iOS: renders the privacy view to a picture the native code shows in
  /// captures and the app switcher. A plain colour goes first.
  Future<void> updatePicture(BuildContext context, Color background) async {
    if (!_isIos) return;
    final List<ScreenPolicyHoldHandle> holds = _visibleHolds;
    if (holds.isEmpty) return;
    final MediaQueryData? media = MediaQuery.maybeOf(context);
    final Object key = Object.hash(
      holds.last._privacyViewKey,
      background,
      media?.size,
      Localizations.maybeLocaleOf(context),
      _target.blockIos,
    );
    if (key == _pictureKey) return;
    _pictureKey = key;
    final int color = background.toARGB32();
    try {
      await _driver.setPrivacyView(null, backgroundColor: color);
      if (!context.mounted) return;
      final PrivacyViewReason reason = _target.blockIos
          ? PrivacyViewReason.capture
          : PrivacyViewReason.appSwitcher;
      final Widget? view = buildPrivacyView(context, reason);
      if (view == null || key != _pictureKey) return;
      final Screenshot shot = await Screenshot.widget(
        ColoredBox(color: background, child: view),
        context: context,
      );
      if (key != _pictureKey) return;
      await _driver.setPrivacyView(shot.bytes, backgroundColor: color);
    } catch (e) {
      _logOnce('picture', 'The privacy view couldn\'t be rendered for iOS: $e');
    }
  }

  void _notify() {
    scheduleMicrotask(() => _changes.value++);
  }

  void _logOnce(String key, String message) {
    if (!kDebugMode || !_logged.add(key)) return;
    NyLogger.info(message);
  }

  /// Clears every hold, page and setting. Nylo's test setup calls it
  /// between tests.
  void reset() {
    _holds.clear();
    _pages.clear();
    _target = ScreenPolicyRequest.off;
    _sent = null;
    _blocking = false;
    _recording = false;
    _detectCaptures = false;
    _detectingSent = null;
    _allowIos = true;
    _capabilities = null;
    _lastReport.clear();
    _logged.clear();
    _pictureKey = null;
    appPolicy = null;
    onCapture = null;
    _confirmed.value = true;
    _sending = false;
    _appliedWaiters.clear();
    _toolPauses = 0;
  }
}

/// One reason the screen is protected, such as a visible page or scope.
class ScreenPolicyHoldHandle {
  ScreenPolicyHoldHandle._(this._controller, this._policy, this._pageView)
    : _settings = _settingsFor(_policy);

  static (bool, bool, bool) _settingsFor(ScreenPolicy policy) => (
    policy.preventScreenshots,
    policy.preventScreenRecording,
    policy.showPrivacyViewWhileRecording,
  );

  final ScreenPolicyController _controller;
  ScreenPolicy _policy;
  (bool, bool, bool) _settings;
  Object _privacyViewKey = Object();
  PrivacyViewBuilder? _pageView;
  bool _visible = false;
  bool _released = false;
  int _order = 0;

  /// The policy this hold applies.
  ScreenPolicy get policy => _policy;

  /// Whether the hold counts: its widget is showing.
  bool get visible => _visible;

  set visible(bool value) {
    if (_released || _visible == value) return;
    _visible = value;
    if (value) _order = ++_controller._order;
    _controller._holdsChanged();
  }

  /// Changes the policy or page view.
  void update(ScreenPolicy policy, {PrivacyViewBuilder? pageView}) {
    if (_released) return;
    final (bool, bool, bool) settings = _settingsFor(policy);
    if (identical(policy, _policy) &&
        settings == _settings &&
        pageView == _pageView) {
      return;
    }
    // A new instance can supply a different privacy view or capture handler
    // even when the native protection request stays the same.
    _policy = policy;
    _settings = settings;
    _pageView = pageView;
    _privacyViewKey = Object();
    if (_visible) _controller._holdsChanged();
  }

  /// Ends the hold.
  void release() {
    if (_released) return;
    _released = true;
    _controller._holds.remove(this);
    _controller._holdsChanged();
  }
}

/// A page that hears captures while it's visible.
class ScreenPolicyPageHandle {
  ScreenPolicyPageHandle._(
    this._controller,
    this._onScreenCapture,
    this._policy,
  );

  final ScreenPolicyController _controller;
  final void Function(ScreenCapture capture) _onScreenCapture;
  final ScreenPolicy? Function() _policy;
  bool _visible = false;
  int _order = 0;

  /// The page's route name, when it has one.
  String? route;

  set visible(bool value) {
    if (_visible == value) return;
    _visible = value;
    if (value) _order = ++_controller._order;
  }

  /// Stops hearing captures.
  void release() => _controller._pages.remove(this);
}
