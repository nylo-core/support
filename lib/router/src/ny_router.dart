import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/scheduler.dart';

import '/nylo.dart';
import '/screen_policy/src/screen_policy.dart';
import '/screen_policy/src/screen_policy_controller.dart';
import '/helpers/ny_helpers.dart';
import '/widgets/ny_widgets.dart';
import 'errors/route_not_found.dart';
import 'models/arguments_wrapper.dart';
import 'models/ny_page_transition_settings.dart';
import 'models/ny_query_parameters.dart';
import 'models/nyrouter_route_guard.dart';
import 'models/nyrouter_options.dart';
import 'models/nyrouter_route.dart';
import 'models/ny_argument.dart';
import 'ui/page_not_found.dart';
import 'page_transition/page_transition.dart';
import 'route_matcher.dart';
import 'ny_navigator.dart';

/// Type definition for the route view.
typedef RouteView = (String, Widget Function(BuildContext context));

typedef NyRouteView = Widget Function(BuildContext context);

/// The [NavigationType] enum is used to define the type of navigation to be
enum NavigationType {
  push,
  pushReplace,
  pushAndRemoveUntil,
  popAndPushNamed,
  pushAndForgetAll,
}

/// NyRouterRoute manages routing, registering routes with transitions, navigating to
/// routes, closing routes. It is a thin layer on top of [Navigator] to help
/// you encapsulate and manage routing at one place.
class NyRouter {
  NyRouter({this.options = const NyRouterOptions()}) {
    if (options.navigatorKey != null) {
      _navigatorKey = options.navigatorKey;
    } else {
      _navigatorKey = GlobalKey<NavigatorState>();
    }
  }

  /// Configuration options for [NyRouterRoute].
  ///
  /// Check out [NyRouterRouteOptions] for available options.
  final NyRouterOptions options;

  /// Logs a debug message if logging is enabled.
  void _log(String message) {
    if (options.isLoggingEnabled) {
      NyLogger.debug('[NyRouter] $message');
    }
  }

  /// Store all the mappings of route names and corresponding [NyRouterRouteRoute]
  /// Used to generate routes
  final Map<String, NyRouterRoute> _routeUnknownMappings = {};

  /// Store all the mappings of route names and corresponding [NyRouterRouteRoute]
  /// Used to generate routes
  Map<String, NyRouterRoute> _routeNameMappings = {};

  /// A navigator key lets NyRouterRoute grab the [NavigatorState] from a [MaterialApp]
  /// or a [CupertinoApp]. All navigation operations (push, pop, etc) are carried
  /// out using this [NavigatorState].
  ///
  /// This is the same [NavigatorState] that is returned by [Navigator.of(context)]
  /// (when there is only a single [Navigator] in Widget tree, i.e. from [MaterialApp]
  /// or [CupertinoApp]).
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Stores the history of routes visited.
  final List<Route<dynamic>> _routeHistory = [];

  GlobalKey<NavigatorState>? get navigatorKey => _navigatorKey;

  /// Get the registered routes names as a list.
  List<String> getRegisteredRouteNames() => _routeNameMappings.keys.toList();

  /// Get the registered routes as a list.
  Map<String, NyRouterRoute> getRegisteredRoutes() => _routeNameMappings;

  /// Update the registered routes.
  void updateRegisteredRoutes(Map<String, NyRouterRoute> router) {
    _routeNameMappings = router;
    _precompileRoutes(router.keys);
  }

  /// Get the unknown routes as a list.
  Map<String, NyRouterRoute> getUnknownRoutes() => _routeUnknownMappings;

  /// Set the registered routes.
  void setRegisteredRoutes(Map<String, NyRouterRoute> routes) {
    _routeNameMappings.addAll(routes);
    _precompileRoutes(routes.keys);
  }

  /// Set the unknown routes.
  void setUnknownRoutes(Map<String, NyRouterRoute> routes) {
    _routeUnknownMappings.addAll(routes);
  }

  /// Set the registered routes.
  void setNyRoutes(NyRouter router) {
    final Map<String, NyRouterRoute> routes = router.getRegisteredRoutes();
    _routeNameMappings.addAll(routes);
    _precompileRoutes(routes.keys);
  }

  /// Compile route patterns once, at registration, so [RouteMatcher] reuses
  /// the normalised segments on every navigation.
  void _precompileRoutes(Iterable<String> patterns) {
    for (final String pattern in patterns) {
      RouteMatcher.precompile(pattern);
    }
  }

  /// Checks if the route name mappings contain a route name.
  bool routeNameMappingsContains(String name) {
    bool routeNamedArg = isRouteNamedArg(name);
    if (routeNamedArg) {
      return true;
    }
    return _routeNameMappings.containsKey(name);
  }

  /// Check if the route is a named argument route.
  /// Returns true if the name matches a route pattern with parameters.
  bool isRouteNamedArg(String name) {
    // Quick check: if the route exists directly, it's not a named arg pattern
    if (_routeNameMappings.containsKey(name)) {
      return false;
    }
    // Check if this name matches any parameterized route pattern
    return RouteMatcher(name).findMatch(_routeNameMappings) != null;
  }

  /// Retrieves the arguments passed in when calling the [navigate] function.
  ///
  /// Returned arguments are casted with the type provided, the type will always
  /// be a subtype of [NyArgument].
  ///
  /// Make sure to provide the appropriate type, that is, provide the same type
  /// as the one passed while calling [navigate], else a cast error will be
  /// thrown.
  static T? args<T extends NyArgument?>(BuildContext context) {
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (route == null) return null;
    final Object? arguments = route.settings.arguments;
    if (arguments is! ArgumentsWrapper) return null;
    return arguments.baseArguments as T?;
  }

  /// Updates a named [route].
  void updateRoute(NyRouterRoute route) {
    _routeNameMappings[route.name] = route;
    RouteMatcher.precompile(route.name);
  }

