import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screen_policy.dart';
import 'screen_policy_controller.dart';
import 'screen_policy_visibility.dart';

/// Holds [policy] while [child] is visible.
///
/// Visible means both `TickerMode` and `Visibility` say it's showing. So a
/// dialog or sheet on top keeps the hold, and a full page on top, or a tab
/// change, releases it once the animation ends.
///
/// Internal to Nylo: pages, routes and `ScreenPolicyScope` use it.
class ScreenPolicyHold extends StatefulWidget {
  /// Holds [policy] while [child] is visible. A null or `none` policy holds
  /// nothing.
  const ScreenPolicyHold({
    super.key,
    required this.policy,
    required this.child,
    this.pageView,
  });

  /// The policy to hold.
  final ScreenPolicy? policy;

  /// The page's own privacy view, tried before the policy's.
  final PrivacyViewBuilder? pageView;

  /// What the policy protects.
  final Widget child;

  @override
  State<ScreenPolicyHold> createState() => ScreenPolicyHoldState();
}

/// State for [ScreenPolicyHold].
class ScreenPolicyHoldState extends State<ScreenPolicyHold> {
  ScreenPolicyHoldHandle? _handle;
  late final ScreenPolicyVisibility _visibility = ScreenPolicyVisibility((
    bool showing,
  ) {
    _handle?.visible = showing;
  });

  bool get _visible => _visibility.value;

  /// The policy held now, after any page override.
  ScreenPolicy? get policy => _override ?? widget.policy;

  ScreenPolicy? _override;
  PrivacyViewBuilder? _overrideView;
  bool _overridden = false;

  /// Lets the route's own page replace the route's policy and view.
  void overrideWith(ScreenPolicy? policy, PrivacyViewBuilder? view) {
    _overridden = true;
    _override = policy;
    _overrideView = view;
    _syncHold();
  }

  PrivacyViewBuilder? get _effectiveView =>
      _overridden ? _overrideView : widget.pageView;

  void _syncHold() {
    final ScreenPolicy? currentPolicy = policy;
    if (!screenPolicyApplies(currentPolicy)) {
      _handle?.release();
      _handle = null;
      return;
    }
    if (_handle == null) {
      _handle = ScreenPolicyController.instance.hold(
        currentPolicy!,
        pageView: _effectiveView,
        visible: _visible,
      );
    } else {
      _handle!.update(currentPolicy!, pageView: _effectiveView);
    }
  }

  @override
  void initState() {
    super.initState();
    ScreenPolicyController.instance.confirmed.addListener(_onConfirmed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visibility.update(context);
    _syncHold();
  }

  @override
  void didUpdateWidget(covariant ScreenPolicyHold oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncHold();
  }

  void _onConfirmed() {
    if (!mounted || _handle == null) return;
    // Another hold can change this while Flutter builds or disposes widgets,
    // when setState isn't allowed. A microtask runs once that finishes.
    scheduleMicrotask(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    ScreenPolicyController.instance.confirmed.removeListener(_onConfirmed);
    _visibility.dispose();
    _handle?.release();
    _handle = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool waiting =
        _handle != null &&
        _visible &&
        !ScreenPolicyController.instance.confirmed.value;
    // Until the phone confirms the block, keep the page under a plain
    // screen. The Stack stays when there's no cover, because moving the child
    // in or out of it would recreate the page and lose its state.
    return Stack(
      alignment: Alignment.topLeft,
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (waiting)
          Positioned.fill(
            child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
          ),
      ],
    );
  }
}

/// Marks the subtree of a route, so the route's own page can find the
/// route's hold and replace its policy. Each `NyPage` resets it for its
/// children, so pages inside a page, such as `NavigationHub` tabs, don't.
class ScreenPolicyRouteScope extends InheritedWidget {
  /// Marks [child] as the page of the route whose hold is [hold].
  const ScreenPolicyRouteScope({
    super.key,
    required this.hold,
    required super.child,
  });

  /// The route's hold, or null below a page.
  final GlobalKey<ScreenPolicyHoldState>? hold;

  /// The route hold a page directly under a route can override.
  static GlobalKey<ScreenPolicyHoldState>? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ScreenPolicyRouteScope>()
      ?.hold;

  @override
  bool updateShouldNotify(ScreenPolicyRouteScope oldWidget) =>
      oldWidget.hold != hold;
}

/// Wraps a route's page: holds the route's policy, and lets the page
/// replace it.
class ScreenPolicyRoute extends StatefulWidget {
  /// Wraps [child], the page a route built, with the route's [policy].
  const ScreenPolicyRoute({
    super.key,
    required this.policy,
    required this.child,
  });

  /// The route's policy from `.screenPolicy()` or its groups.
  final ScreenPolicy? policy;

  /// The route's page.
  final Widget child;

  @override
  State<ScreenPolicyRoute> createState() => _ScreenPolicyRouteState();
}

class _ScreenPolicyRouteState extends State<ScreenPolicyRoute> {
  final GlobalKey<ScreenPolicyHoldState> _hold =
      GlobalKey<ScreenPolicyHoldState>();

  @override
  Widget build(BuildContext context) => ScreenPolicyHold(
    key: _hold,
    policy: widget.policy,
    child: ScreenPolicyRouteScope(hold: _hold, child: widget.child),
  );
}
