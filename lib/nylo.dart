import '/screen_policy/src/screen_capture.dart';
import '/screen_policy/src/screen_policy.dart';
import '/screen_policy/src/screen_policy_controller.dart';

import 'dart:async';
import 'dart:io';

import 'package:error_stack/error_stack.dart';
import 'package:service_runner/service_runner.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '/controllers/ny_controllers.dart';
import '/helpers/ny_helpers.dart';

import 'package:timezone/data/latest_10y.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '/event_bus/ny_event_bus.dart';

import 'package:material_ui/material_ui.dart';

import 'alerts/src/toast_meta.dart';
import '/networking/ny_networking.dart';
import '/providers/ny_providers.dart' show BootConfig;
import '/router/ny_router.dart';
import '/themes/ny_themes.dart';
import '/widgets/ny_widgets.dart';
import 'local_storage/ny_local_storage.dart';
import 'localization/ny_localization.dart';
import '/events/ny_events.dart' show NyEvent;
import '/file_storage/ny_file_storage.dart' show DiskConfig, FileStorage;
import '/live/ny_live.dart' show NyLive, LiveCommand, Seeder;
import '/playbook/ny_playbook.dart' show Playbook, PlaybookRunner;

class Nylo {
  /// Flag to indicate if the app is running in test mode.
  /// When true, certain operations like timezone configuration are skipped,
  /// and in-memory cache is used instead of file-based cache.
  static bool isTestMode = false;

  /// Registered services initialized during Nylo.init()
  static List<Runnable> _services = [];

  String? _initialRoute;
  Widget _appLoader;
  Widget _appLogo;
  FormFieldStyle? _formFieldStyle;
  NyRouter? router;
  bool? _monitorAppUsage;
  bool? _showDateTimeInLogs;
  bool? _enableErrorStack;
  ErrorStackLogLevel? _errorStackLogLevel;
  String? authStorageKey;
  Widget Function(FlutterErrorDetails errorDetails)? _errorStackErrorWidget;
  InitializationSettings? _initializationSettings;
  final Map<Type, NyEvent> _events = {};
  final Map<Type, NyApiService Function()> _apiDecoders = {};
  final Map<Type, NyApiService> _singletonApiDecoders = {};
  final List<NavigatorObserver> _navigatorObservers = [];
  final Map<Type, dynamic> _modelDecoders = {};
  final Map<Type, dynamic> _controllerDecoders = {};
  final Map<Type, dynamic> _singletonControllers = {};
  Function(String route, dynamic data)? onDeepLinkAction;

  /// Callback invoked for each incoming external URI when [useDeepLinks] is
  /// enabled. Return `true` to let Nylo route automatically; return `false`
  /// to suppress automatic routing (e.g. to handle the URI manually).
  Future<bool> Function(Uri uri)? onIncomingLinkAction;
  bool? _useDeepLinks;
  String? _deepLinkFallbackRoute;
  NyDeepLinkHandler? _deepLinkHandler;
  FlutterLocalNotificationsPlugin? _localNotifications;
  bool? _useLocalNotifications;
  Function(NotificationResponse details)? _onDidReceiveLocalNotification;
  Function(NotificationResponse details)?
  _onDidReceiveBackgroundNotificationResponse;
  NyCache? _cache;
  bool isFlutterLocalNotificationsInitialized = false;
  bool? _broadcastEvents;
  Map<AppLifecycleState, Function()>? _appLifecycle;
  final Map<String, LiveCommand Function()> _liveCommands = {};
  final Map<String, Seeder Function()> _seeders = {};
  final Map<String, Playbook Function()> _playbooks = {};
  bool _useLive = true;

  /// Get the cache instance
  NyCache? get getCache => _cache;

  /// Get the registered services
  static List<Runnable> get services => _services;

  /// Create a new Nylo instance.
  Nylo({this.router, bool useNyRouteObserver = true})
    : _appLoader = const CircularProgressIndicator(),
      _appLogo = const SizedBox.shrink() {
    _navigatorObservers.addAll(
      useNyRouteObserver ? [NyRouteHistoryObserver()] : [],
    );
  }

  /// Set the initial route from a [routeName].
  void setInitialRoute(String routeName) {
    _initialRoute = routeName;
    if (!Backpack.instance.isNyloInitialized()) {
      Backpack.instance.save("nylo", this);
    }
  }

  /// Sync keys to the backpack instance.
  Future<void> syncKeys(dynamic keys) async {
    Future<List<Object?>> Function() keysToSync = await keys();
    List finalKeys = await keysToSync();
    if (finalKeys.isEmpty) return;

    final List<Future> pending = [];
    Map<String, String>? raw;
    for (var key in finalKeys) {
      if (key is Future Function(bool)) {
        pending.add(key(true));
        continue;
      }
      if (key is! String) continue;
      raw ??= await NyStorage.readAll();
      final String? stored = raw[key];
      dynamic keyValue = stored == null
          ? null
          : NyStorage.decodeRaw(
              stored,
              legacyRuntimeType: raw['${key}_runtime_type'],
            );
      Backpack.instance.save(key, keyValue);
    }
    if (pending.isNotEmpty) await Future.wait(pending);
  }

  /// Update the stack on the router.
  /// [routes] is a list of routes to navigate to. E.g. [HomePage.path, SettingPage.path]
  /// [replace] is a boolean that determines if the current route should be replaced.
  /// [dataForRoute] is a map of data to pass to the route. E.g. {HomePage.path: {"name": "John Doe"}}
  /// Example:
  /// ```dart
  /// Nylo.updateStack([
  ///  HomePage.path,
  ///  SettingPage.path
  ///  ], replace: true, dataForRoute: {
  ///  HomePage.path: {"name": "John Doe"}
  ///  });
  ///  ```
  ///  This will navigate to the HomePage and SettingPage with the data passed to the HomePage.
  static void updateRouteStack(
    List<String> routes, {
    bool replace = true,
    bool deepLink = false,
    Map<String, dynamic>? dataForRoute,
  }) {
    if (deepLink == true) {
      routes.removeLast();
    }
    NyNavigator.updateStack(
      routes,
      replace: replace,
      dataForRoute: dataForRoute,
    );
  }