  /// Group routes
  /// [settings] is a function that returns a map of settings.
  /// [router] is a function that returns a router.
  ///
  /// A `'transition_type'` setting applies to the routes in the group that
  /// don't set their own transition. An unknown route declared in the group
  /// is registered too.
  ///
  /// Set `'screen_policy'` to a [ScreenPolicy], `true` for the app default,
  /// or `false` to opt out. Routes inherit the innermost group setting
  /// unless they specify their own policy.
  /// Example:
  /// ```dart
  /// group(() {
  ///  return {
  ///  'prefix': '/auth',
  ///  'route_guards': [AuthGuard()]
  ///  };
  ///  }, (router) {
  ///   router.route(AccountPage.path, (_) => AccountPage());
  ///   router.route(AccountSettingsPage.path, (_) => AccountSettingsPage());
  ///  });
  void group(
    Map<String, dynamic> Function() settings,
    Function(NyRouter router) router,
  ) {
    NyRouter nyRouter = NyRouter();
    router(nyRouter);

    List<RouteGuard> routeGuards = [];
    String? prefix;
    TransitionType? transitionType;
    PageTransitionType? transition;
    PageTransitionSettings? pageTransitionSettings;

    Map<String, dynamic> routeConfig = settings();
    if (routeConfig.containsKey('route_guards') &&
        routeConfig['route_guards'] is List<RouteGuard>) {
      routeGuards = routeConfig['route_guards'] as List<RouteGuard>;
    }

    if (routeConfig.containsKey('prefix') && routeConfig['prefix'] is String) {
      prefix = routeConfig['prefix'] as String;
    }

    if (routeConfig.containsKey('transition_type') &&
        routeConfig['transition_type'] is TransitionType) {
      transitionType = routeConfig['transition_type'] as TransitionType;
    }

    if (routeConfig.containsKey('transition') &&
        routeConfig['transition'] is PageTransitionType) {
      transition = routeConfig['transition'] as PageTransitionType;
    }

    final Object? screenPolicy = routeConfig['screen_policy'];

    if (routeConfig.containsKey('transition_settings') &&
        routeConfig['transition_settings'] is PageTransitionSettings) {
      pageTransitionSettings =
          routeConfig['transition_settings'] as PageTransitionSettings;
    }

    if (transitionType != null) {
      transition = transitionType.pageTransitionType;
      pageTransitionSettings = transitionType.pageTransitionSettings;
    }

    nyRouter.getRegisteredRoutes().forEach((key, NyRouterRoute route) {
      if (routeGuards.isNotEmpty) {
        route.addRouteGuards(routeGuards);
      }
      route.applyGroupScreenPolicy(screenPolicy);
      if (prefix != null) {
        NyNavigator.instance.prefixRoutes[key] = prefix;
        route.addPrefixToName(prefix);
      }
      _applyDefaultTransition(route, transition, pageTransitionSettings);
    });

    nyRouter.getUnknownRoutes().forEach((key, NyRouterRoute route) {
      if (routeGuards.isNotEmpty) {
        route.addRouteGuards(routeGuards);
      }
      route.applyGroupScreenPolicy(screenPolicy);
      _applyDefaultTransition(route, transition, pageTransitionSettings);
    });

    setNyRoutes(nyRouter);
    setUnknownRoutes(nyRouter.getUnknownRoutes());

    assert(
      _routeNameMappings.entries
              .where((element) => element.value.getInitialRoute() == true)
              .length <=
          1,
      'Your project has more than one initial route defined, please check your router file.',
    );
  }

  /// Gives [route] the [type] and [settings] when it has no transition of
  /// its own. A route that set a transition when it was added keeps it, so a
  /// [group] or [nyRoutes] default only fills the gaps.
  static void _applyDefaultTransition(
    NyRouterRoute route,
    PageTransitionType? type,
    PageTransitionSettings? settings,
  ) {
    if (route.getTransitionType != null || route.pageTransitionType != null) {
      return;
    }
    if (type != null) {
      route.pageTransitionType = type;
    }
    if (settings != null) {
      route.pageTransitionSettings ??= settings;
    }
  }

  /// Applies [transitionType] to every route, including the unknown route,
  /// that was added without a transition of its own.
  void applyDefaultTransition(TransitionType transitionType) {
    for (final NyRouterRoute route in [
      ..._routeNameMappings.values,
      ..._routeUnknownMappings.values,
    ]) {
      _applyDefaultTransition(
        route,
        transitionType.pageTransitionType,
        transitionType.pageTransitionSettings,
      );
    }
  }

  /// Add a new route with a [RouteView].
  NyRouterRoute add(
    RouteView routeView, {
    TransitionType? transitionType,
    @Deprecated(
      'Use transitionType instead to specify the page transition type.\nE.g. TransitionType.fadeIn()',
    )
    PageTransitionType? transition,
    @Deprecated(
      'Use transitionType instead to specify the page transition settings.\nE.g. TransitionType.fadeIn(curve: Curves.easeIn)',
    )
    PageTransitionSettings? pageTransitionSettings,
    List<RouteGuard>? routeGuards,
    bool initialRoute = false,
    bool unknownRoute = false,
    bool authenticatedRoute = false,
  }) {
    if (transitionType != null) {
      transition = transitionType.pageTransitionType;
      pageTransitionSettings = transitionType.pageTransitionSettings;
    }

    NyRouterRoute nyRouterRoute = NyRouterRoute(
      name: routeView.$1,
      view: (context) => routeView.$2(context),
      transitionType: transitionType,
      pageTransitionType: transition,
      pageTransitionSettings: pageTransitionSettings,
      routeGuards: routeGuards,
      initialRoute: initialRoute,
      unknownRoute: unknownRoute,
      authPage: authenticatedRoute,
    );
    _addRoute(nyRouterRoute, unknownRoute: unknownRoute);

    assert(
      _routeNameMappings.entries
              .where((element) => element.value.getInitialRoute() == true)
              .length <=
          1,
      'Your project has more than one initial route defined, please check your router file.',
    );

    return nyRouterRoute;
  }

  /// Add a new route with a widget.
  NyRouterRoute route(
    String name,
    NyRouteView view, {
    TransitionType? transitionType,
    @Deprecated(
      'Use transitionType instead to specify the page transition type.\nE.g. TransitionType.fadeIn()',
    )
    PageTransitionType? transition,
    @Deprecated(
      'Use transitionType instead to specify the page transition settings.\nE.g. TransitionType.fadeIn(curve: Curves.easeIn)',
    )
    PageTransitionSettings? pageTransitionSettings,
    List<RouteGuard>? routeGuards,
    bool initialRoute = false,
    bool unknownRoute = false,
    bool authenticatedRoute = false,
  }) {
    if (transitionType != null) {
      transition = transitionType.pageTransitionType;
      pageTransitionSettings = transitionType.pageTransitionSettings;
    }

    NyRouterRoute nyRouterRoute = NyRouterRoute(
      name: name,
      view: view,
      transitionType: transitionType,
      pageTransitionType: transition,
      pageTransitionSettings: pageTransitionSettings,
      routeGuards: routeGuards,
      initialRoute: initialRoute,
      unknownRoute: unknownRoute,
      authPage: authenticatedRoute,
    );
    _addRoute(nyRouterRoute, unknownRoute: unknownRoute);

    assert(
      _routeNameMappings.entries
              .where((element) => element.value.getInitialRoute() == true)
              .length <=
          1,
      'Your project has more than one initial route defined, please check your router file.',
    );

    return nyRouterRoute;
  }

