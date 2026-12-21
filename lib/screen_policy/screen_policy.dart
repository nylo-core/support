/// Screen policies: block screenshots and recordings on chosen routes and
/// pages, show a privacy view in their place, and report captures.
library;

export 'src/privacy_view_reason.dart';
export 'src/screen_capture.dart';
export 'src/screen_policy.dart';
export 'src/screen_policy_scope.dart';
export 'src/privacy_view_host.dart' show PrivacyViewHost;
export 'src/driver/screen_policy_driver.dart';
export 'src/driver/native_screen_policy_driver.dart';
