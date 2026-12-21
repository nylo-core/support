import 'package:flutter/widgets.dart';

import 'screen_policy.dart';
import 'screen_policy_controller.dart';
import 'screen_policy_hold.dart';

/// Applies a screen policy while [child] is visible, for a sheet or dialog
/// on a page without one.
///
/// ```dart
/// showModalBottomSheet(
///   context: context,
///   builder: (_) => ScreenPolicyScope(child: RecoveryCodes(codes)),
/// );
/// ```
class ScreenPolicyScope extends StatelessWidget {
  /// Applies [policy], or the app's policy when null, while [child] shows.
  const ScreenPolicyScope({
    super.key,
    required this.child,
    this.policy,
    this.enabled = true,
  });

  /// What the policy protects.
  final Widget child;

  /// The policy to apply. Null means the app's policy, from
  /// `configure(screenPolicy:)`, or `ScreenPolicy()` if it has none.
  final ScreenPolicy? policy;

  /// Whether to apply it.
  final bool enabled;

  @override
  Widget build(BuildContext context) => ScreenPolicyHold(
    policy: enabled
        ? (policy ??
              ScreenPolicyController.instance.appPolicy ??
              const ScreenPolicy())
        : null,
    child: child,
  );
}
