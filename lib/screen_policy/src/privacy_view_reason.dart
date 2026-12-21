/// Why a privacy view is showing in place of a page.
///
/// More reasons may be added in later releases, so a `switch` on this enum
/// should include a `default:` case.
enum PrivacyViewReason {
  /// The app is inactive or shown in the app switcher.
  appSwitcher,

  /// The screen is being recorded or mirrored.
  recording,

  /// iOS, with screenshot blocking on: the picture captures show in place
  /// of the page. It's rendered in advance as a still image, so it shouldn't
  /// animate or wait for data.
  capture,
}
