import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'screen_policy_driver.dart';

/// Talks to the native screen policy code in `nylo_support` over a method
/// channel. On web and desktop every call does nothing.
class NativeScreenPolicyDriver implements ScreenPolicyDriver {
  /// Creates the driver.
  NativeScreenPolicyDriver();

  /// The method channel's name.
  static const String channelName = 'nylo_support/screen_policy';

  /// The event channel's name.
  static const String eventChannelName = 'nylo_support/screen_policy/events';

  static const MethodChannel _channel = MethodChannel(channelName);
  static const EventChannel _events = EventChannel(eventChannelName);

  Stream<NativeScreenCapture>? _captures;

  /// Whether this platform has native screen policy code.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<ScreenPolicyCapabilities> capabilities() async {
    if (!isSupported) return ScreenPolicyCapabilities.none;
    final Map<dynamic, dynamic>? map = await _channel
        .invokeMapMethod<dynamic, dynamic>('capabilities');
    return ScreenPolicyCapabilities.fromMap(map);
  }

  @override
  Future<bool> apply(ScreenPolicyRequest request) async {
    if (!isSupported) return false;
    final bool? blocking = await _channel.invokeMethod<bool>(
      'apply',
      request.toMap(),
    );
    return blocking == true;
  }

  @override
  Future<void> setPrivacyView(
    Uint8List? png, {
    required int backgroundColor,
  }) async {
    if (!isSupported || defaultTargetPlatform != TargetPlatform.iOS) return;
    await _channel.invokeMethod<void>('setPrivacyView', {
      'png': png,
      'backgroundColor': backgroundColor,
    });
  }

  @override
  Future<void> setDetecting(bool on) async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('setDetecting', {'on': on});
  }

  @override
  Stream<NativeScreenCapture> get captures {
    if (!isSupported) return const Stream<NativeScreenCapture>.empty();
    return _captures ??= _events
        .receiveBroadcastStream()
        .map(
          (dynamic event) =>
              NativeScreenCapture.fromMap(event is Map ? event : null),
        )
        .where((NativeScreenCapture? capture) => capture != null)
        .cast<NativeScreenCapture>()
        .asBroadcastStream();
  }
}
