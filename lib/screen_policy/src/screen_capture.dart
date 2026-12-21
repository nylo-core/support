import 'dart:async';

import '/events/ny_events.dart';

/// What kind of capture the phone reported.
///
/// More kinds may be added in later releases, so a `switch` on this enum
/// should include a `default:` case.
enum ScreenCaptureKind {
  /// A screenshot was taken. Android reports these from Android 14, and only
  /// for screenshots taken with the buttons.
  screenshot,

  /// A recording, AirPlay or mirroring started. Android reports these from
  /// Android 15.
  recordingStarted,

  /// The recording, AirPlay or mirroring stopped.
  recordingStopped,
}

/// A screenshot or recording the phone reported.
///
/// Captures are only reported after `nylo.useScreenPolicy(detectCaptures: true)`.
class ScreenCapture {
  /// Creates a capture. Nylo makes these; tests can use
  /// `ScreenPolicy.simulateCapture` instead.
  ScreenCapture({
    required this.kind,
    required this.at,
    this.route,
    this.policyActive = false,
    this.blocked = false,
    Future<void>? appActive,
  }) : _appActive = appActive ?? Future<void>.value();

  /// What happened.
  final ScreenCaptureKind kind;

  /// When the phone reported it.
  final DateTime at;

  /// The route of the top visible page, when Nylo knows it.
  final String? route;

  /// Whether a page with a screen policy was showing.
  final bool policyActive;

  /// Whether the platform reported blocking while a policy was active.
  ///
  /// Nylo infers this from the driver state without inspecting the capture.
  final bool blocked;

  final Future<void> _appActive;

  /// Completes once the app is active again, or straight away if it is.
  ///
  /// iOS covers the app with its screenshot editor first, so wait for this
  /// before showing a toast the user should see.
  Future<void> get appActive => _appActive;

  /// The capture as a map, for logs or an API call.
  Map<String, dynamic> toMap() => {
    'kind': kind.name,
    'at': at.toIso8601String(),
    'route': route,
    'policy_active': policyActive,
    'blocked': blocked,
  };

  @override
  String toString() => 'ScreenCapture(${toMap()})';
}

/// Broadcast on Nylo's event bus for every reported capture.
///
/// ```dart
/// listenOn<ScreenCaptureEvent>((data) {
///   final capture = data?['capture'] as ScreenCapture;
/// });
/// ```
class ScreenCaptureEvent extends NyEvent {}
