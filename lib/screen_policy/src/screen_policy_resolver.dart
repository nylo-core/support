import 'package:flutter/foundation.dart';

import '/helpers/ny_helpers.dart';
import 'screen_policy.dart';
import 'screen_policy_controller.dart';

/// Turns route and group settings into one policy.
class ScreenPolicyResolver {
  ScreenPolicyResolver._();

  static bool _warnedNoAppPolicy = false;

  /// The policy for [setting]: `true` means the app's policy, a
  /// [ScreenPolicy] means itself, and `false` means none. Anything else,
  /// including null, means no setting.
  static ScreenPolicy? resolve(Object? setting) {
    if (setting == null) return null;
    if (setting == false) return ScreenPolicy.none;
    if (setting is ScreenPolicy) return setting;
    if (setting == true) return app;
    return null;
  }

  /// The app's policy, or `ScreenPolicy()` if the app has none.
  static ScreenPolicy get app {
    final ScreenPolicy? policy = ScreenPolicyController.instance.appPolicy;
    if (policy != null) return policy;
    if (kDebugMode && !_warnedNoAppPolicy) {
      _warnedNoAppPolicy = true;
      NyLogger.info(
        'Using ScreenPolicy() because the app set no policy. '
        'configure(screenPolicy: ...) in app_provider.dart sets the app\'s own.',
      );
    }
    return const ScreenPolicy();
  }
}