  /// Add a new route to [NyRouterRoute].
  ///
  /// Route is stored in [_routeNameMappings].
  ///
  /// If a route is provided with a name that was previously added, it will
  /// override the old one.
  void _addRoute(NyRouterRoute route, {bool unknownRoute = false}) {
    if (unknownRoute == true) {
      if (_routeUnknownMappings.containsKey(route.name)) {
        NyLogger.info(
          "Route has already been registered before. Overriding it!",
          context: {'route': route.name},
        );
      }

      _routeUnknownMappings[route.name] = route;
      NyNavigator.instance.router = this;
      return;
    }
    if (_routeNameMappings.containsKey(route.name)) {
      NyLogger.info(
        "Route has already been registered before. Overriding it!",
        context: {'route': route.name},
      );
    }
    _routeNameMappings[route.name] = route;
    RouteMatcher.precompile(route.name);
    NyNavigator.instance.router = this;
  }

  /// Retrieves the auth route name from your router.
  String? getAuthRouteName() {
    List<MapEntry<String, NyRouterRoute>> authRoutes = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .entries
        .where((element) => element.value.getAuthRoute() == true)
        .toList();

    if (authRoutes.isNotEmpty && Nylo.user() != null) {
      return authRoutes.first.value.name;
    }
    return null;
  }

  /// Retrieves the initial route name from your router.
  String getInitialRouteName() {
    NyNavigator.instance.router._applyPreviewDefines();

    // Check for preview routes FIRST (highest priority)
    List<MapEntry<String, NyRouterRoute>> previewRoutes = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .entries
        .where((element) => element.value.getPreviewRoute() == true)
        .toList();

    if (previewRoutes.isNotEmpty) {
      return previewRoutes.first.value.name;
    }

    List<MapEntry<String, NyRouterRoute>> initialRoutes = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .entries
        .where(
          (element) =>
              element.value.getInitialRoute() == true &&
              element.value.getWhen(),
        )
        .toList();

    if (initialRoutes.isNotEmpty) {
      return initialRoutes.first.value.name;
    }
    return "/";
  }

  /// Retrieves the unknown route name from your router.
  String getUnknownRouteName() {
    List<MapEntry<String, NyRouterRoute>> routes = NyNavigator
        .instance
        .router
        ._routeUnknownMappings
        .entries
        .where((element) => element.value.getUnknownRoute() == true)
        .toList();

    if (routes.isNotEmpty) {
      return routes.first.value.name;
    }
    return "/";
  }

  /// Find the initial route.
  static String getInitialRoute() {
    NyNavigator.instance.router._applyPreviewDefines();

    // Check for preview routes FIRST (highest priority)
    List<MapEntry<String, NyRouterRoute>> previewRoutes = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .entries
        .where((element) => element.value.getPreviewRoute() == true)
        .toList();

    if (previewRoutes.isNotEmpty) {
      return previewRoutes.first.value.name;
    }

    List<MapEntry<String, NyRouterRoute>> authRoutes = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .entries
        .where((element) => element.value.getAuthRoute() == true)
        .toList();

    if (authRoutes.isNotEmpty && Nylo.user() != null) {
      return authRoutes.first.value.name;
    }

    List<MapEntry<String, NyRouterRoute>> initialRoutes = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .entries
        .where((element) => element.value.getInitialRoute() == true)
        .toList();

    if (initialRoutes.isNotEmpty) {
      return initialRoutes.first.value.name;
    }
    return "/";
  }

  /// Find the unknown route.
  static NyRouterRoute getUnknownRoute() {
    List<MapEntry<String, NyRouterRoute>> unknownRoutes = NyNavigator
        .instance
        .router
        ._routeUnknownMappings
        .entries
        .where((element) => element.value.getUnknownRoute() == true)
        .toList();

    if (unknownRoutes.isNotEmpty) {
      return unknownRoutes.first.value;
    }

    return NyRouterRoute(name: "/404", view: (context) => const PageNotFound());
  }

  /// Add a list of routes at once.
  void addRoutes(List<NyRouterRoute> routes) {
    if (routes.isNotEmpty) {
      for (var route in routes) {
        _addRoute(route);
      }
    }
    NyNavigator.instance.router = this;
  }

