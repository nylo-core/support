import UIKit

/// Leaves a view out of screenshots, recordings and mirroring, using the
/// layer iOS keeps out of captures for secure text fields.
///
/// This is not an Apple API: it lends the view's layer to the secure canvas
/// inside a `UITextField`. It checks the canvas still exists first, and
/// reports false when iOS has changed, so Nylo can fall back to covering
/// and reporting.
enum SecureLayer {
  /// Whether this iOS still has the secure canvas.
  static var isAvailable: Bool { canvas(in: UITextField()) != nil }

  /// Marks or unmarks [view]. Returns false if iOS no longer allows it.
  @discardableResult
  static func setHidden(_ view: UIView, _ hidden: Bool) -> Bool {
    let field = UITextField()
    guard let canvas = canvas(in: field) else { return false }
    let original = canvas.layer
    canvas.setValue(view.layer, forKey: "layer")
    field.isSecureTextEntry = !hidden
    field.isSecureTextEntry = hidden
    canvas.setValue(original, forKey: "layer")
    return view.layer.delegate === view
  }

  private static func canvas(in field: UITextField) -> UIView? {
    guard let canvas = field.subviews.first,
      NSStringFromClass(type(of: canvas)).contains("Canvas")
    else { return nil }
    return canvas
  }
}