  /// Set the deep link action.
  /// e.g. nylo.onDeepLink((route, data) {
  ///  print("Deep link route: $route");
  ///  print("Deep link data: $data");
  ///  });
  @Deprecated(
    'Use onIncomingLink((Uri uri) async => true) instead. '
    'The old form fires on every named route, not just deep links. '
    'Will be removed in 8.0.',
  )
  void onDeepLink(Function(String route, dynamic data) callback) {
    onDeepLinkAction = callback;
  }

  /// Register a callback fired for every incoming external URI captured by
  /// [useDeepLinks]. Return `true` to let Nylo route automatically; return
  /// `false` to handle the URI yourself.
  ///
  /// ```dart
  /// nylo.onIncomingLink((Uri uri) async {
  ///   if (uri.path == '/login') {
  ///     // custom handling
  ///     return false;
  ///   }
  ///   return true;
  /// });
  /// ```
  void onIncomingLink(Future<bool> Function(Uri uri) callback) {
    onIncomingLinkAction = callback;
  }

  /// Find a [controller]
  dynamic getController(dynamic controller) {
    if (controller == null) return null;

    dynamic controllerValue = _controllerDecoders[controller];
    if (controllerValue == null) {
      if (!_singletonControllers.containsKey(controller)) return null;
    }

    if (_singletonControllers.containsKey(controller)) {
      return _singletonControllers[controller];
    }

    if (controllerValue is NyController) return controllerValue;

    dynamic controllerFound = controllerValue();
    if (controllerFound is! NyController) return null;

    if (controllerFound.singleton) {
      _singletonControllers[controller] = controllerFound;
      return _singletonControllers[controller];
    }
    return controllerFound;
  }

  /// Get the initial route.
  String getInitialRoute() => _initialRoute ?? '/';

  /// Initialize routes
  void initRoutes({String? initialRoute}) {
    if (initialRoute != null) {
      setInitialRoute(initialRoute);
      return;
    }
    if (_initialRoute != null) {
      return;
    }
    setInitialRoute(NyRouter.getInitialRoute());
  }

  /// Allows you to add additional Router's to your project.
  ///
  /// file: e.g. /lib/routes/account_router.dart
  /// accountRouter() => nyRoutes((router) {
  ///    Add your routes here
  ///    router.add(AccountPage.path);
  ///    router.add(AccountUpdatePage.path);
  /// });
  ///
  /// Usage in /app/providers/route_provider.dart e.g. Nylo.addRouter(accountRouter());
  void addRouter(NyRouter router) {
    if (this.router == null) {
      this.router = NyRouter();
    }
    this.router?.setRegisteredRoutes(router.getRegisteredRoutes());
    this.router?.setUnknownRoutes(router.getUnknownRoutes());
    NyNavigator.instance.router = this.router!;
  }

  /// Add themes to Nylo.
  ///
  /// [themes] - List of theme configurations to register.
  /// [initialThemeId] - Optional theme ID to use on first launch. If not provided,
  ///                    the system brightness will be used to select a matching theme.
  ///
  /// Example:
  /// ```dart
  /// nylo.addThemes(appThemes);
  /// // Or with initial theme:
  /// nylo.addThemes(appThemes, initialThemeId: 'light_theme');
  /// ```
  void addThemes<T extends ThemeColor>(
    List<BaseThemeConfig<T>> themes, {
    String? initialThemeId,
  }) {
    NyThemeManager.instance.registerThemes(
      themes,
      initialThemeId: initialThemeId,
    );
  }

  /// Get all registered themes.
  static List<BaseThemeConfig> getThemes() {
    return NyThemeManager.instance.themes;
  }

  /// Get the current theme.
  static BaseThemeConfig? getCurrentTheme() {
    return NyThemeManager.instance.currentTheme;
  }

  /// Get the current theme data.
  static ThemeData? getThemeData() {
    return NyThemeManager.instance.themeData;
  }

  /// Set if the app should monitor app usage like:
  /// - App launch count
  /// - Days since first launch
  /// If [_monitorAppUsage] is set to true, you'll be able to use the
  /// functions from the [NyAppUsage] class.
  void monitorAppUsage() {
    _monitorAppUsage = true;
  }

  /// Use ErrorStack
  /// [level] is the log level for ErrorStack
  /// [errorWidget] is a custom error widget
  void useErrorStack({
    ErrorStackLogLevel level = ErrorStackLogLevel.verbose,
    Widget Function(FlutterErrorDetails errorDetails)? errorWidget,
  }) {
    _enableErrorStack = true;
    _errorStackLogLevel = level;
    _errorStackErrorWidget = errorWidget;
  }

  /// Use local notifications
  void useLocalNotifications({
    DarwinInitializationSettings? iosSettings,
    AndroidInitializationSettings? androidSettings,
    LinuxInitializationSettings? linuxSettings,
    Function(NotificationResponse details)? onDidReceiveLocalNotification,
    Function(NotificationResponse details)?
    onDidReceiveBackgroundNotificationResponse,
  }) {
    _useLocalNotifications = true;

    if (kIsWeb) {
      return;
    }
    late InitializationSettings initializationSettings;
    if (Platform.isAndroid) {
      initializationSettings = InitializationSettings(
        android: androidSettings ?? AndroidInitializationSettings('app_icon'),
      );
    }
    if (Platform.isIOS || Platform.isMacOS) {
      initializationSettings = InitializationSettings(
        iOS: iosSettings ?? const DarwinInitializationSettings(),
      );
    }
    if (Platform.isLinux) {
      initializationSettings = InitializationSettings(
        linux:
            linuxSettings ??
            const LinuxInitializationSettings(
              defaultActionName: 'Open notification',
            ),
      );
    }

    _initializationSettings = initializationSettings;
    _onDidReceiveLocalNotification = onDidReceiveLocalNotification;
    _onDidReceiveBackgroundNotificationResponse =
        onDidReceiveBackgroundNotificationResponse;
  }