  /// Function used to navigate pages.
  ///
  /// [name] is the route name that was registered using [addRoute].
  ///
  /// [args] are optional arguments that can be passed to the next page.
  /// To retrieve these arguments use [args] method on [NyRouterRoute].
  ///
  /// [navigationType] can be specified to choose from various navigation
  /// strategies such as [NavigationType.push], [NavigationType.pushReplace],
  /// [NavigationType.pushAndRemoveUntil].
  ///
  /// [removeUntilPredicate] should be provided if using
  /// [NavigationType.pushAndRemoveUntil] strategy.
  ///
  /// Returns the result from the navigated page, or `null` if navigation was
  /// cancelled by a route guard redirect.
  Future<T?> navigate<T>(
    String name, {
    NyArgument? args,
    NavigationType navigationType = NavigationType.push,
    dynamic result,
    bool Function(Route<dynamic> route)? removeUntilPredicate,
    TransitionType? transitionType,
    PageTransitionType? pageTransitionType,
    PageTransitionSettings? pageTransitionSettings,
  }) async {
    assert(
      navigationType != NavigationType.pushAndRemoveUntil ||
          removeUntilPredicate != null,
    );

    await _mountedNavigator(name);

    if (transitionType != null) {
      pageTransitionType = transitionType.pageTransitionType;
      pageTransitionSettings = transitionType.pageTransitionSettings;
    }

    Uri? uriSettingName;
    try {
      uriSettingName = Uri.parse(name);
    } on FormatException catch (e) {
      NyLogger.error(e.toString());
    }

    String routeName = name;
    if (uriSettingName != null) {
      routeName = uriSettingName.path;
    }

    NyQueryParameters? nyQueryParameters;
    if (uriSettingName != null && uriSettingName.queryParameters.isNotEmpty) {
      nyQueryParameters = NyQueryParameters(uriSettingName.queryParameters);
    }

    final _RouteResolution resolution = _resolveRouteName(routeName);
    if (resolution.route == null) {
      _checkAndThrowRouteNotFound(routeName, args, navigationType);
    }

    final NyRouterRoute? targetRoute = resolution.route;

    _log('Navigating to: $routeName (type: ${navigationType.name})');

    // Execute route guards before navigation
    if (targetRoute != null) {
      final List<RouteGuard> guards = targetRoute.getRouteGuards();
      if (guards.isNotEmpty) {
        // Create the initial route context
        RouteContext currentContext = RouteContext(
          context: navigatorKey?.currentContext,
          data: args?.data,
          queryParameters: nyQueryParameters?.data ?? {},
          routeName: routeName,
          originalRouteName: name,
        );

        for (final guard in guards) {
          _log('Running route guard: ${guard.runtimeType}');

          // Check if this is a new-style NyRouteGuard
          if (guard is NyRouteGuard) {
            guard.setRouteContext(currentContext);
            final GuardResult result = await guard.onBefore(currentContext);

            if (result == GuardResult.handled) {
              // Check if guard requested a redirect
              if (guard.redirectConfig != null) {
                final RedirectConfig config = guard.redirectConfig!;
                _log('Route guard redirected to: ${config.path}');
                final RouteData routeData = RouteData.fromRedirectConfig(
                  config,
                );
                await routeData.routeToPage();
              }
              return null;
            }

            // Pass modified data to next guard
            if (guard.hasModifiedData) {
              currentContext = currentContext.withData(guard.modifiedData);
              // Update args with modified data for the route
              args = NyArgument(guard.modifiedData);
            }
          } else {
            // Legacy RouteGuard support
            final pageRequest = PageRequest(
              context: navigatorKey?.currentContext,
              nyArgument: args,
              queryParameters: nyQueryParameters?.data,
            );
            final PageRequest? guardResult = await guard.onRequest(pageRequest);
            if (guardResult != null &&
                guardResult.isRedirect &&
                guardResult.routeData != null) {
              _log('Route guard redirected to: ${guardResult.routeData!.path}');
              await guardResult.routeData!.routeToPage();
              return null;
            }
          }
        }
      }
    }

    // Block captures before the page appears. A pending hold keeps the block
    // on until the page's own hold takes over, a frame after the push.
    final ScreenPolicy? screenPolicy = targetRoute?.getScreenPolicy();
    ScreenPolicyHoldHandle? pendingScreenPolicy;
    if (screenPolicyApplies(screenPolicy)) {
      pendingScreenPolicy = ScreenPolicyController.instance.hold(screenPolicy!);
      await ScreenPolicyController.instance.waitUntilApplied(route: routeName);
    }

    final Future<dynamic> navigation = _navigate(
      routeName,
      args,
      navigationType,
      result,
      removeUntilPredicate,
      pageTransitionType,
      pageTransitionSettings,
      queryParameters: nyQueryParameters,
      originalRouteName: name,
      resolution: resolution,
    );
    if (pendingScreenPolicy != null) {
      final ScreenPolicyHoldHandle pending = pendingScreenPolicy;
      SchedulerBinding.instance.endOfFrame
          .then((_) => SchedulerBinding.instance.endOfFrame)
          .whenComplete(pending.release);
    }
    final dynamic navigationResult = await navigation;

    // Execute onAfter lifecycle for guards
    if (targetRoute != null) {
      final RouteContext<Object> afterContext = RouteContext(
        context: navigatorKey?.currentContext,
        data: args?.data,
        queryParameters: nyQueryParameters?.data ?? {},
        routeName: routeName,
        originalRouteName: name,
      );

      for (final RouteGuard guard in targetRoute.getRouteGuards()) {
        if (guard is NyRouteGuard) {
          await guard.onAfter(afterContext);
        }
      }
    }

    return navigationResult as T?;
  }

  /// Resolves [name] against the route table in a single pass.
  _RouteResolution _resolveRouteName(String name) {
    final NyRouterRoute? direct = _routeNameMappings[name];
    if (direct != null) {
      return _RouteResolution(route: direct);
    }
    final RouteMatch? match = RouteMatcher(name).findMatch(_routeNameMappings);
    return _RouteResolution(route: match?.route, match: match);
  }

  /// Actual navigation is delegated by [navigate] method to this method.
  ///
  /// [name] is the route name that was registered using [addRoute].
  ///
  /// [args] are optional arguments that can be passed to the next page.
  /// To retrieve these arguments use [arguments] method on [NyRouterRoute].
  ///
  /// [navigationType] can be specified to choose from various navigation
  /// strategies such as [NavigationType.push], [NavigationType.pushReplace],
  /// [NavigationType.pushAndRemoveUntil].
  ///
  /// [removeUntilPredicate] should be provided is using
  /// [NavigationType.pushAndRemoveUntil] strategy.
  Future<dynamic> _navigate(
    String name,
    NyArgument? args,
    NavigationType navigationType,
    dynamic result,
    bool Function(Route<dynamic> route)? removeUntilPredicate,
    PageTransitionType? pageTransitionType,
    PageTransitionSettings? pageTransitionSettings, {
    NyQueryParameters? queryParameters,
    String? originalRouteName,
    _RouteResolution? resolution,
  }) async {
    final argsWrapper = ArgumentsWrapper(
      baseArguments: args,
      pageTransitionType: pageTransitionType,
      queryParameters: queryParameters,
      pageTransitionSettings: pageTransitionSettings,
    );
    argsWrapper.guardsEvaluatedFor = resolution?.route;

    String? pushName;
    Map<String, String> routePrefixes = NyNavigator.instance.prefixRoutes;

    if (routePrefixes.containsKey(name)) {
      String? prefix = routePrefixes[name];
      if (prefix != null) {
        if (argsWrapper.baseArguments?.data == null) {
          argsWrapper.baseArguments = NyArgument({});
        }
        argsWrapper.prefix = prefix;
        pushName = (routePrefixes[name]! + name);
      }
    }

    if (pushName == null && resolution != null) {
      argsWrapper.resolvedForName = name;
      argsWrapper.resolvedMatch = resolution.match;
    }

    final NavigatorState navigator = await _mountedNavigator(name);

    switch (navigationType) {
      case NavigationType.push:
        return await navigator.pushNamed(
          pushName ?? name,
          arguments: argsWrapper,
        );
      case NavigationType.pushReplace:
        return await navigator.pushReplacementNamed(
          pushName ?? name,
          result: result,
          arguments: argsWrapper,
        );
      case NavigationType.pushAndRemoveUntil:
        return await navigator.pushNamedAndRemoveUntil(
          pushName ?? name,
          removeUntilPredicate!,
          arguments: argsWrapper,
        );
      case NavigationType.popAndPushNamed:
        return await navigator.popAndPushNamed(
          pushName ?? name,
          result: result,
          arguments: argsWrapper,
        );
      case NavigationType.pushAndForgetAll:
        return await navigator.pushNamedAndRemoveUntil(
          pushName ?? name,
          (_) => false,
          arguments: argsWrapper,
        );
    }
  }

