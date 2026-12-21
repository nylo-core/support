import Flutter
import UIKit

/// Screen policies on iOS.
///
/// - With blocking on (iOS 27 and later), the Flutter view and keyboard are
///   left out of captures, and a picture of the privacy view sits behind
///   them, so captures show it instead.
/// - The picture also goes on top when the app goes inactive, so the app
///   switcher never sees the page, and when a recording starts without
///   blocking.
/// - Screenshots and capture changes are reported as they come.
///
/// Every call is safe to repeat.
final class ScreenPolicyHandler: NSObject, FlutterStreamHandler {
  private let channel: FlutterMethodChannel
  private let events: FlutterEventChannel
  private var sink: FlutterEventSink?

  private var active = false
  private var blockIos = false
  private var coverRecording = false
  private var blocking = false
  private var inactive = false
  private var recording = false

  private var picture: UIImage?
  private var background: UIColor = .systemBackground
  private var behind: UIImageView?
  private var front: UIImageView?
  private let markedWindows = NSHashTable<UIWindow>.weakObjects()
  private var observers: [NSObjectProtocol] = []

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "nylo_support/screen_policy", binaryMessenger: messenger)
    events = FlutterEventChannel(name: "nylo_support/screen_policy/events", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result) ?? result(nil)
    }
    events.setStreamHandler(self)
    observe()
  }

  deinit {
    observers.forEach(NotificationCenter.default.removeObserver)
  }

  // MARK: - Channel

  private func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "capabilities":
      result(capabilities())
    case "apply":
      active = args["active"] as? Bool ?? false
      blockIos = args["blockIos"] as? Bool ?? false
      coverRecording = args["coverRecording"] as? Bool ?? false
      result(update())
    case "setPrivacyView":
      if let color = args["backgroundColor"] as? Int {
        background = UIColor(argb: color)
      }
      if let png = args["png"] as? FlutterStandardTypedData {
        picture = UIImage(data: png.data, scale: UIScreen.main.scale)
      } else {
        picture = nil
      }
      refreshViews()
      result(nil)
    case "setDetecting":
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink: @escaping FlutterEventSink) -> FlutterError? {
    sink = eventSink
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  private func send(_ type: String) {
    sink?(["type": type, "at": Int(Date().timeIntervalSince1970 * 1000)])
  }

  private func capabilities() -> [String: Any] {
    [
      "osVersion": UIDevice.current.systemVersion,
      "canBlockScreenshots": Self.supportsBlocking && SecureLayer.isAvailable,
      "canDetectScreenshots": true,
      "canDetectRecording": true,
      "isRecording": isCaptured,
    ]
  }

  // MARK: - Blocking

  /// Blocking is only allowed where it has been tested on a real phone.
  private static var supportsBlocking: Bool {
    if #available(iOS 27, *) { return true }
    return false
  }

  private var flutterWindow: UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    return windows.first { $0.rootViewController is FlutterViewController }
      ?? windows.first { $0.isKeyWindow }
  }

  private var isCaptured: Bool { flutterWindow?.screen.isCaptured ?? UIScreen.main.isCaptured }

  /// Applies the current request. Returns whether captures now hide the page.
  private func update() -> Bool {
    let want = active && blockIos && Self.supportsBlocking
    if want != blocking, let window = flutterWindow, let view = window.rootViewController?.view {
      if want {
        blocking = SecureLayer.setHidden(view, true)
      } else {
        SecureLayer.setHidden(view, false)
        blocking = false
      }
      markKeyboards(in: window)
    } else if flutterWindow == nil {
      blocking = false
    }
    refreshViews()
    return blocking
  }

  /// Marks the keyboard's windows the same way, so typed text stays out of
  /// captures too.
  private func markKeyboards(in window: UIWindow) {
    for other in window.windowScene?.windows ?? [] where other !== window {
      let name = NSStringFromClass(type(of: other))
      guard name.contains("Keyboard") || name.contains("TextEffects") else { continue }
      if blocking, !markedWindows.contains(other) {
        if SecureLayer.setHidden(other, true) { markedWindows.add(other) }
      } else if !blocking, markedWindows.contains(other) {
        SecureLayer.setHidden(other, false)
        markedWindows.remove(other)
      }
    }
  }

  // MARK: - Privacy view pictures

  private func refreshViews() {
    guard let window = flutterWindow else { return }

    if blocking {
      let view = behind ?? makePictureView()
      behind = view
      view.frame = window.bounds
      view.image = picture
      view.backgroundColor = background
      if view.superview !== window { window.insertSubview(view, at: 0) }
    } else {
      behind?.removeFromSuperview()
    }

    let showFront = active && (inactive || (recording && coverRecording && !blocking))
    if showFront {
      let view = front ?? makePictureView()
      front = view
      view.frame = window.bounds
      view.image = picture
      view.backgroundColor = background
      if view.superview !== window { window.addSubview(view) }
      window.bringSubviewToFront(view)
    } else {
      front?.removeFromSuperview()
    }
  }

  private func makePictureView() -> UIImageView {
    let view = UIImageView()
    view.contentMode = .scaleAspectFill
    view.clipsToBounds = true
    view.isUserInteractionEnabled = false
    view.accessibilityElementsHidden = true
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    return view
  }

  // MARK: - Notifications

  private func observe() {
    let center = NotificationCenter.default
    func on(_ name: Notification.Name, _ block: @escaping (Notification) -> Void) {
      observers.append(center.addObserver(forName: name, object: nil, queue: .main, using: block))
    }
    on(UIApplication.willResignActiveNotification) { [weak self] _ in
      self?.inactive = true
      self?.refreshViews()
    }
    on(UIApplication.didBecomeActiveNotification) { [weak self] _ in
      self?.inactive = false
      self?.refreshViews()
    }
    on(UIApplication.userDidTakeScreenshotNotification) { [weak self] _ in
      self?.send("screenshot")
    }
    on(UIScreen.capturedDidChangeNotification) { [weak self] _ in
      guard let self else { return }
      let now = self.isCaptured
      self.recording = now
      self.refreshViews()
      self.send(now ? "recordingStarted" : "recordingStopped")
    }
    on(UIWindow.didBecomeVisibleNotification) { [weak self] _ in
      guard let self, self.blocking, let window = self.flutterWindow else { return }
      self.markKeyboards(in: window)
    }
  }
}

extension UIColor {
  convenience init(argb: Int) {
    self.init(
      red: CGFloat((argb >> 16) & 0xFF) / 255,
      green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: CGFloat((argb >> 24) & 0xFF) / 255
    )
  }
}