  /// Enable platform deep-link capture (Android App Links, iOS Universal
  /// Links, custom URL schemes, web URLs).
  ///
  /// When enabled, Nylo subscribes to incoming URIs and routes them through
  /// the registered router. Pair with [onIncomingLink] to intercept URIs
  /// before routing.
  ///
  /// [fallbackRoute] is navigated to when an incoming URI's path is not
  /// registered. If omitted, the existing unknown-route handler is used.
  ///
  /// ```dart
  /// nylo.useDeepLinks(fallbackRoute: HomePage.path);
  /// ```
  void useDeepLinks({String? fallbackRoute}) {
    _useDeepLinks = true;
    _deepLinkFallbackRoute = fallbackRoute;
  }

  /// How deep links are set up in this build, for `metro live:run deeplink`.
  Map<String, Object?> get deepLinkStatus => {
    'enabled': _useDeepLinks == true,
    'fallbackRoute': _deepLinkFallbackRoute,
    'hasCallback': onIncomingLinkAction != null,
    'listening': _deepLinkHandler != null,
  };

  /// Sends [uri] through the deep link chain, as if the platform had
  /// delivered it, and reports what each step did.
  ///
  /// Runs [onIncomingLinkAction] unless [runCallback] is false, then routes
  /// unless [dry], which resolves the URI and changes nothing. Returns the
  /// same shape either way, so a dry run and a real one read alike.
  ///
  /// Deep links don't have to be switched on: a link resolves against the
  /// registered routes regardless, which is what makes it worth testing
  /// before wiring the platform up.
  Future<Map<String, Object?>> handleDeepLink(
    Uri uri, {
    bool dry = false,
    bool runCallback = true,
  }) async {
    final NyDeepLinkHandler handler =
        _deepLinkHandler ??
        NyDeepLinkHandler(fallbackRoute: _deepLinkFallbackRoute);
    final DeepLinkTarget resolved = handler.resolve(uri);
    final Map<String, Object?> result = {
      'uri': uri.toString(),
      ...resolved.toJson(),
      'dry': dry,
    };

    if (!runCallback) {
      result['callback'] = 'skipped';
    } else if (onIncomingLinkAction == null) {
      result['callback'] = 'none';
    } else {
      final bool shouldRoute = await onIncomingLinkAction!(uri);
      result['callback'] = shouldRoute ? 'continued' : 'stopped';
      if (!shouldRoute) {
        return result..['routed'] = false;
      }
    }

    if (dry) return result..['routed'] = false;

    // routeTo only completes when the pushed route pops, so it is started
    // and not awaited - the same as NyDeepLinkHandler's own dispatch. The
    // caller decides how long to wait for the navigator to settle.
    result['from'] = Nylo.getCurrentRouteName();
    unawaited(
      routeTo(resolved.target, queryParameters: resolved.queryParameters),
    );
    return result..['routed'] = true;
  }

  /// Check if the app should monitor app usage
  bool shouldMonitorAppUsage() => _monitorAppUsage ?? false;

  /// Show date time in logs
  void showDateTimeInLogs() {
    _showDateTimeInLogs = true;
  }

  /// Check if the app should show date time in logs
  bool shouldShowDateTimeInLogs() => _showDateTimeInLogs ?? false;

  /// Set if you want to broadcast all events
  void broadcastEvents([bool broadcast = true]) {
    _broadcastEvents = broadcast;
  }

  /// Check if the app should broadcast events
  bool shouldBroadcastEvents() => _broadcastEvents ?? false;

  /// Register commands that run inside the app when called from Metro.
  ///
  /// Keys are the `category:name` from `lib/app/commands/commands.json`.
  ///
  /// ```dart
  /// nylo.addLiveCommands({
  ///   'cart:seed': () => SeedCartCommand(),
  /// });
  /// ```
  void addLiveCommands(Map<String, LiveCommand Function()> commands) {
    _liveCommands.addAll(commands);
  }

  /// The commands registered with [addLiveCommands].
  Map<String, LiveCommand Function()> getLiveCommands() =>
      Map.unmodifiable(_liveCommands);

  /// Register seeders that `seed <name>` in `metro live` runs inside the app.
  ///
  /// Keys are the names you run them by.
  ///
  /// ```dart
  /// nylo.addSeeders({
  ///   'demo_user': DemoUserSeeder.new,
  /// });
  /// ```
  void addSeeders(Map<String, Seeder Function()> seeders) {
    _seeders.addAll(seeders);
  }

  /// The seeders registered with [addSeeders].
  Map<String, Seeder Function()> getSeeders() => Map.unmodifiable(_seeders);

  /// Register playbooks that `metro live:run playbook <name>` runs inside
  /// the app.
  ///
  /// Keys are the names you run them by. Ignored in release builds, where
  /// playbooks don't run.
  ///
  /// ```dart
  /// nylo.addPlaybooks({
  ///   'sign_up_to_dashboard': SignUpToDashboardPlaybook.new,
  /// });
  /// ```
  void addPlaybooks(Map<String, Playbook Function()> playbooks) {
    if (!Playbook.isAvailable) return;
    _playbooks.addAll(playbooks);
  }

  /// The playbooks registered with [addPlaybooks].
  Map<String, Playbook Function()> getPlaybooks() =>
      Map.unmodifiable(_playbooks);