  /// How long [navigate] waits for a [Navigator] to mount on [navigatorKey]
  /// before giving up.
  static const Duration navigatorMountTimeout = Duration(seconds: 30);

  /// Returns the [NavigatorState] behind [navigatorKey], waiting for it to
  /// mount when navigation is requested before the app's first frame, e.g.
  /// from a provider's `boot` or an event fired during startup.
  ///
  /// Throws a [StateError] if nothing mounts within [navigatorMountTimeout].
  Future<NavigatorState> _mountedNavigator(String name) async {
    NavigatorState? navigator = navigatorKey?.currentState;
    if (navigator != null) return navigator;

    _log('Waiting for the navigator to mount before navigating to: $name');
    const Duration interval = Duration(milliseconds: 16);
    Duration waited = Duration.zero;
    while ((navigator = navigatorKey?.currentState) == null) {
      if (waited >= navigatorMountTimeout) {
        throw StateError(
          'Cannot navigate to "$name": no Navigator mounted on '
          'NyNavigator.instance.router.navigatorKey within '
          '${navigatorMountTimeout.inSeconds}s. Pass that key to your '
          'MaterialApp, or navigate after the app has been built.',
        );
      }
      await Future.delayed(interval);
      waited += interval;
    }
    return navigator!;
  }

  /// Get the previous route.
  Route<dynamic>? getPreviousRoute() {
    if (_routeHistory.length < 2) return null;
    return _routeHistory[_routeHistory.length - 2];
  }

  /// Get the current route.
  Route<dynamic>? getCurrentRoute() {
    if (_routeHistory.isEmpty) return null;
    return _routeHistory[_routeHistory.length - 1];
  }

  /// Add the route to the history.
  void addRouteHistory(Route<dynamic> route) {
    _routeHistory.add(route);
  }

  /// Remove the route from the history.
  void removeRouteHistory(Route<dynamic> route) {
    _routeHistory.remove(route);
  }

  /// Remove the last route from the history.
  void removeLastRouteHistory() {
    if (_routeHistory.isEmpty) return;
    _routeHistory.removeLast();
  }

  /// Get the route history.
  List<Route<dynamic>> getRouteHistory() {
    return _routeHistory;
  }

  /// Throws for a route name that resolved to nothing.
  /// Make sure to use the correct name while calling navigate.
  void _checkAndThrowRouteNotFound(
    String name,
    NyArgument? args,
    NavigationType navigationType,
  ) {
    if (options.handleNameNotFoundUI) {
      NyLogger.error(
        "Page not found",
        context: {"route_name": name, "args": args.toString()},
      );
      navigatorKey?.currentState?.push(
        MaterialPageRoute(
          builder: (BuildContext context) {
            return const PageNotFound();
          },
        ),
      );
    }
    throw RouteNotFoundError(name: name);
  }

  /// Parses route settings into normalized components.
  /// Returns a record containing the parsed route name, arguments wrapper, and
  /// whether the route is a named argument route.
  ({String routeName, ArgumentsWrapper arguments, bool isNamedArg})
  _parseRouteSettings(RouteSettings settings) {
    final String settingsName = settings.name!;

    ArgumentsWrapper? argumentsWrapper;
    if (settings.arguments is ArgumentsWrapper) {
      argumentsWrapper = settings.arguments as ArgumentsWrapper?;
    } else {
      argumentsWrapper = ArgumentsWrapper();
      argumentsWrapper.baseArguments = NyArgument(settings.arguments);
    }

    // Reuse the resolution navigate() made for this exact name; otherwise
    // resolve it here in a single scan of the route table.
    RouteMatch? match;
    bool routeNamedArg;
    if (argumentsWrapper != null &&
        argumentsWrapper.resolvedForName == settingsName) {
      match = argumentsWrapper.resolvedMatch;
      routeNamedArg = match != null;
    } else if (_routeNameMappings.containsKey(settingsName)) {
      routeNamedArg = false;
    } else {
      match = RouteMatcher(settingsName).findMatch(_routeNameMappings);
      routeNamedArg = match != null;
    }

    Uri? uriSettingName;
    if (!routeNamedArg) {
      try {
        uriSettingName = Uri.parse(settingsName);
      } on FormatException catch (e) {
        NyLogger.error(e.toString());
      }
    }

    String routeName = settingsName;
    if (uriSettingName != null) {
      routeName = uriSettingName.path;
    }

    if (argumentsWrapper?.baseArguments?.data != null &&
        argumentsWrapper?.prefix != null) {
      String prefix = argumentsWrapper!.prefix!;
      routeName = routeName.replaceFirst(prefix, "");
    }

    argumentsWrapper ??= ArgumentsWrapper();

    if (uriSettingName != null && uriSettingName.queryParameters.isNotEmpty) {
      argumentsWrapper.queryParameters = NyQueryParameters(
        uriSettingName.queryParameters,
      );
    }

    if (routeNamedArg) {
      if (argumentsWrapper.queryParameters != null) {
        Map<String, String> mappedData = Map.from(
          argumentsWrapper.queryParameters!.data,
        );
        mappedData.addAll(match?.parameters ?? {});
        argumentsWrapper.queryParameters = NyQueryParameters(mappedData);
      } else {
        argumentsWrapper.queryParameters = NyQueryParameters(
          match?.parameters ?? {},
        );
      }

      routeName = match?.pattern ?? routeName;
    }

    argumentsWrapper.pageTransitionSettings ??= const PageTransitionSettings();

    return (
      routeName: routeName,
      arguments: argumentsWrapper,
      isNamedArg: routeNamedArg,
    );
  }

