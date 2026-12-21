import 'dart:typed_data';

/// What the phone can do, as reported by the native code.
class ScreenPolicyCapabilities {
  /// Creates a report.
  const ScreenPolicyCapabilities({
    this.osVersion = '',
    this.canBlockScreenshots = false,
    this.canDetectScreenshots = false,
    this.canDetectRecording = false,
    this.isRecording = false,
  });

  /// Nothing is supported, e.g. on web and desktop.
  static const ScreenPolicyCapabilities none = ScreenPolicyCapabilities();

  /// Reads the map the native code sends.
  factory ScreenPolicyCapabilities.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return none;
    return ScreenPolicyCapabilities(
      osVersion: map['osVersion']?.toString() ?? '',
      canBlockScreenshots: map['canBlockScreenshots'] == true,
      canDetectScreenshots: map['canDetectScreenshots'] == true,
      canDetectRecording: map['canDetectRecording'] == true,
      isRecording: map['isRecording'] == true,
    );
  }

  /// The OS version, e.g. "27.2.1" or "35".
  final String osVersion;

  /// Whether captures can hide the page: always on Android, and on iOS 27
  /// and later when the method's self-check passes.
  final bool canBlockScreenshots;

  /// Whether screenshot events can arrive.
  final bool canDetectScreenshots;

  /// Whether recording events can arrive.
  final bool canDetectRecording;

  /// Whether a recording or mirroring is already running.
  final bool isRecording;
}

/// What Nylo asks the native code to do.
class ScreenPolicyRequest {
  /// Creates a request.
  const ScreenPolicyRequest({
    this.active = false,
    this.secure = false,
    this.blockIos = false,
    this.coverRecording = false,
  });

  /// No policy applies.
  static const ScreenPolicyRequest off = ScreenPolicyRequest();

  /// A screen policy applies. iOS covers the app switcher with the privacy
  /// view picture.
  final bool active;

  /// Android: set `FLAG_SECURE`, so screenshots are black and recordings
  /// blank.
  final bool secure;

  /// iOS 27 and later: leave the page out of captures, so they show the
  /// privacy view picture instead.
  final bool blockIos;

  /// iOS: put the privacy view picture on top as soon as a recording or
  /// mirroring starts.
  final bool coverRecording;

  /// The arguments sent over the channel.
  Map<String, dynamic> toMap() => {
    'active': active,
    'secure': secure,
    'blockIos': blockIos,
    'coverRecording': coverRecording,
  };

  @override
  bool operator ==(Object other) =>
      other is ScreenPolicyRequest &&
      other.active == active &&
      other.secure == secure &&
      other.blockIos == blockIos &&
      other.coverRecording == coverRecording;

  @override
  int get hashCode => Object.hash(active, secure, blockIos, coverRecording);

  @override
  String toString() => 'ScreenPolicyRequest(${toMap()})';
}

/// A capture as the native code reports it, duplicates included.
class NativeScreenCapture {
  /// Creates a report.
  const NativeScreenCapture({required this.type, required this.at});

  /// Reads the map the native code sends. Returns null if the type is missing.
  static NativeScreenCapture? fromMap(Map<dynamic, dynamic>? map) {
    final String? type = map?['type']?.toString();
    if (type == null) return null;
    final dynamic at = map?['at'];
    return NativeScreenCapture(
      type: type,
      at: at is num
          ? DateTime.fromMillisecondsSinceEpoch(at.toInt())
          : DateTime.now(),
    );
  }

  /// `screenshot`, `recordingStarted` or `recordingStopped`.
  final String type;

  /// When the phone reported it.
  final DateTime at;
}

/// The connection between Nylo's screen policy rules and the phone.
///
/// `NativeScreenPolicyDriver` talks to the native code in `nylo_support`.
/// Tests use `FakeScreenPolicyDriver`, which Nylo's test setup installs.
abstract class ScreenPolicyDriver {
  /// What the phone can do.
  Future<ScreenPolicyCapabilities> capabilities();

  /// Applies [request] and returns whether captures now hide the page.
  Future<bool> apply(ScreenPolicyRequest request);

  /// Gives iOS the privacy view as a PNG, or a plain [backgroundColor] when
  /// [png] is null. Other platforms ignore it.
  Future<void> setPrivacyView(Uint8List? png, {required int backgroundColor});

  /// Starts or stops screenshot and recording reports.
  Future<void> setDetecting(bool on);

  /// Captures as the phone reports them, duplicates included.
  Stream<NativeScreenCapture> get captures;
}
