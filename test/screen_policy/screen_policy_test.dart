import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nylo_support/events/ny_events.dart';
import 'package:nylo_support/helpers/ny_helpers.dart';
import 'package:nylo_support/nylo.dart';
import 'package:nylo_support/router/ny_router.dart';
import 'package:nylo_support/screen_policy/screen_policy.dart';
import 'package:nylo_support/screen_policy/src/screen_policy_controller.dart';
import 'package:nylo_support/screenshot/ny_screenshot.dart';
import 'package:nylo_support/testing/ny_testing.dart';
import 'package:nylo_support/widgets/ny_widgets.dart';

final List<String> log = [];

class _AppScreenPolicy extends ScreenPolicy {
  const _AppScreenPolicy();

  @override
  Widget? privacyView(BuildContext context, PrivacyViewReason reason) =>
      Text('APP VIEW ${reason.name}');
}

class _BankingPolicy extends ScreenPolicy {
  const _BankingPolicy();

  @override
  Widget? privacyView(BuildContext context, PrivacyViewReason reason) =>
      const Text('BANKING VIEW');

  @override
  void onCapture(ScreenCapture capture) => log.add('policy');
}

class _RecordingsOnlyPolicy extends ScreenPolicy {
  const _RecordingsOnlyPolicy();

  @override
  bool get preventScreenshots => false;
}

class _SharingPolicy extends ScreenPolicy {
  const _SharingPolicy();

  @override
  bool get showPrivacyViewWhileRecording => false;
}

class _ConfigurablePolicy extends ScreenPolicy {
  _ConfigurablePolicy(
    this.label, {
    this.preventScreenshots = false,
    this.preventScreenRecording = false,
    this.showPrivacyViewWhileRecording = true,
  });

  final String label;

  @override
  bool preventScreenshots;

  @override
  final bool preventScreenRecording;

  @override
  final bool showPrivacyViewWhileRecording;

  @override
  Widget privacyView(BuildContext context, PrivacyViewReason reason) =>
      Text(label);

  @override
  void onCapture(ScreenCapture capture) => log.add(label);
}

class _Page extends NyStatefulWidget {
  _Page(this.label, {this.policy, this.useView = false})
    : super(child: () => _PageState());

  final String label;
  final ScreenPolicy? policy;
  final bool useView;
}

class _PageState extends NyPage<_Page> {
  @override
  ScreenPolicy? get screenPolicy => widget.policy;

  @override
  Widget? privacyView(BuildContext context, PrivacyViewReason reason) =>
      widget.useView ? Text('PAGE VIEW ${widget.label}') : null;

  @override
  void onScreenCapture(ScreenCapture capture) =>
      log.add('page ${widget.label}');

  @override
  Widget view(BuildContext context) =>
      Scaffold(body: Column(children: [Text(widget.label), const TextField()]));
}

class _Hub extends NyStatefulWidget {
  _Hub({this.policy}) : super(child: () => _HubState());

  final ScreenPolicy? policy;
}

class _HubState extends NavigationHub<_Hub> {
  _HubState()
    : super(
        () => {
          0: NavigationTab.tab(
            title: 'Open',
            page: _Page('open tab'),
            icon: const Icon(Icons.abc),
          ),
          1: NavigationTab.tab(
            title: 'Private',
            page: _Page('private tab', policy: const ScreenPolicy()),
            icon: const Icon(Icons.add),
          ),
        },
      );

  @override
  ScreenPolicy? get screenPolicy => widget.policy;

  @override
  NavigationHubLayout? layout(BuildContext context) =>
      NavigationHubLayout.bottomNav();
}

class _Listener extends NyListener {
  @override
  Future handle(dynamic event) async => log.add('listener');
}

