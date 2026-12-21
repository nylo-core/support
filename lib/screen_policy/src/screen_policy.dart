import 'package:flutter/widgets.dart';

import 'privacy_view_reason.dart';
import 'screen_capture.dart';
import 'screen_policy_controller.dart';

/// Builds a privacy view or returns null to use the next fallback.
typedef PrivacyViewBuilder = Widget? Function(
  BuildContext context,
  PrivacyViewReason reason,
);

/// Configures capture prevention, privacy views and capture callbacks.
///
/// Extend this class to customize the defaults for a route, group, page
/// or `ScreenPolicyScope`.
///
/// ```dart
/// class BankingScreenPolicy extends ScreenPolicy {
///   const BankingScreenPolicy();
///
///   @override
///   Widget? privacyView(BuildContext context, PrivacyViewReason reason) =>
///       const DetailsHidden();
/// }
///
/// router.add(TransferPage.path).screenPolicy(const BankingScreenPolicy());
/// ```
///
/// Check [canBlockScreenshots] to see whether blocking is in effect.
class ScreenPolicy {
  /// Requests screenshot and recording protection on supported platforms.
  const ScreenPolicy();

  /// No policy. Use it to opt one route or page out of a group's policy.
  static const ScreenPolicy none = _NoScreenPolicy();

  /// Whether screenshots should hide the page.
  ///
  /// Nylo attempts screenshot blocking on iOS 27 and later using an
  /// unofficial mechanism. If unavailable, the privacy view still covers
  /// recordings. Screenshot notifications require capture detection.
  bool get preventScreenshots => true;

  /// Whether recordings, AirPlay and mirroring should hide the page.
  ///
  /// On Android this also blocks screenshots, because Android blocks both
  /// together.
  bool get preventScreenRecording => true;

  /// Whether to show the privacy view on the device while native blocking
  /// protects the recording.
  ///
  /// Set this to false to keep the page usable while sharing the screen.
  /// If native blocking is unavailable, the privacy view still covers the
  /// page when the policy requests capture protection.
  bool get showPrivacyViewWhileRecording => true;

  /// Builds the privacy view when the page does not supply one.
  ///
  /// Return null to fall back to the app policy's view, then the theme's
  /// scaffold background colour.
  Widget? privacyView(BuildContext context, PrivacyViewReason reason) => null;

  /// Runs for each capture while a page using this policy is visible, after
  /// the page's own `onScreenCapture`.
  ///
  /// Captures are only reported after `nylo.useScreenPolicy(detectCaptures: true)`.
  void onCapture(ScreenCapture capture) {}

  /// Whether a screen policy applies right now.
  static bool get isActive => ScreenPolicyController.instance.isActive;

  /// Whether a screenshot taken now would hide the page.
  ///
  /// True on Android once the block is confirmed. On iOS it also needs a
  /// policy that prevents screenshots, iOS 27 or later,
  /// [allowIosScreenshotBlocking], and a passing self-check.
  static bool get canBlockScreenshots =>
      ScreenPolicyController.instance.canBlockScreenshots;

  /// Whether iOS may use its unofficial method to block screenshots.
  ///
  /// Set this to false to disable blocking. Recording protection and
  /// capture detection remain separately configurable.
  static bool get allowIosScreenshotBlocking =>
      ScreenPolicyController.instance.allowIosScreenshotBlocking;

  static set allowIosScreenshotBlocking(bool value) =>
      ScreenPolicyController.instance.allowIosScreenshotBlocking = value;

  /// Reports a capture as if the phone sent it. Ignored in release builds.
  static void simulateCapture(ScreenCaptureKind kind, {bool? blocked}) =>
      ScreenPolicyController.instance.simulateCapture(kind, blocked: blocked);
}

class _NoScreenPolicy extends ScreenPolicy {
  const _NoScreenPolicy();

  @override
  bool get preventScreenshots => false;

  @override
  bool get preventScreenRecording => false;

  @override
  bool get showPrivacyViewWhileRecording => false;
}

/// Whether [policy] is a real policy rather than none.
bool screenPolicyApplies(ScreenPolicy? policy) =>
    policy != null && policy is! _NoScreenPolicy;