  /// Generates the [RouteFactory] which builds a [Route] on request.
  ///
  /// These routes are built using the [NyRouterRoute]s [addRoute] method.
  RouteFactory generator({
    Widget Function(BuildContext context, Widget widget)? builder,
  }) {
    return (RouteSettings settings) {
      if (settings.name == null) return null;

      final ({ArgumentsWrapper arguments, bool isNamedArg, String routeName})
      parsed = _parseRouteSettings(settings);
      final String routeName = parsed.routeName;
      final ArgumentsWrapper argumentsWrapper = parsed.arguments;

      final NyArgument? baseArgs = argumentsWrapper.baseArguments;
      final NyQueryParameters? queryParameters =
          argumentsWrapper.queryParameters;

      late final NyRouterRoute? route;

      if (routeName == "/") {
        route = _routeNameMappings[routeName];
      } else {
        if (_routeNameMappings.containsKey(routeName)) {
          route = _routeNameMappings[routeName];
        } else {
          if (_routeUnknownMappings.isNotEmpty) {
            route = _routeUnknownMappings.entries.first.value;
          }
        }
      }

      if (route == null) return null;

      route.pageTransitionSettings ??= const PageTransitionSettings();

      if (Nylo.instance.onDeepLinkAction != null) {
        Nylo.instance.onDeepLinkAction!(route.name, queryParameters?.data);
      }

      PageTransitionType? pageTransitionType;
      if (route.pageTransitionType != null) {
        pageTransitionType = route.pageTransitionType;
      }
      if (route.getTransitionType != null) {
        pageTransitionType = route.getTransitionType?.pageTransitionType;
      }
      if (argumentsWrapper.pageTransitionType != null) {
        pageTransitionType = argumentsWrapper.pageTransitionType;
      }

      return PageTransition(
        child: StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            final Widget widget = _buildRouteWidget(
              context,
              route!,
              baseArgs,
              queryParameters,
              argumentsWrapper,
            );
            final Widget page = builder?.call(context, widget) ?? widget;
            return route.wrapScreenPolicy(page);
          },
        ),
        type: pageTransitionType ?? PageTransitionType.rightToLeft,
        settings: settings,
        duration: _getPageTransitionDuration(route, argumentsWrapper),
        alignment: _getPageTransitionAlignment(route, argumentsWrapper),
        reverseDuration: _getPageTransitionReversedDuration(
          route,
          argumentsWrapper,
        ),
        childCurrent: _getPageTransitionChildCurrent(route, argumentsWrapper),
        curve: _getPageTransitionCurve(route, argumentsWrapper),
        ctx: _getPageTransitionContext(route, argumentsWrapper),
        inheritTheme: _getPageTransitionInheritTheme(route, argumentsWrapper),
        fullscreenDialog: _getPageTransitionFullscreenDialog(
          route,
          argumentsWrapper,
        ),
        opaque: _getPageTransitionOpaque(route, argumentsWrapper),
      );
    };
  }

  /// Builds the page for [route] and, when [NyRouter.navigate] already ran
  /// this route's guards, records them on the page's request so the page
  /// skips only those.
  Widget _buildRouteWidget(
    BuildContext context,
    NyRouterRoute route,
    NyArgument? baseArgs,
    NyQueryParameters? queryParameters,
    ArgumentsWrapper argumentsWrapper,
  ) {
    final Widget widget = route.builder(
      context,
      _routeArgs(route, baseArgs),
      _routeQueryParameters(route, queryParameters),
    );
    if (widget is NyStatefulWidget &&
        identical(route, argumentsWrapper.guardsEvaluatedFor)) {
      widget.controller.request?.routerEvaluatedGuards =
          List<RouteGuard>.unmodifiable(route.getRouteGuards());
    }
    return widget;
  }

  /// The arguments [route] is built with. A page opened without data gets
  /// the route's preview data, when it has some.
  static NyArgument? _routeArgs(NyRouterRoute route, NyArgument? baseArgs) {
    if (baseArgs?.data == null && route.previewArgs != null) {
      return route.previewArgs;
    }
    return baseArgs ?? route.defaultArgs;
  }

  /// The query parameters [route] is built with. A page opened without
  /// query parameters gets the route's preview query parameters, when it has
  /// some.
  static NyQueryParameters? _routeQueryParameters(
    NyRouterRoute route,
    NyQueryParameters? queryParameters,
  ) {
    return queryParameters ??
        route.previewQueryParameters ??
        route.queryParameters;
  }

  /// Builds the first routes when the preview route has a
  /// [NyRouterRoute.previewStack]: the stack routes, then the preview route
  /// on top, so the back button works.
  ///
  /// Returns null when there is nothing to stack, so the app keeps Flutter's
  /// default behaviour. `NyApp.materialApp` passes this to
  /// `onGenerateInitialRoutes` for you. In your own `MaterialApp`:
  /// ```dart
  /// onGenerateInitialRoutes: NyRouter.previewInitialRoutes(onGenerateRoute),
  /// ```
  static InitialRouteListFactory? previewInitialRoutes(
    RouteFactory? onGenerateRoute,
  ) {
    if (onGenerateRoute == null) return null;
    NyRouterRoute? preview = NyNavigator
        .instance
        .router
        ._routeNameMappings
        .values
        .where((route) => route.getPreviewRoute())
        .firstOrNull;
    if (preview == null || preview.previewStack.isEmpty) return null;

    return (String initialRoute) {
      List<String> names = initialRoute == preview.name
          ? [...preview.previewStack, preview.name]
          : [initialRoute];
      return names
          .map((name) => onGenerateRoute(RouteSettings(name: name)))
          .whereType<Route<dynamic>>()
          .toList();
    };
  }

  /// Whether the `PREVIEW_ROUTE` dart-define has been read.
  bool _previewDefinesApplied = false;

  /// Applies the preview chosen with dart-defines, so a page can be
  /// previewed without editing the router:
  /// ```
  /// flutter run --dart-define=PREVIEW_ROUTE=/product?tab=reviews \
  ///   --dart-define=PREVIEW_DATA='{"id":1}' \
  ///   --dart-define=PREVIEW_STACK=/home
  /// ```
  /// Runs once, before the initial route is chosen. Release builds ignore it.
  void _applyPreviewDefines() {
    if (_previewDefinesApplied) return;
    _previewDefinesApplied = true;
    const String route = String.fromEnvironment('PREVIEW_ROUTE');
    if (route.isEmpty) return;
    applyPreview(
      route,
      data: const String.fromEnvironment('PREVIEW_DATA'),
      stack: const String.fromEnvironment('PREVIEW_STACK'),
    );
  }

  /// Makes [route] the preview route, as `PREVIEW_ROUTE` does.
  ///
  /// [route] may include a query string. [data] is decoded as JSON when it
  /// can be, and passed as a string otherwise. [stack] is a comma-separated
  /// list of routes to open underneath.
  @visibleForTesting
  void applyPreview(String route, {String data = '', String stack = ''}) {
    Uri uri = Uri.parse(route);
    NyRouterRoute? nyRoute = _routeNameMappings[uri.path];
    if (nyRoute == null) {
      NyLogger.warning(
        'PREVIEW_ROUTE is not a registered route.',
        context: {'route': uri.path},
      );
      return;
    }

    dynamic previewData;
    if (data.isNotEmpty) {
      try {
        previewData = jsonDecode(data);
      } on FormatException {
        previewData = data;
      }
    }

    nyRoute.previewRoute(
      data: previewData,
      queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
      stack: stack
          .split(',')
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList(),
    );
  }

  /// Generates the [RouteFactory] for unknown routes.
  RouteFactory unknownRoute({
    Widget Function(BuildContext context, Widget widget)? builder,
  }) {
    return (RouteSettings settings) {
      if (settings.name == null) return null;

      final ({ArgumentsWrapper arguments, bool isNamedArg, String routeName})
      parsed = _parseRouteSettings(settings);
      String routeName = parsed.routeName;
      final ArgumentsWrapper argumentsWrapper = parsed.arguments;

      final NyArgument? baseArgs = argumentsWrapper.baseArguments;
      final NyQueryParameters? queryParameters =
          argumentsWrapper.queryParameters;

      if (_routeUnknownMappings.isEmpty) {
        return null;
      }

      final NyRouterRoute originalRoute =
          _routeUnknownMappings.entries.first.value;

      originalRoute.pageTransitionSettings ??= const PageTransitionSettings();

      if (Nylo.instance.onDeepLinkAction != null) {
        Nylo.instance.onDeepLinkAction!(routeName, queryParameters?.data);
      }

      PageTransitionType? pageTransitionType;
      if (originalRoute.pageTransitionType != null) {
        pageTransitionType = originalRoute.pageTransitionType;
      }
      if (originalRoute.getTransitionType != null) {
        pageTransitionType =
            originalRoute.getTransitionType?.pageTransitionType;
      }
      if (argumentsWrapper.pageTransitionType != null) {
        pageTransitionType = argumentsWrapper.pageTransitionType;
      }

      return PageTransition(
        child: StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            final Widget widget = originalRoute.builder(
              context,
              _routeArgs(originalRoute, baseArgs),
              _routeQueryParameters(originalRoute, queryParameters),
            );
            final Widget page = builder?.call(context, widget) ?? widget;
            return originalRoute.wrapScreenPolicy(page);
          },
        ),
        type: pageTransitionType ?? PageTransitionType.rightToLeft,
        settings: settings,
        duration: _getPageTransitionDuration(originalRoute, argumentsWrapper),
        alignment: _getPageTransitionAlignment(originalRoute, argumentsWrapper),
        reverseDuration: _getPageTransitionReversedDuration(
          originalRoute,
          argumentsWrapper,
        ),
        childCurrent: _getPageTransitionChildCurrent(
          originalRoute,
          argumentsWrapper,
        ),
        curve: _getPageTransitionCurve(originalRoute, argumentsWrapper),
        ctx: _getPageTransitionContext(originalRoute, argumentsWrapper),
        inheritTheme: _getPageTransitionInheritTheme(
          originalRoute,
          argumentsWrapper,
        ),
        fullscreenDialog: _getPageTransitionFullscreenDialog(
          originalRoute,
          argumentsWrapper,
        ),
        opaque: _getPageTransitionOpaque(originalRoute, argumentsWrapper),
      );
    };
  }

  /// Used to retrieve the correct Duration value for the [PageTransition] constructor.
  Duration _getPageTransitionDuration(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    Duration? duration = options.pageTransitionSettings.duration;

    if (route.pageTransitionSettings?.duration != null) {
      duration = route.pageTransitionSettings?.duration;
    }
    if (route.getTransitionType?.pageTransitionSettings?.duration != null) {
      duration = route.getTransitionType!.pageTransitionSettings!.duration!;
    }
    if (argumentsWrapper.pageTransitionSettings?.duration != null) {
      duration = argumentsWrapper.pageTransitionSettings?.duration;
    }

    if (kIsWeb) {
      return const Duration(milliseconds: 200);
    }

    if (Platform.isIOS && duration == null) {
      return const Duration(milliseconds: 330);
    }

    return duration ?? Duration(milliseconds: 270);
  }

  /// Used to retrieve the correct ReversedDuration value for the [PageTransition] constructor.
  Duration _getPageTransitionReversedDuration(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    Duration? duration = options.pageTransitionSettings.reverseDuration;

    if (route.pageTransitionSettings?.reverseDuration != null) {
      duration = route.pageTransitionSettings?.reverseDuration;
    }
    if (route.getTransitionType?.pageTransitionSettings?.reverseDuration !=
        null) {
      duration =
          route.getTransitionType!.pageTransitionSettings!.reverseDuration!;
    }
    if (argumentsWrapper.pageTransitionSettings?.reverseDuration != null) {
      duration = argumentsWrapper.pageTransitionSettings?.reverseDuration;
    }

    if (kIsWeb) {
      return const Duration(milliseconds: 200);
    }

    if (Platform.isIOS && duration == null) {
      return const Duration(milliseconds: 330);
    }

    return duration ?? Duration(milliseconds: 270);
  }

  /// Used to retrieve the correct ChildCurrent value for the [PageTransition] constructor.
  Widget? _getPageTransitionChildCurrent(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    Widget? widget = options.pageTransitionSettings.childCurrent;

    if (route.pageTransitionSettings?.childCurrent != null) {
      widget = route.pageTransitionSettings!.childCurrent;
    }
    if (route.getTransitionType?.pageTransitionSettings?.childCurrent != null) {
      widget = route.getTransitionType!.pageTransitionSettings!.childCurrent!;
    }
    if (argumentsWrapper.pageTransitionSettings?.childCurrent != null) {
      widget = argumentsWrapper.pageTransitionSettings!.childCurrent;
    }
    return widget;
  }

  /// Used to retrieve the correct Context value for the [PageTransition] constructor.
  BuildContext? _getPageTransitionContext(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    BuildContext? buildContext = options.pageTransitionSettings.context;

    if (route.pageTransitionSettings?.context != null) {
      buildContext = route.pageTransitionSettings!.context;
    }
    if (route.getTransitionType?.pageTransitionSettings?.context != null) {
      buildContext = route.getTransitionType!.pageTransitionSettings!.context!;
    }
    if (argumentsWrapper.pageTransitionSettings?.context != null) {
      buildContext = argumentsWrapper.pageTransitionSettings!.context;
    }
    return buildContext;
  }

  /// Used to retrieve the correct InheritTheme value for the [PageTransition] constructor.
  bool _getPageTransitionInheritTheme(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    bool boolVal = options.pageTransitionSettings.inheritTheme!;

    if (route.pageTransitionSettings?.inheritTheme != null) {
      boolVal = route.pageTransitionSettings!.inheritTheme!;
    }
    if (route.getTransitionType?.pageTransitionSettings?.inheritTheme != null) {
      boolVal = route.getTransitionType!.pageTransitionSettings!.inheritTheme!;
    }
    if (argumentsWrapper.pageTransitionSettings?.inheritTheme != null) {
      boolVal = argumentsWrapper.pageTransitionSettings!.inheritTheme!;
    }
    return boolVal;
  }

  /// Used to retrieve the correct Curve value for the [PageTransition] constructor.
  Curve _getPageTransitionCurve(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    Curve? curve = options.pageTransitionSettings.curve;

    if (route.pageTransitionSettings?.curve != null) {
      curve = route.pageTransitionSettings?.curve;
    }
    if (route.getTransitionType?.pageTransitionSettings?.curve != null) {
      curve = route.getTransitionType?.pageTransitionSettings?.curve;
    }
    if (argumentsWrapper.pageTransitionSettings?.curve != null) {
      curve = argumentsWrapper.pageTransitionSettings?.curve;
    }

    if (kIsWeb) {
      return Curves.easeInOut;
    }

    if (Platform.isIOS) {
      return Curves.easeInOut;
    }

    return curve ?? Curves.fastOutSlowIn;
  }

  /// Used to retrieve the correct Alignment value for the [PageTransition] constructor.
  Alignment? _getPageTransitionAlignment(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    Alignment? alignment = options.pageTransitionSettings.alignment;

    if (route.pageTransitionSettings?.alignment != null) {
      alignment = route.pageTransitionSettings!.alignment;
    }
    if (route.getTransitionType?.pageTransitionSettings?.alignment != null) {
      alignment = route.getTransitionType!.pageTransitionSettings!.alignment!;
    }
    if (argumentsWrapper.pageTransitionSettings?.alignment != null) {
      alignment = argumentsWrapper.pageTransitionSettings!.alignment;
    }
    return alignment;
  }

  /// Used to retrieve the correct FullscreenDialog value for the [PageTransition] constructor.
  bool _getPageTransitionFullscreenDialog(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    bool fullscreenDialog = options.pageTransitionSettings.fullscreenDialog!;

    if (route.pageTransitionSettings?.fullscreenDialog != null) {
      fullscreenDialog = route.pageTransitionSettings!.fullscreenDialog!;
    }
    if (route.getTransitionType?.pageTransitionSettings?.fullscreenDialog !=
        null) {
      fullscreenDialog =
          route.getTransitionType!.pageTransitionSettings!.fullscreenDialog!;
    }
    if (argumentsWrapper.pageTransitionSettings?.fullscreenDialog != null) {
      fullscreenDialog =
          argumentsWrapper.pageTransitionSettings!.fullscreenDialog!;
    }
    return fullscreenDialog;
  }

  /// Used to retrieve the correct Opaque value for the [PageTransition] constructor.
  bool _getPageTransitionOpaque(
    NyRouterRoute route,
    ArgumentsWrapper argumentsWrapper,
  ) {
    bool opaque = options.pageTransitionSettings.opaque!;

    if (route.pageTransitionSettings?.opaque != null) {
      opaque = route.pageTransitionSettings!.opaque!;
    }
    if (route.getTransitionType?.pageTransitionSettings?.opaque != null) {
      opaque = route.getTransitionType!.pageTransitionSettings!.opaque!;
    }
    if (argumentsWrapper.pageTransitionSettings?.opaque != null) {
      opaque = argumentsWrapper.pageTransitionSettings!.opaque!;
    }
    return opaque;
  }

  /// Unknown route generator.
  static RouteFactory unknownRouteGenerator() {
    return (settings) {
      return MaterialPageRoute(
        settings: settings,
        builder: (BuildContext context) {
          return const PageNotFound();
        },
      );
    };
  }

  /// Check if the router contains the [routes].
  bool containsRoutes(List<String> routes) {
    List<String> allRouteNames = getRegisteredRouteNames();
    for (var route in routes) {
      if (!allRouteNames.contains(route)) {
        return false;
      }
    }
    return true;
  }
}

/// The outcome of resolving a route name against the route table.
class _RouteResolution {
  /// The route the name resolved to, or `null` when nothing matched.
  final NyRouterRoute? route;

  /// The parameterised match, or `null` when the name is a registered key.
  final RouteMatch? match;

  const _RouteResolution({this.route, this.match});
}

/// Builds the routes in the router.dart file
///
/// [transitionType] sets the page transition for every route that doesn't
/// set its own, so it replaces passing the same `transitionType:` to each
/// route.
///
/// Usage:
/// ```dart
/// NyRouter appRouter() => nyRoutes((router) {
///   router.add(HomePage.path).initialRoute();
///   router.add(SettingsPage.path, transitionType: TransitionType.fade());
/// }, transitionType: TransitionType.bottomToTop());
/// ```
NyRouter nyRoutes(
  Function(NyRouter router) build, {
  TransitionType? transitionType,
}) {
  NyRouter nyRouter = NyRouter();
  build(nyRouter);

  if (transitionType != null) {
    nyRouter.applyDefaultTransition(transitionType);
  }

  return nyRouter;
}