void main() {
  NyTest.init();
  NyEnvRegistry.register(getter: (key, {defaultValue}) => defaultValue);

  late NyRouter router;
  ScreenPolicyController controller() => ScreenPolicyController.instance;
  FakeScreenPolicyDriver driver() =>
      ScreenPolicyController.instance.driver as FakeScreenPolicyDriver;

  setUp(() {
    log.clear();
    Backpack.instance.save('nylo', Nylo());
    router = NyRouter();
    NyNavigator.instance.router = router;
    NyNavigator.instance.prefixRoutes.clear();
    router.route('/home', (context) => _Page('home')).initialRoute();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: router.navigatorKey,
        onGenerateRoute: router.generator(),
        initialRoute: '/home',
        builder: (context, child) => ScreenshotRoot(child: child!),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String route) async {
    router.navigate(route);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    router.navigatorKey!.currentState!.pop();
    await tester.pumpAndSettle();
  }

  group('policy updates', () {
    Future<void> showScope(WidgetTester tester, ScreenPolicy policy) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ScreenPolicyScope(policy: policy, child: const Text('content')),
          builder: (context, child) => ScreenshotRoot(child: child!),
        ),
      );
      await tester.pumpAndSettle();
    }

    int applyCount() => driver().calls.where((call) => call == 'apply').length;

    nyWidgetTest('same-class updates change native protection', (tester) async {
      await showScope(tester, _ConfigurablePolicy('open'));
      expect(driver().request.secure, isFalse);

      await showScope(
        tester,
        _ConfigurablePolicy('card', preventScreenshots: true),
      );
      expect(driver().request.secure, isTrue);
      expect(driver().request.blockIos, isTrue);

      await showScope(tester, _ConfigurablePolicy('open'));
      expect(driver().request.secure, isFalse);
      await showScope(
        tester,
        _ConfigurablePolicy('video', preventScreenRecording: true),
      );
      expect(driver().request.coverRecording, isTrue);
      expect(driver().request.blockIos, isFalse);
    });

    nyWidgetTest('a rebuild detects changes on the same instance', (
      tester,
    ) async {
      final policy = _ConfigurablePolicy('card');
      await showScope(tester, policy);
      expect(driver().request.secure, isFalse);

      policy.preventScreenshots = true;
      await showScope(tester, policy);
      expect(driver().request.secure, isTrue);
    });

    nyWidgetTest(
      'equivalent protection skips native apply and refreshes handlers',
      (tester) async {
        Nylo.instance.useScreenPolicy(detectCaptures: true);
        await showScope(
          tester,
          _ConfigurablePolicy('first', preventScreenshots: true),
        );
        driver().report('recordingStarted');
        await tester.pumpAndSettle();
        expect(find.text('first'), findsOneWidget);
        final int before = applyCount();

        await showScope(
          tester,
          _ConfigurablePolicy('second', preventScreenshots: true),
        );
        driver().report('screenshot');
        await tester.pumpAndSettle();
        expect(applyCount(), before);
        expect(log.last, 'second');
        expect(find.text('second'), findsOneWidget);

        await showScope(
          tester,
          _ConfigurablePolicy(
            'second',
            preventScreenshots: true,
            showPrivacyViewWhileRecording: false,
          ),
        );
        expect(find.text('second'), findsNothing);
        expect(applyCount(), before);
      },
    );
  });

  group('applying policies', () {
    nyWidgetTest('a fresh app applies nothing', (tester) async {
      router.route('/plain', (context) => _Page('plain'));
      await pumpApp(tester);
      await open(tester, '/plain');

      expect(ScreenPolicy.isActive, isFalse);
      expect(driver().request, ScreenPolicyRequest.off);
      expect(driver().calls.where((c) => c == 'apply'), isEmpty);
      expect(driver().isDetecting, isFalse);
    });

    nyWidgetTest('.screenPolicy() blocks captures, and back lifts it', (
      tester,
    ) async {
      router.route('/card', (context) => _Page('card')).screenPolicy();
      await pumpApp(tester);
      await open(tester, '/card');

      expect(find.text('card'), findsOneWidget);
      expect(ScreenPolicy.isActive, isTrue);
      expect(driver().request.secure, isTrue);
      expect(driver().request.blockIos, isTrue);
      expect(ScreenPolicy.canBlockScreenshots, isTrue);

      await back(tester);
      expect(ScreenPolicy.isActive, isFalse);
      expect(driver().request, ScreenPolicyRequest.off);
    });

    nyWidgetTest('the block is confirmed before the page appears', (
      tester,
    ) async {
      router.route('/card', (context) => _Page('card')).screenPolicy();
      await pumpApp(tester);

      router.navigate('/card');
      await tester.pump();
      expect(driver().request.secure, isTrue);
      await tester.pumpAndSettle();
      expect(find.text('card'), findsOneWidget);
    });

    nyWidgetTest('a group applies its policy; a route can opt out', (
      tester,
    ) async {
      router.group(() => {'prefix': '/wallet', 'screen_policy': true}, (r) {
        r.route('/statement', (context) => _Page('statement'));
        r
            .route('/help', (context) => _Page('help'))
            .screenPolicy(ScreenPolicy.none);
      });
      await pumpApp(tester);

      await open(tester, '/statement');
      expect(ScreenPolicy.isActive, isTrue);
      await back(tester);

      await open(tester, '/help');
      expect(ScreenPolicy.isActive, isFalse);
      expect(driver().request, ScreenPolicyRequest.off);
    });

    nyWidgetTest('the innermost group wins', (tester) async {
      router.group(() => {'screen_policy': const _BankingPolicy()}, (outer) {
        outer.group(() => {'screen_policy': false}, (inner) {
          inner.route('/inner', (context) => _Page('inner'));
        });
        outer.route('/outer', (context) => _Page('outer'));
      });
      await pumpApp(tester);

      await open(tester, '/inner');
      expect(ScreenPolicy.isActive, isFalse);
      await back(tester);
      await open(tester, '/outer');
      expect(ScreenPolicy.isActive, isTrue);
    });

    nyWidgetTest('a page can set its own policy', (tester) async {
      router.route(
        '/secret',
        (context) => _Page('secret', policy: const ScreenPolicy()),
      );
      await pumpApp(tester);
      await open(tester, '/secret');

      expect(ScreenPolicy.isActive, isTrue);
      expect(driver().request.secure, isTrue);
    });

    nyWidgetTest('a page can opt out of its route\'s policy', (tester) async {
      router
          .route('/open', (context) => _Page('open', policy: ScreenPolicy.none))
          .screenPolicy();
      await pumpApp(tester);
      await open(tester, '/open');

      expect(find.text('open'), findsOneWidget);
      expect(ScreenPolicy.isActive, isFalse);
      expect(driver().request, ScreenPolicyRequest.off);
    });

    nyWidgetTest('a page opened with the raw Navigator applies its policy', (
      tester,
    ) async {
      await pumpApp(tester);
      router.navigatorKey!.currentState!.push(
        MaterialPageRoute(
          builder: (_) => _Page('raw', policy: const ScreenPolicy()),
        ),
      );
      await tester.pumpAndSettle();

      expect(ScreenPolicy.isActive, isTrue);
    });

    nyWidgetTest('allowIosScreenshotBlocking switches the iOS method off', (
      tester,
    ) async {
      router.route('/card', (context) => _Page('card')).screenPolicy();
      await pumpApp(tester);
      await open(tester, '/card');
      expect(driver().request.blockIos, isTrue);

      ScreenPolicy.allowIosScreenshotBlocking = false;
      await tester.pumpAndSettle();
      expect(driver().request.blockIos, isFalse);
      expect(driver().request.secure, isTrue);
    });

    nyWidgetTest('a recordings-only policy still sets secure for Android', (
      tester,
    ) async {
      router
          .route('/share', (context) => _Page('share'))
          .screenPolicy(const _RecordingsOnlyPolicy());
      await pumpApp(tester);
      await open(tester, '/share');

      expect(driver().request.secure, isTrue);
      expect(driver().request.blockIos, isFalse);
      expect(driver().request.coverRecording, isTrue);
    });
  });

  group('visibility', () {
    nyWidgetTest('a dialog keeps the policy; a full page on top lifts it', (
      tester,
    ) async {
      router.route('/card', (context) => _Page('card')).screenPolicy();
      router.route('/plain', (context) => _Page('plain'));
      await pumpApp(tester);
      await open(tester, '/card');

      showDialog(
        context: router.navigatorKey!.currentContext!,
        builder: (_) => const AlertDialog(title: Text('dialog')),
      );
      await tester.pumpAndSettle();
      expect(ScreenPolicy.isActive, isTrue);
      await back(tester);

      await open(tester, '/plain');
      expect(ScreenPolicy.isActive, isFalse);

      await back(tester);
      expect(ScreenPolicy.isActive, isTrue);
    });

    nyWidgetTest('moving between two pages never lifts the block', (
      tester,
    ) async {
      router.route('/a', (context) => _Page('a')).screenPolicy();
      router.route('/b', (context) => _Page('b')).screenPolicy();
      await pumpApp(tester);
      await open(tester, '/a');
      final int before = driver().calls.length;

      await open(tester, '/b');
      await back(tester);

      expect(ScreenPolicy.isActive, isTrue);
      expect(driver().request.secure, isTrue);
      // No apply was needed: the request never changed.
      expect(driver().calls.skip(before).where((c) => c == 'apply'), isEmpty);
    });

    nyWidgetTest('a hub tab applies its own policy while it shows', (
      tester,
    ) async {
      router.route('/hub', (context) => _Hub());
      await pumpApp(tester);
      await open(tester, '/hub');
      expect(ScreenPolicy.isActive, isFalse);

      await tester.tap(find.text('Private').last);
      await tester.pumpAndSettle();
      expect(ScreenPolicy.isActive, isTrue);

      await tester.tap(find.text('Open').last);
      await tester.pumpAndSettle();
      expect(ScreenPolicy.isActive, isFalse);
    });

    nyWidgetTest('a hub\'s policy covers every tab', (tester) async {
      router.route('/hub', (context) => _Hub(policy: const ScreenPolicy()));
      await pumpApp(tester);
      await open(tester, '/hub');

      expect(ScreenPolicy.isActive, isTrue);
      await tester.tap(find.text('Private').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open').last);
      await tester.pumpAndSettle();
      expect(ScreenPolicy.isActive, isTrue);
    });

    nyWidgetTest('ScreenPolicyScope applies while a sheet shows', (
      tester,
    ) async {
      await pumpApp(tester);
      showModalBottomSheet(
        context: router.navigatorKey!.currentContext!,
        builder: (_) => const ScreenPolicyScope(child: Text('codes')),
      );
      await tester.pumpAndSettle();
      expect(ScreenPolicy.isActive, isTrue);

      await back(tester);
      expect(ScreenPolicy.isActive, isFalse);
    });
  });

  group('page state', () {
    const Duration phoneDelay = Duration(milliseconds: 50);

    // The fake phone's delay schedules no frames, so pump past it.
    Future<void> settle(WidgetTester tester) async {
      for (int i = 0; i < 3; i++) {
        await tester.pumpAndSettle();
        await tester.pump(phoneDelay * 2);
      }
      await tester.pumpAndSettle();
    }

    State<StatefulWidget> stateOf(WidgetTester tester, String label) => tester
        .state(find.byWidgetPredicate((w) => w is _Page && w.label == label));

    for (final bool onRoute in [true, false]) {
      nyWidgetTest(
        'a ${onRoute ? 'route' : 'page'} policy keeps the page\'s state when '
        'returning from an open page',
        (tester) async {
          final NyRouterRoute route = router.route(
            '/sign-in',
            (context) =>
                _Page('sign in', policy: onRoute ? null : const ScreenPolicy()),
          );
          if (onRoute) route.screenPolicy();
          router.route('/forgot', (context) => _Page('forgot'));
          await pumpApp(tester);
          driver().applyDelay = phoneDelay;

          router.navigate('/sign-in');
          await settle(tester);
          final State<StatefulWidget> before = stateOf(tester, 'sign in');
          await tester.enterText(find.byType(TextField).last, 'typed');

          router.navigate('/forgot');
          await settle(tester);
          expect(driver().request.secure, isFalse);

          router.navigatorKey!.currentState!.pop();
          await tester.pump();
          expect(controller().confirmed.value, isFalse);
          final bool sameWhileWaiting = identical(
            stateOf(tester, 'sign in'),
            before,
          );
          await settle(tester);

          // Let the phone finish before any expectation can end the test.
          driver().applyDelay = Duration.zero;
          expect(sameWhileWaiting, isTrue);
          expect(stateOf(tester, 'sign in'), same(before));
          expect(find.text('typed'), findsOneWidget);
          expect(driver().request.secure, isTrue);
        },
      );
    }

    nyWidgetTest('a page without a route keeps its state when its policy '
        'changes', (tester) async {
      Future<void> show(ScreenPolicy? policy) async {
        await tester.pumpWidget(MaterialApp(home: _Page('x', policy: policy)));
        await tester.pumpAndSettle();
      }

      await show(null);
      await tester.enterText(find.byType(TextField), 'typed');

      await show(const ScreenPolicy());
      expect(ScreenPolicy.isActive, isTrue);
      expect(find.text('typed'), findsOneWidget);

      await show(null);
      expect(ScreenPolicy.isActive, isFalse);
      expect(find.text('typed'), findsOneWidget);
    });

    nyWidgetTest('closing a page above one with a weaker policy', (
      tester,
    ) async {
      router
          .route('/a', (context) => _Page('a'))
          .screenPolicy(const _RecordingsOnlyPolicy());
      router.route('/b', (context) => _Page('b')).screenPolicy();
      await pumpApp(tester);
      await open(tester, '/a');
      await open(tester, '/b');

      await back(tester);
      expect(tester.takeException(), isNull);
      expect(driver().request.blockIos, isFalse);
      expect(driver().request.secure, isTrue);
    });

    nyWidgetTest('opening a stronger policy above a weaker one', (
      tester,
    ) async {
      router
          .route('/a', (context) => _Page('a'))
          .screenPolicy(const _RecordingsOnlyPolicy());
      await pumpApp(tester);
      await open(tester, '/a');

      showDialog(
        context: router.navigatorKey!.currentContext!,
        builder: (_) => const ScreenPolicyScope(child: Text('codes')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(driver().request.blockIos, isTrue);

      await back(tester);
      expect(tester.takeException(), isNull);
      expect(driver().request.blockIos, isFalse);
    });
  });

  group('privacy views', () {
    nyWidgetTest('a recording shows the page\'s view, keeping typed text', (
      tester,
    ) async {
      router
          .route('/card', (context) => _Page('card', useView: true))
          .screenPolicy();
      await pumpApp(tester);
      await open(tester, '/card');
      await tester.enterText(find.byType(TextField).last, 'typed');

      driver().report('recordingStarted');
      await tester.pumpAndSettle();
      expect(find.text('PAGE VIEW card'), findsOneWidget);
      expect(ScreenPolicy.isActive, isTrue);

      driver().report('recordingStopped');
      await tester.pumpAndSettle();
      expect(find.text('PAGE VIEW card'), findsNothing);
      expect(find.text('typed'), findsOneWidget);
    });

    nyWidgetTest('views fall through: page, policy, then the app\'s', (
      tester,
    ) async {
      Nylo.instance.addScreenPolicy(const _AppScreenPolicy());
      router
          .route('/banking', (context) => _Page('banking'))
          .screenPolicy(const _BankingPolicy());
      router.route('/app', (context) => _Page('app')).screenPolicy();
      await pumpApp(tester);

      await open(tester, '/banking');
      driver().report('recordingStarted');
      await tester.pumpAndSettle();
      expect(find.text('BANKING VIEW'), findsOneWidget);
      driver().report('recordingStopped');
      await tester.pumpAndSettle();
      await back(tester);

      await open(tester, '/app');
      driver().report('recordingStarted');
      await tester.pumpAndSettle();
      expect(find.text('APP VIEW recording'), findsOneWidget);
    });

    nyWidgetTest('showPrivacyViewWhileRecording false keeps the page usable', (
      tester,
    ) async {
      router
          .route('/share', (context) => _Page('share', useView: true))
          .screenPolicy(const _SharingPolicy());
      await pumpApp(tester);
      await open(tester, '/share');

      driver().report('recordingStarted');
      await tester.pumpAndSettle();
      expect(find.text('PAGE VIEW share'), findsNothing);
    });

    nyWidgetTest('without a working block, a recording always shows the view', (
      tester,
    ) async {
      driver().canBlock = false;
      router
          .route('/share', (context) => _Page('share', useView: true))
          .screenPolicy(const _SharingPolicy());
      await pumpApp(tester);
      await open(tester, '/share');

      driver().report('recordingStarted');
      await tester.pumpAndSettle();
      expect(find.text('PAGE VIEW share'), findsOneWidget);
    });

    nyWidgetTest('iOS shows the view while the app is inactive', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        router
            .route('/card', (context) => _Page('card', useView: true))
            .screenPolicy();
        await pumpApp(tester);
        await open(tester, '/card');

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pumpAndSettle();
        expect(find.text('PAGE VIEW card'), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.text('PAGE VIEW card'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('capture events', () {
    nyWidgetTest('nothing is reported when capture detection is disabled', (
      tester,
    ) async {
      router
          .route('/card', (context) => _Page('card'))
          .screenPolicy(const _BankingPolicy());
      await pumpApp(tester);
      await open(tester, '/card');

      ScreenPolicy.simulateCapture(ScreenCaptureKind.screenshot);
      await tester.pumpAndSettle();
      expect(log, isEmpty);
    });

    nyWidgetTest('page, policy, listeners, then the app', (tester) async {
      final List<ScreenCapture> captures = [];
      Nylo.instance.useScreenPolicy(
        detectCaptures: true,
        onCapture: (capture) {
          captures.add(capture);
          log.add('app');
        },
      );
      final _Listener listener = _Listener();
      NyEventBus().on<ScreenCaptureEvent>(listener);
      addTearDown(() => NyEventBus().off<ScreenCaptureEvent>(listener));
      router
          .route('/card', (context) => _Page('card'))
          .screenPolicy(const _BankingPolicy());
      await pumpApp(tester);
      await open(tester, '/card');
      expect(driver().isDetecting, isTrue);

      driver().report('screenshot');
      await tester.pumpAndSettle();

      expect(log, ['page card', 'policy', 'listener', 'app']);
      expect(captures.single.kind, ScreenCaptureKind.screenshot);
      expect(captures.single.policyActive, isTrue);
      expect(captures.single.blocked, isTrue);
      expect(captures.single.route, '/card');
      await captures.single.appActive;
    });

    nyWidgetTest('only visible pages hear captures', (tester) async {
      Nylo.instance.useScreenPolicy(detectCaptures: true);
      router.route('/plain', (context) => _Page('plain'));
      await pumpApp(tester);
      await open(tester, '/plain');

      ScreenPolicy.simulateCapture(ScreenCaptureKind.screenshot);
      await tester.pumpAndSettle();
      expect(log, ['page plain']);
    });

    nyWidgetTest('a duplicate screenshot report is dropped', (tester) async {
      Nylo.instance.useScreenPolicy(
        detectCaptures: true,
        onCapture: (_) => log.add('app'),
      );
      await pumpApp(tester);

      driver().report('screenshot');
      driver().report('screenshot');
      await tester.pumpAndSettle();
      expect(log.where((e) => e == 'app'), hasLength(1));
    });

    nyWidgetTest('a failing handler doesn\'t stop the rest', (tester) async {
      Nylo.instance.useScreenPolicy(
        detectCaptures: true,
        onCapture: (_) => log.add('app'),
      );
      final _Listener listener = _Listener();
      NyEventBus().on<ScreenCaptureEvent>(listener);
      addTearDown(() => NyEventBus().off<ScreenCaptureEvent>(listener));
      router
          .route('/card', (context) => _Page('card'))
          .screenPolicy(_ThrowingPolicy());
      await pumpApp(tester);
      await open(tester, '/card');

      ScreenPolicy.simulateCapture(ScreenCaptureKind.screenshot);
      await tester.pumpAndSettle();
      expect(log, ['page card', 'listener', 'app']);
    });
  });

  group('tools', () {
    nyWidgetTest('pauseForTools lifts the block and puts it back', (
      tester,
    ) async {
      router
          .route('/card', (context) => _Page('card', useView: true))
          .screenPolicy();
      await pumpApp(tester);
      await open(tester, '/card');
      driver().report('recordingStarted');
      await tester.pumpAndSettle();
      expect(find.text('PAGE VIEW card'), findsOneWidget);

      late void Function() resume;
      controller().pauseForTools().then((r) => resume = r);
      await tester.pumpAndSettle();
      expect(driver().request, ScreenPolicyRequest.off);
      expect(find.text('PAGE VIEW card'), findsNothing);

      resume();
      await tester.pumpAndSettle();
      expect(driver().request.secure, isTrue);
      expect(find.text('PAGE VIEW card'), findsOneWidget);
    });
  });

  group('capture handlers', () {
    nyWidgetTest('a page waiting for appActive doesn\'t hold up the rest', (
      tester,
    ) async {
      Nylo.instance.useScreenPolicy(
        detectCaptures: true,
        onCapture: (_) => log.add('app'),
      );
      router.route('/waiting', (context) => _WaitingPage());
      await pumpApp(tester);
      await open(tester, '/waiting');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      ScreenPolicy.simulateCapture(ScreenCaptureKind.screenshot);
      await tester.pump();
      expect(log, ['app']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(log, ['app', 'page active again']);
    });
  });

  group('failures', () {
    nyWidgetTest('a failed native call still opens the page', (tester) async {
      router.route('/card', (context) => _Page('card')).screenPolicy();
      await pumpApp(tester);
      driver().failNext = true;

      await open(tester, '/card');
      expect(find.text('card'), findsOneWidget);
      expect(ScreenPolicy.canBlockScreenshots, isFalse);
    });

    nyWidgetTest('a slow phone opens the page after one second', (
      tester,
    ) async {
      router.route('/card', (context) => _Page('card')).screenPolicy();
      await pumpApp(tester);
      driver().applyDelay = const Duration(seconds: 5);

      router.navigate('/card');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('card'), findsNothing);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('card'), findsOneWidget);
      driver().applyDelay = Duration.zero;
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    });
  });
}

class _ThrowingPolicy extends ScreenPolicy {
  @override
  void onCapture(ScreenCapture capture) => throw StateError('boom');
}

class _WaitingPage extends NyStatefulWidget {
  _WaitingPage() : super(child: () => _WaitingPageState());
}

class _WaitingPageState extends NyPage<_WaitingPage> {
  @override
  void onScreenCapture(ScreenCapture capture) async {
    await capture.appActive;
    log.add('page active again');
  }

  @override
  Widget view(BuildContext context) => const Text('waiting');
}
