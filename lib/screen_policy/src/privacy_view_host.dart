import 'package:material_ui/material_ui.dart';

import 'privacy_view_reason.dart';
import 'screen_policy_controller.dart';

/// Draws the privacy view above every page when a screen policy needs it:
/// while recording, and on iOS while the app is inactive.
///
/// `ScreenshotRoot` adds it above the pages, outside what
/// `Screenshot.capture()` records. Apps don't add it themselves.
class PrivacyViewHost extends StatefulWidget {
  /// Creates the host.
  const PrivacyViewHost({super.key});

  @override
  State<PrivacyViewHost> createState() => _PrivacyViewHostState();
}

class _PrivacyViewHostState extends State<PrivacyViewHost> {
  final ScreenPolicyController _controller = ScreenPolicyController.instance;

  @override
  void initState() {
    super.initState();
    _controller.changes.addListener(_onPolicyChanged);
  }

  @override
  void dispose() {
    _controller.changes.removeListener(_onPolicyChanged);
    super.dispose();
  }

  void _onPolicyChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final Color background = Theme.of(context).scaffoldBackgroundColor;
    if (_controller.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.updatePicture(context, background);
      });
    }
    final PrivacyViewReason? reason = _controller.privacyViewReason;
    if (reason == null) return const SizedBox.shrink();
    return Positioned.fill(
      child: ExcludeSemantics(
        excluding: reason == PrivacyViewReason.appSwitcher,
        child: ColoredBox(
          color: background,
          child:
              _controller.buildPrivacyView(context, reason) ??
              const SizedBox.expand(),
        ),
      ),
    );
  }
}