  /// Add [disks] for [FileStorage] and `disk()`, on top of the defaults
  /// (`local`, `documents`, `cache`, `temp` and `assets`); a disk with the
  /// same name as a default replaces it. [defaultDisk] names the disk used
  /// when none is given.
  void addDisks(Map<String, DiskConfig> disks, {String? defaultDisk}) {
    FileStorage.configure(disks: disks, defaultDisk: defaultDisk);
  }

  /// Registers [policy] as the default for routes, groups and scopes.
  ///
  /// Routes using `.screenPolicy()`, groups with `'screen_policy': true` and
  /// `ScreenPolicyScope` without an explicit policy use this default. Its
  /// privacy view also serves as the app-wide fallback.
  ///
  /// Registering a policy does not activate it.
  void addScreenPolicy(ScreenPolicy policy) {
    ScreenPolicyController.instance.appPolicy = policy;
  }

  /// Configures screenshot and recording notifications for the app.
  ///
  /// Enable [detectCaptures] to receive events even on pages without a policy.
  /// Nylo invokes visible pages and their policies first, broadcasts a
  /// `ScreenCaptureEvent`, then calls [onCapture]. Each policy type receives
  /// the event once. Nylo does not wait for asynchronous handlers to finish.
  ///
  /// On Android, declare `android.permission.DETECT_SCREEN_CAPTURE` for
  /// screenshots and `android.permission.DETECT_SCREEN_RECORDING` for
  /// recording events in the app's `AndroidManifest.xml`.
  ///
  /// ```dart
  /// nylo.useScreenPolicy(
  ///   detectCaptures: true,
  ///   onCapture: (capture) => NyLogger.info(capture.toMap()),
  /// );
  /// ```
  void useScreenPolicy({
    bool detectCaptures = false,
    void Function(ScreenCapture capture)? onCapture,
  }) {
    final ScreenPolicyController controller = ScreenPolicyController.instance;
    controller.onCapture = onCapture;
    controller.detectCaptures = detectCaptures;
  }

  /// Enable or disable Nylo Live (`metro live:*` and live commands).
  ///
  /// Enabled by default in debug and profile builds. Release builds never
  /// register anything.
  void useLive([bool enabled = true]) {
    _useLive = enabled;
  }

  /// Whether Nylo Live should be installed when the app boots.
  bool shouldUseLive() => _useLive;

  /// Add toast notification styles to the registry.
  /// Pass a map of style IDs to widget factory functions.
  /// Accepts both [ToastStyleFactory] (static) and [ToastStyleDataFactory] (data-aware) values.
  ///
  /// Example:
  /// ```dart
  /// nylo.addToastNotifications({
  ///   'success': ToastNotification.style(
  ///     icon: Icon(Icons.check, color: Colors.green, size: 20),
  ///     color: Colors.green.shade50,
  ///     defaultTitle: 'Success',
  ///   ),
  ///   'new_follower': (data) => ToastNotification.style(
  ///     icon: CircleAvatar(backgroundImage: NetworkImage(data['avatar'])),
  ///     color: Colors.white,
  ///     defaultTitle: "${data['name']} followed you",
  ///   ),
  /// });
  /// ```
  void addToastNotifications(Map<String, dynamic> styles) {
    ToastNotificationRegistry.instance.registerAll(styles);
  }

  /// Set API decoders
  void addApiDecoders(Map<Type, dynamic> apiDecoders) {
    for (MapEntry<Type, dynamic> apiDecoder in apiDecoders.entries) {
      if (apiDecoder.value is NyApiService Function()) {
        _apiDecoders.addAll({apiDecoder.key: apiDecoder.value});
      }

      if (apiDecoder.value is NyApiService) {
        _singletonApiDecoders.addAll({apiDecoder.key: apiDecoder.value});
      }
    }
  }

  /// Get API decoders
  Map<Type, NyApiService Function()> getApiDecoders() => _apiDecoders;

  /// Add [events] to Nylo
  void addEvents(Map<Type, NyEvent> events) {
    _events.addAll(events);
  }

  /// Return all the registered events.
  Map<Type, NyEvent> getEvents() => _events;

  /// Add [modelDecoders] to Nylo
  void addModelDecoders(Map<Type, dynamic> modelDecoders) {
    _modelDecoders.addAll(modelDecoders);
    if (!Backpack.instance.isNyloInitialized()) {
      Backpack.instance.save("nylo", this);
    }
  }

  /// Return all the registered events.
  Map<Type, dynamic> getModelDecoders() => _modelDecoders;

  /// Return an event.
  NyEvent? getEvent(Type event) {
    assert(
      _events.containsKey(event),
      "Your events.dart file doesn't contain ${event.toString()}",
    );
    return _events[event];
  }

  /// Add an [EventBus] to your Nylo project.
  void addEventBus({int maxHistoryLength = 10, bool allowLogging = false}) {
    EventBus eventBus = EventBus(
      maxHistoryLength: maxHistoryLength,
      allowLogging: allowLogging,
    );
    const event = UpdateState();
    eventBus.watch(event);

    Backpack.instance.save("event_bus", eventBus);
  }

  /// Add appLoader
  void addLoader(Widget appLoader) {
    _appLoader = appLoader;
  }

  /// Add appLogo
  void addLogo(Widget appLogo) {
    _appLogo = appLogo;
  }

  /// Draws every form field in the app with [style], unless a form or
  /// field chooses another. See [FormFieldStyle].
  void addFormFieldStyle(FormFieldStyle style) {
    _formFieldStyle = style;
  }

  /// The app's [FormFieldStyle], or null for [FormFieldStyle.filled].
  FormFieldStyle? get formFieldStyle => _formFieldStyle;

