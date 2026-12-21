import 'dart:async';
import 'dart:typed_data';

import '/screen_policy/src/driver/screen_policy_driver.dart';

/// A pretend phone for screen policy tests. Nylo's test setup installs one,
/// so tests never call the native code.
///
/// ```dart
/// final driver = ScreenPolicyController.instance.driver as FakeScreenPolicyDriver;
/// expect(driver.request.secure, isTrue);
/// ```
class FakeScreenPolicyDriver implements ScreenPolicyDriver {
  /// Creates a pretend phone.
  FakeScreenPolicyDriver({this.canBlock = true});

  /// Whether the pretend phone can hide the page from captures.
  bool canBlock;

  /// Makes the next native call fail.
  bool failNext = false;

  /// Delays every `apply`, to test slow phones.
  Duration applyDelay = Duration.zero;

  /// Whether a recording is running when capabilities are asked for.
  bool recording = false;

  ScreenPolicyRequest _request = ScreenPolicyRequest.off;
  bool _detecting = false;
  Uint8List? _png;
  final List<String> _calls = [];
  final StreamController<NativeScreenCapture> _captures =
      StreamController<NativeScreenCapture>.broadcast();

  /// What the pretend phone was last told to apply.
  ScreenPolicyRequest get request => _request;

  /// Whether the pretend phone hides the page from captures now.
  bool get isBlocking => _request.secure && canBlock;

  /// Whether reports are switched on.
  bool get isDetecting => _detecting;

  /// The last privacy view picture sent.
  Uint8List? get privacyViewPng => _png;

  /// Native calls, in order.
  List<String> get calls => List.unmodifiable(_calls);

  /// Sends a report as the phone would, e.g. `'screenshot'`.
  void report(String type) =>
      _captures.add(NativeScreenCapture(type: type, at: DateTime.now()));

  void _maybeFail(String call) {
    _calls.add(call);
    if (failNext) {
      failNext = false;
      throw StateError('FakeScreenPolicyDriver: $call failed');
    }
  }

  @override
  Future<ScreenPolicyCapabilities> capabilities() async {
    _calls.add('capabilities');
    return ScreenPolicyCapabilities(
      osVersion: 'fake',
      canBlockScreenshots: canBlock,
      canDetectScreenshots: true,
      canDetectRecording: true,
      isRecording: recording,
    );
  }

  @override
  Future<bool> apply(ScreenPolicyRequest request) async {
    _maybeFail('apply');
    if (applyDelay > Duration.zero) await Future<void>.delayed(applyDelay);
    _request = request;
    return isBlocking;
  }

  @override
  Future<void> setPrivacyView(
    Uint8List? png, {
    required int backgroundColor,
  }) async {
    _maybeFail('setPrivacyView');
    _png = png;
  }

  @override
  Future<void> setDetecting(bool on) async {
    _maybeFail('setDetecting');
    _detecting = on;
  }

  @override
  Stream<NativeScreenCapture> get captures => _captures.stream;
}