  /// Add Controllers to your Nylo project.
  void addControllers(Map<Type, dynamic> controllers) {
    for (MapEntry<Type, dynamic> controllerDecoder in controllers.entries) {
      if (controllerDecoder.value is NyController Function()) {
        _controllerDecoders.addAll({
          controllerDecoder.key: controllerDecoder.value,
        });
      }

      if (controllerDecoder.value is NyController) {
        _singletonControllers.addAll({
          controllerDecoder.key: controllerDecoder.value,
        });
      }
    }

    if (!Backpack.instance.isNyloInitialized()) {
      Backpack.instance.save("nylo", this);
    }
  }

  /// Configure the app to use local timezone
  static Future<void> _configureLocalTimeZone() async {
    if (isTestMode || kIsWeb || Platform.isLinux) {
      return;
    }
    tz.initializeTimeZones();
    final TimezoneInfo timeZoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneName.identifier));
  }

  /// Get initialization settings
  InitializationSettings? getInitializationSettings() =>
      _initializationSettings;

  /// Get local notifications
  FlutterLocalNotificationsPlugin? getLocalNotifications() =>
      _localNotifications;

  /// Set local notifications
  void setLocalNotifications(
    FlutterLocalNotificationsPlugin localNotifications,
  ) {
    _localNotifications = localNotifications;
  }

  /// Get the local notifications plugin
  static Future<void> localNotifications(
    Function(FlutterLocalNotificationsPlugin localNotifications) callback,
  ) async {
    Nylo nylo = Nylo.instance;
    FlutterLocalNotificationsPlugin? flutterLocalNotifications = nylo
        .getLocalNotifications();
    if (flutterLocalNotifications == null) {
      flutterLocalNotifications = FlutterLocalNotificationsPlugin();
      nylo.setLocalNotifications(flutterLocalNotifications);
    }
    if (nylo.isFlutterLocalNotificationsInitialized) {
      await callback(flutterLocalNotifications);
      return;
    }
    nylo.isFlutterLocalNotificationsInitialized =
        await flutterLocalNotifications.initialize(
          settings:
              nylo.getInitializationSettings() ?? InitializationSettings(),
          onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
          onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
        ) ??
        false;
    await callback(flutterLocalNotifications);
  }

  @pragma('vm:entry-point')
  static void notificationTapBackground(
    NotificationResponse notificationResponse,
  ) {
    Function(NotificationResponse notificationResponse)?
    onDidReceiveBackgroundNotificationResponse = Nylo.instance
        .getOnDidReceiveBackgroundNotificationResponse();
    if (onDidReceiveBackgroundNotificationResponse != null) {
      onDidReceiveBackgroundNotificationResponse(notificationResponse);
    }
  }

  /// On did receive notification response
  static void onDidReceiveNotificationResponse(
    NotificationResponse notificationResponse,
  ) async {
    Function(NotificationResponse notificationResponse)?
    onDidReceiveNotificationResponse = Nylo.instance
        .getOnDidReceiveNotificationResponse();
    if (onDidReceiveNotificationResponse != null) {
      onDidReceiveNotificationResponse(notificationResponse);
    }
  }

  /// Get on did receive notification response
  Function(NotificationResponse notificationResponse)?
  getOnDidReceiveNotificationResponse() => _onDidReceiveLocalNotification;

  /// Get on did receive background notification response
  Function(NotificationResponse notificationResponse)?
  getOnDidReceiveBackgroundNotificationResponse() =>
      _onDidReceiveBackgroundNotificationResponse;

  /// Initialize Nylo
  ///
  /// [env] - The environment getter function from your generated env.g.dart file.
  /// Run `metro make:key` then `metro make:env` to generate this file.
  /// Example: `env: Env.get`
  ///
  /// [services] - List of services to initialize after setup completes.
  /// Services are initialized in order and must extend [Runnable] or [NyService].
  /// Supports both sync and async service factories (e.g., `Future<Runnable>`).
  ///
  /// Example:
  /// ```dart
  /// await Nylo.init(
  ///   env: Env.get,
  ///   setup: Boot.nylo,
  ///   services: [
  ///     // Async factory pattern - returns Future<Runnable>
  ///     FirebaseKit.init(
  ///       options: DefaultFirebaseOptions.currentPlatform,
  ///       services: [
  ///         FirebaseKitMessaging(sendTokenOnBoot: true),
  ///         FirebaseKitAnalytics(enableAutoTracking: true),
  ///       ],
  ///     ),
  ///     // Direct instantiation
  ///     MyCustomService(),
  ///   ],
  /// );
  ///
  /// // Later in your app, retrieve services:
  /// final firebase = service<FirebaseKit>();
  /// final messaging = firebase.getService<FirebaseKitMessaging>();
  /// ```
  ///
  /// Services go through three lifecycle phases:
  /// 1. `onInit()` - Called for each service in order
  /// 2. `onReady()` - Called after all services are initialized
  /// 3. `onAppReady()` - Called when the app is fully ready
  static Future<Nylo> init({
    required EnvGetter env,
    BootConfig? setup,
    Map<AppLifecycleState, Function()>? appLifecycle,
    List<FutureOr<Runnable>>? services,
  }) async {
    WidgetsFlutterBinding.ensureInitialized();
    // Register environment configuration first
    NyEnvRegistry.register(getter: env);

    Intl.defaultLocale = getEnv('DEFAULT_LOCALE', defaultValue: 'en');
    await Future.wait([
      initializeDateFormatting(),
      _configureLocalTimeZone().catchError((_) {
        // Timezone configuration failed, continue without it
      }),
    ]);

    Nylo nyloApp = Nylo();

    if (setup != null) {
      nyloApp = await setup.setup();
    }
    nyloApp._appLifecycle = appLifecycle;
    await Future.wait([
      if (!isTestMode)
        () async {
          try {
            nyloApp._cache = await NyCache.getInstance();
          } catch (e) {
            // Cache initialization failed (e.g. path_provider native library issue)
          }
        }(),
      NyThemeManager.instance.init(),
    ]);

    if (nyloApp._enableErrorStack == true) {
      await ErrorStack.init(
        level: nyloApp._errorStackLogLevel ?? ErrorStackLogLevel.verbose,
        initialRoute: nyloApp.getInitialRoute(),
        errorWidget: nyloApp._errorStackErrorWidget,
      );
      nyloApp.addNavigatorObserver(ErrorStackNavigatorObserver());
    }
    if (nyloApp._useLocalNotifications == true) {
      FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
          FlutterLocalNotificationsPlugin();
      if (nyloApp._initializationSettings != null) {
        nyloApp.setLocalNotifications(flutterLocalNotificationsPlugin);
      }
    }
    if (nyloApp._useDeepLinks == true && !isTestMode) {
      nyloApp._deepLinkHandler = NyDeepLinkHandler(
        fallbackRoute: nyloApp._deepLinkFallbackRoute,
      );
      try {
        await nyloApp._deepLinkHandler!.init();
        nyloApp._deepLinkHandler!.listen();
      } catch (e) {
        // Unsupported platform or plugin failure; continue without deep links.
        NyLogger.error(
          'Deep link initialization failed',
          context: {'error': e.toString()},
        );
      }
    }

    // Initialize services
    if (services != null && services.isNotEmpty) {
      // Resolve all FutureOr<Runnable> to Runnable instances
      // Async factories are independent of each other, so resolve them in
      // parallel; onInit/onReady/onAppReady below still run in list order.
      final List<Runnable> resolvedServices = await Future.wait(
        services.map((serviceOrFuture) async => await serviceOrFuture),
      );
      for (final resolvedService in resolvedServices) {
        // Register in the service registry by type
        Runnable.register(resolvedService);
      }
      _services = resolvedServices;

      // Phase 1: Initialize all services
      for (final service in resolvedServices) {
        await service.onInit();
      }
      // Phase 2: All services ready
      for (final service in resolvedServices) {
        await service.onReady();
      }
      // Phase 3: App fully ready (navigation available)
      for (final service in resolvedServices) {
        await service.onAppReady();
      }
    }

    // Expose live commands to Metro (debug and profile builds only)
    if (!kReleaseMode && nyloApp.shouldUseLive()) {
      NyLive.install(nyloApp);
    }

    Backpack.instance.save("nylo", nyloApp);

    // Call boot after all initialization is complete
    if (setup != null) {
      await setup.boot(nyloApp);
    }

    // PLAYBOOK_ON_BOOT in .env runs playbooks once the app is on screen.
    if (!kReleaseMode && !isTestMode) PlaybookRunner.startOnBoot();

    return nyloApp;
  }

  /// Initialize local notifications
  Future<bool?>? initializeLocalNotifications() async {
    return await _localNotifications?.initialize(
      settings: _initializationSettings!,
      onDidReceiveBackgroundNotificationResponse:
          _onDidReceiveBackgroundNotificationResponse,
      onDidReceiveNotificationResponse: _onDidReceiveLocalNotification,
    );
  }

  /// Get the current locale
  String get locale => NyLocalization.instance.locale.languageCode;

  /// Get appLoader
  Widget get getAppLoader => _appLoader;

  /// Get appLogo
  Widget get getAppLogo => _appLogo;

  /// Get Nylo from Backpack.
  /// Throws [StateError] if Nylo has not been initialized via [Nylo.init()].
  static Nylo get instance {
    if (!Backpack.instance.isNyloInitialized()) {
      throw StateError(
        'Nylo has not been initialized. Call Nylo.init() first.',
      );
    }
    return Backpack.instance.nylo();
  }

  /// Get appLoader
  static Widget appLoader() => instance.getAppLoader;

  /// Get appLogo
  static Widget appLogo() => instance.getAppLogo;

  /// Get events
  static Map<Type, NyEvent> events() => instance.getEvents();

  /// Get a service by type.
  ///
  /// Example:
  /// ```dart
  /// final firebase = Nylo.getService<FirebaseKit>();
  /// final messaging = firebase?.getService<FirebaseKitMessaging>();
  /// ```
  static T? getService<T extends Runnable>() {
    try {
      return _services.firstWhere((s) => s is T) as T;
    } catch (_) {
      return null;
    }
  }

  /// Check if a service is registered.
  ///
  /// Example:
  /// ```dart
  /// if (Nylo.hasService<FirebaseKit>()) {
  ///   // Firebase is available
  /// }
  /// ```
  static bool hasService<T extends Runnable>() {
    return _services.any((s) => s is T);
  }

  /// Get AppLifecycleState
  Map<AppLifecycleState, Function()>? get appLifecycleStates => _appLifecycle;

  /// Get api decoders
  static Map<Type, NyApiService> apiDecoders() {
    Map<Type, NyApiService> apiDecoders = {};
    for (MapEntry<Type, NyApiService Function()> e
        in instance._apiDecoders.entries) {
      apiDecoders.addAll({e.key: e.value()});
    }
    apiDecoders.addAll(instance._singletonApiDecoders);
    return apiDecoders;
  }

  /// Whether an API decoder is registered for [T].
  static bool hasApiDecoder<T>() =>
      instance._singletonApiDecoders.containsKey(T) ||
      instance._apiDecoders.containsKey(T);

  /// Get a API Decoder
  static NyApiService apiDecoder<T>() {
    final NyApiService? singleton = instance._singletonApiDecoders[T];
    if (singleton != null) return singleton;
    final NyApiService Function()? factory = instance._apiDecoders[T];
    if (factory != null) return factory();
    throw Exception("ApiService not found");
  }

  /// Add a navigator observer.
  void addNavigatorObserver(NavigatorObserver observer) {
    _navigatorObservers.add(observer);
  }

  /// Return all the registered navigator observers.
  List<NavigatorObserver> getNavigatorObservers() => _navigatorObservers;

  /// Remove a navigator observer.
  void removeNavigatorObserver(NavigatorObserver observer) {
    _navigatorObservers.remove(observer);
  }

  /// Add a route to the route history.
  static void addRouteHistory(Route<dynamic> route) {
    NyNavigator.instance.router.addRouteHistory(route);
  }

  /// Remove a route from the route history.
  static void removeRouteHistory(Route<dynamic> route) {
    NyNavigator.instance.router.removeRouteHistory(route);
  }

  /// Get the route history.
  static List<dynamic> getRouteHistory() {
    List<Map<String, dynamic>> list = [];
    List<Route<dynamic>> history = NyNavigator.instance.router
        .getRouteHistory();
    for (var route in history) {
      dynamic data = route.settings.arguments;
      if (data is ArgumentsWrapper) {
        data = data.getData();
      }
      if (data is NyArgument) {
        data = data.data;
      }
      list.add({
        "name": route.settings.name,
        "arguments": data,
        "route": route,
      });
    }
    return list;
  }

  /// Remove a route from the route history.
  static void removeLastRouteHistory() {
    NyNavigator.instance.router.removeLastRouteHistory();
  }

  /// Get current route
  static Route<dynamic>? getCurrentRoute() {
    return NyNavigator.instance.router.getCurrentRoute();
  }

  /// Get current route name
  static String? getCurrentRouteName() {
    return NyNavigator.instance.router.getCurrentRoute()?.settings.name;
  }

  /// Get current route arguments
  static dynamic getCurrentRouteArguments() {
    dynamic argumentsWrapper = NyNavigator.instance.router
        .getCurrentRoute()
        ?.settings
        .arguments;
    if (argumentsWrapper is ArgumentsWrapper) {
      return argumentsWrapper.getData();
    }
    return argumentsWrapper;
  }

  /// Get previous route name
  static String? getPreviousRouteName() {
    return NyNavigator.instance.router.getPreviousRoute()?.settings.name;
  }

  /// Get previous route arguments
  static dynamic getPreviousRouteArguments() {
    dynamic argumentsWrapper = NyNavigator.instance.router
        .getPreviousRoute()
        ?.settings
        .arguments;
    if (argumentsWrapper is ArgumentsWrapper) {
      return argumentsWrapper.getData();
    }
    return argumentsWrapper;
  }

  /// Get previous route
  static Route<dynamic>? getPreviousRoute() {
    return NyNavigator.instance.router.getPreviousRoute();
  }

  /// Get the current locale
  static String getLocale() {
    return NyLocalization.instance.locale.languageCode;
  }

  /// Check if the app is in debug mode
  static bool isDebuggingEnabled() {
    return getEnv('APP_DEBUG', defaultValue: false);
  }

  /// Check if the app is in production
  static bool isEnvProduction() {
    return getEnv('APP_ENV') == 'production';
  }

  /// Check if the app is in developing
  static bool isEnvDeveloping() {
    return getEnv('APP_ENV') == 'developing';
  }

  /// Check if [Nylo] is initialized
  static bool isInitialized() {
    return Backpack.instance.isNyloInitialized();
  }

  /// Check if the current route is [routeName]
  static bool isCurrentRoute(String routeName) =>
      getCurrentRouteName() == routeName;

  /// Check if the app can monitor data
  static void canMonitorAppUsage() {
    if (!Nylo.instance.shouldMonitorAppUsage()) {
      throw Exception("""\n
      You need to enable app usage monitoring in your Nylo instance.
      Go to your app_provider.dart file and add the following line:
      boot(Nylo nylo) async {
      ...
      nylo.monitorAppUsage(); // add this
      """);
    }
  }

  /// App launched - this method will increment the app launch count.
  static Future<void> appLaunched() async {
    await NyAppUsage.appLaunched();
  }

  /// App launch count - this method will return the app launch count.
  static Future<int?> appLaunchCount() async {
    return await NyAppUsage.appLaunchCount();
  }

  /// Days since first launch
  static Future<int> appTotalDaysSinceFirstLaunch() async {
    return await NyAppUsage.appTotalDaysSinceFirstLaunch();
  }

  /// Days since first launch
  static Future<DateTime?> appFirstLaunchDate() async {
    return await NyAppUsage.appFirstLaunchDate();
  }

  /// Schedule something to happen once
  static Future<void> scheduleOnce(String name, Function() callback) async {
    await NyScheduler.taskOnce(name, callback);
  }

  /// Schedule something to happen once daily
  static Future<void> scheduleOnceDaily(
    String name,
    Function() callback, {
    DateTime? endAt,
  }) async {
    await NyScheduler.taskDaily(name, callback, endAt: endAt);
  }

  /// Schedule something to happen once after a date
  static Future<void> scheduleOnceAfterDate(
    String name,
    Function() callback, {
    required DateTime date,
  }) async {
    await NyScheduler.taskOnceAfterDate(name, callback, date: date);
  }

  /// Wipe all storage data.
  /// [excludeKeys] - Optional list of keys to exclude from deletion.
  /// [andFromBackpack] - Whether to also remove data from Backpack (default: true).
  static Future<void> wipeStorage({
    List<String>? excludeKeys,
    bool andFromBackpack = true,
  }) async {
    await NyStorage.deleteAll(
      andFromBackpack: andFromBackpack,
      excludeKeys: excludeKeys,
    );
  }

  /// Check if the router contains specific [routes]
  static bool containsRoutes(List<String> routes) {
    return NyNavigator.instance.router.containsRoutes(routes);
  }

  /// Check if the router contains specific [route]
  static bool containsRoute(String route) {
    return NyNavigator.instance.router.containsRoutes([route]);
  }

  /// Get the auth user
  static T? user<T>() {
    return Backpack.instance.read<T>(authKey());
  }

  /// Get the auth user
  static String authKey() {
    String? authKey = instance.authStorageKey;
    if (authKey == null) {
      throw Exception("Auth key is not set in your Nylo instance");
    }
    return instance.authStorageKey!;
  }

  /// Get the auth key
  String? getAuthKey() {
    return authStorageKey;
  }

  /// Add an auth key to the Nylo instance
  void addAuthKey(String key) {
    authStorageKey = key;
  }

  /// Configure Nylo with all settings in a single call.
  ///
  /// This method provides a cleaner way to initialize Nylo by consolidating
  /// all configuration options into a single method call.
  ///
  /// Example:
  /// ```dart
  /// await nylo.configure(
  ///   loader: DesignConfig.loader,
  ///   logo: DesignConfig.logo,
  ///   formFieldStyle: DesignConfig.formFieldStyle,
  ///   themes: appThemes,
  ///   initialThemeId: 'light_theme',
  ///   toastNotifications: ToastNotificationConfig.styles,
  ///   modelDecoders: modelDecoders,
  ///   controllers: controllers,
  ///   apiDecoders: apiDecoders,
  ///   authKey: StorageKeysConfig.auth,
  ///   syncKeys: StorageKeysConfig.syncedOnBoot,
  ///   disks: FileStorageConfig.disks,
  ///   defaultDisk: FileStorageConfig.defaultDisk,
  ///   screenPolicy: const AppScreenPolicy(),
  ///   useErrorStack: true,
  ///   monitorAppUsage: true,
  ///   localization: LocalizationConfig(
  ///     localeType: localeType,
  ///     languageCode: 'en',
  ///     assetsDirectory: 'lang/',
  ///   ),
  /// );
  /// ```
  Future<void> configure({
    // UI
    Widget? loader,
    Widget? logo,
    FormFieldStyle? formFieldStyle,

    // Themes
    List<BaseThemeConfig>? themes,
    String? initialThemeId,

    // Notifications
    Map<String, dynamic>? toastNotifications,

    // Decoders & Controllers
    Map<Type, dynamic>? modelDecoders,
    Map<Type, dynamic>? controllers,
    Map<Type, dynamic>? apiDecoders,

    // Events
    Map<Type, NyEvent>? events,
    // Auth & Storage
    String? authKey,
    dynamic syncKeys,

    // File storage
    Map<String, DiskConfig>? disks,
    String? defaultDisk,

    // Screen policy
    ScreenPolicy? screenPolicy,

    // Features
    bool useErrorStack = false,
    ErrorStackLogLevel? errorStackLevel,
    Widget Function(FlutterErrorDetails)? errorStackWidget,
    bool monitorAppUsage = false,
    bool showDateTimeInLogs = false,
    bool broadcastEvents = false,
    NyLogCallback? onLog,

    // Live commands (metro live:*)
    Map<String, LiveCommand Function()>? liveCommands,
    Map<String, Seeder Function()>? seeders,
    Map<String, Playbook Function()>? playbooks,
    bool? useLive,

    // Localization
    NyLocalizationConfig? localization,
  }) async {
    // Localization
    if (localization != null) {
      await NyLocalization.instance.init(
        localeType: localization.localeType,
        languageCode: localization.languageCode,
        assetsDirectory: localization.assetsDirectory,
      );
    }

    // UI
    if (loader != null) addLoader(loader);
    if (logo != null) addLogo(logo);
    if (formFieldStyle != null) addFormFieldStyle(formFieldStyle);

    // Themes
    if (themes != null) {
      NyThemeManager.instance.registerThemes(
        themes,
        initialThemeId: initialThemeId,
      );
    }

    // Notifications
    if (toastNotifications != null) {
      addToastNotifications(toastNotifications);
    }

    // Decoders & Controllers
    if (modelDecoders != null) addModelDecoders(modelDecoders);
    if (controllers != null) addControllers(controllers);
    if (apiDecoders != null) addApiDecoders(apiDecoders);

    // Events
    if (events != null) addEvents(events);

    // Auth & Storage
    if (authKey != null) addAuthKey(authKey);
    if (syncKeys != null) await this.syncKeys(syncKeys);

    // File storage
    if (disks != null || defaultDisk != null) {
      FileStorage.configure(disks: disks, defaultDisk: defaultDisk);
    }

    // Screen policy
    if (screenPolicy != null) addScreenPolicy(screenPolicy);

    // Features
    if (useErrorStack) {
      this.useErrorStack(
        level: errorStackLevel ?? ErrorStackLogLevel.verbose,
        errorWidget: errorStackWidget,
      );

      // Auto-wire NyLogger to DevPanelStore
      NyLogger.onLog = (entry) {
        // Forward to DevPanelStore
        switch (entry.type) {
          case 'debug':
            DevPanelStore.instance.debug(entry.message);
            break;
          case 'info':
            DevPanelStore.instance.info(entry.message);
            break;
          case 'error':
            DevPanelStore.instance.error(entry.message);
            break;
          case 'warning':
            DevPanelStore.instance.warning(entry.message);
            break;
          default:
            DevPanelStore.instance.debug(entry.message);
        }
        // Also call user's custom callback if provided
        onLog?.call(entry);
      };
    } else if (onLog != null) {
      // No ErrorStack, just use custom callback
      NyLogger.onLog = onLog;
    }
    if (monitorAppUsage) this.monitorAppUsage();
    if (showDateTimeInLogs) this.showDateTimeInLogs();
    if (broadcastEvents) this.broadcastEvents(true);

    // Live commands
    if (liveCommands != null) addLiveCommands(liveCommands);
    if (seeders != null) addSeeders(seeders);
    if (playbooks != null) addPlaybooks(playbooks);
    if (useLive != null) this.useLive(useLive);
  }

  /// Sync a model to the backpack instance.
  void syncToBackpack(String key, dynamic data) {
    Backpack.instance.save(key, data);
  }
}
