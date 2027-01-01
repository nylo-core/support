## [7.39.2] - 2027-01-01

### Changed

* Updated the license year to 2027

## [7.39.1] - 2026-12-22

### Fixed

* **Screen policies** - pages keep their state when protection switches on or off, such as returning to a protected page from an open one, or a page outside the router gaining or losing its own policy
* **Screen policies** - opening or closing a page, sheet or dialog above one with a different policy no longer throws "widget tree was locked" or "setState() called during build"

## [7.39.0] - 2026-12-22

### Added

* **Screen policies** - block screenshots and screen recordings on chosen routes and pages, and show a privacy view in their place. Add `.screenPolicy()` to a route, `'screen_policy'` to a route group, or override `screenPolicy` on a `NyPage`; `ScreenPolicy.none` opts a route or page out. Extend `ScreenPolicy` to set `preventScreenshots`, `preventScreenRecording`, `showPrivacyViewWhileRecording`, `privacyView` and `onCapture`, and pass the app's default to `configure(screenPolicy:)`
* **`ScreenPolicyScope`** - protects a sheet or dialog shown over a page without a policy
* **Capture events** - `nylo.useScreenPolicy(detectCaptures: true, onCapture:)` reports screenshots and recordings to the visible page's `onScreenCapture`, its policy's `onCapture`, `ScreenCaptureEvent` listeners and the app's `onCapture`. Android needs `DETECT_SCREEN_CAPTURE` (Android 14+) and `DETECT_SCREEN_RECORDING` (Android 15+) in the app's manifest
* **Native code** - `nylo_support` is now a Flutter plugin for Android (`FLAG_SECURE`, capture callbacks) and iOS (privacy view in the app switcher and while recording, screenshot blocking on iOS 27 and later, switchable with `ScreenPolicy.allowIosScreenshotBlocking`)
* **Testing** - `NyTest.init()` installs `FakeScreenPolicyDriver`, and `ScreenPolicy.simulateCapture` reports a capture in debug builds and tests
* **Nylo Live** - `screenpolicy.pause` lifts screen policies while Metro captures the screen natively, and playbook native screenshots do the same (protocol 15, debug builds only)

## [7.38.2] - 2026-12-06

### Changed

* **Dependencies** - `get_time_ago` ^3.0.2, `error_stack` ^2.2.0, `material_ui` ^1.12.0 and `cupertino_ui` ^1.1.7, with `patrol` ^4.12.0 for development

## [7.38.1] - 2026-11-15

### Fixed

* **Modals** - content taller than a modal scrolls instead of overflowing, and the actions stay on screen. A `child` that is a `ScrollView` or `SingleChildScrollView` scrolls by itself, so its controller and physics keep working. Content that fits keeps its size ([#314](https://github.com/nylo-core/nylo/issues/314))

## [7.38.0] - 2026-11-14

### Changed

* **`material_ui` and `cupertino_ui`** - Nylo's widgets are built on `package:material_ui` and `package:cupertino_ui`, the standalone Material and Cupertino libraries. Import `package:material_ui/material_ui.dart` in your app alongside Nylo
* **Requirements** - Flutter 3.47.0 or later, with Dart 3.13
* **Dependencies** - `material_ui` ^1.11.0, `cupertino_ui` ^1.1.6 and `date_field` ^7.0.0

### Fixed

* **Navigating during startup** - `NyRouter.navigate` and `routeTo` called before the app's first frame, e.g. from a provider's `boot` or a startup event, wait for the navigator to mount and then navigate
* **Pull-to-refresh** - `CollectionView` and `Pullable` draw `MaterialClassicHeader` and the other refresh headers with the app's theme and Material localizations
* **Toasts** - toast content sits on a transparent `Material`, so ink effects and text styles render as designed

## [7.37.2] - 2026-11-12

### Changed

* **Dependencies** - `app_badge_plus` ^1.4.0 and `crypto` ^3.0.8, with `patrol` ^4.11.0 for development

## [7.37.1] - 2026-11-01

### Fixed

* **Modal background color** - `NyBaseModal.show(backgroundColor:)` colors the modal's content area as well as its frame, so one color covers the whole sheet. `modalBackgroundColor` sets the content area to its own color

## [7.37.0] - 2026-10-25

### Added

* **Screenshots** - `Screenshot.capture()` takes a PNG of the app's screen, dialogs and sheets included, and `Screenshot.area('receipt')` captures one `ScreenshotArea`. `shot.store('order-1042.png', disk: 'public')` saves it, and `shot.forStore(ScreenshotStore.ios69, frame: true, caption: 'Checkout in one tap')` sizes it for an App Store or Google Play listing. Captures work in every build mode, so they can power features like sharing a receipt
* **Playbook screenshots** - a `screenshot('cart')` step captures the screen during a playbook run, and `screenshot('cart', locales: ['en', 'es'], themes: ['light', 'dark'])` captures it once per locale and theme, switching in place so the page and its state stay put. `run(onScreenshot:, screenshots: PlaybookScreenshots.all)` collects them from code, and `metro live:run playbook <name>` saves them under `screenshots/<playbook>/`
* **`NyDecoder`, `Decode` and `OneOf`** - typed decoders for `modelDecoders`. `decoders([Decode(User.fromJson), ...])` builds the map and decodes `List<User>` with no extra entry, and `OneOf<LoginResult>.byKey('status', {...})` decodes a response that can take more than one shape, by a body field, by status code, or by your own function, including 4xx/5xx bodies. Closure decoders keep working as before
* **`NyResponse.dataAs<X>()` and `dataIs<X>()`** - read one shape of a `OneOf` response: `response.dataAs<ValidationError>()` returns it or null
* **`FormFieldStyle`** - sets how every form field is drawn: `filled` (the default), `outlined`, `underlined`, or `grouped`, which puts consecutive text, picker, date and switch fields in one card with the label beside the value. Set it app-wide with `Nylo.configure(formFieldStyle:)`, per form with `NyFormWidget.fieldStyle`, or per field with `style:`
* **`NyFieldColors`** - a theme extension holding the colors form fields are drawn with. Fields follow the app's theme by default, using `colorScheme.primary` as the accent; add `NyFieldColors.fromTheme(Brightness.dark, accent: ...)` to a theme's `extensions` to choose them yourself
* **`previewRoute(data:, queryParameters:, stack:)`** - opens a route at launch with the data and query parameters it needs, and `stack` opens routes underneath it so the back button works. Release builds ignore it
* **`NyApp.refreshLocale()` and `NyThemeManager.showTheme()`** - show another locale or theme in place, keeping the page, its state and the navigation stack, without saving the choice
* **Structured log context** - Nylo's own errors and debug logs pass their details as `NyLogger` context, so the message stays readable and the values are listed beside it
* **`FieldStyleRadio(subtitleStyle:)`** - styles a radio option's description, merged over the default, so `FieldStyleRadio(subtitleStyle: TextStyle(color: Colors.teal))` recolors it and keeps its size
* **`toTimeAgoString(pattern:, locale:)`** - `pattern` sets the date format used once a date is past the relative window, and `locale` formats in a language other than the app's, so `date.toTimeAgoString(locale: 'fr', pattern: "d MMM yyyy 'à' HH:mm")` shows `4 déc. 2025 à 15:47` ([#312](https://github.com/nylo-core/nylo/issues/312))

### Fixed

* **Form field spacing** - `NyFormWidget(mainAxisSpacing:)` sets the vertical gap between fields, and `crossAxisSpacing` sets the gap between fields that share a row. Forms that set `crossAxisSpacing` to space fields vertically now pass `mainAxisSpacing` instead
* **Grouped form rows** - a label that wraps keeps the row's inset under it, a counter or error under a grouped text field keeps the same inset, and a hidden field leaves the card around it whole
* **Grouped labels sit beside their field** - each label takes its own width, up to 40% of the row, with a 16pt gap before the field, so `Bio` sits next to its text
* **Prefixes in grouped rows** - a grouped text field, picker or date picker keeps a prefix that isn't a plain `Icon`, so `Field.currency(separateSymbol: true)` shows its symbol and a `prefixIcon` button, like a country code picker, stays. A plain icon still makes way for the row's label
* **Grouped picker arrow** - the arrow on a grouped picker ends on the row's inset, in line with the values in the rows around it
* **Card corners** - outlined and grouped cards draw their border over the rows inside, so a selected radio option or a pressed row keeps the border on the card's rounded corners
* **Themed text follows the theme** - text styled from the theme, such as `Text("Hello").titleLarge()`, looks its style up each time it builds, so it follows a change of theme while its page is open
* **Router group transitions** - a `'transition_type'` set on a route group applies to the routes in it that don't set their own, and a route that sets its own transition keeps it
* **`StyledText` text color** - `StyledText` and `StyledText.template` take the app's text style the way `Text` does, so `StyledText.template("Hello, {{World}}", style: TextStyle(fontSize: 100))` draws "Hello," in the theme's text color

## [7.36.0] - 2026-10-19

### Added

* **`NyController.check()`** - controllers validate their own fields the way pages do: `check((validate) { validate.that(email.text, label: "Email").email(); }, onSuccess: submit)` runs in the controller, needs no page state and returns the `FormValidationResponseBag`

### Changed

* **Bumped `app_links` from `^7.2.1` to `^7.2.2`, `connectivity_plus` from `^7.3.1` to `^7.3.2`, and `url_launcher` from `^6.3.2` to `^6.3.3`** - routine compatibility refreshes

## [7.35.0] - 2026-10-18

### Added

* **Labelled icon finders** - `Find.icon` takes an optional `label` that names the icon in captions and reports, so `Find.icon(Icons.shopping_bag_outlined, label: 'bag')` reads "Tap the bag icon" instead of "Tap icon f37d"

### Fixed

* **Forms in widget tests** - `NyTest.init` adds an event bus when the app has none, so a form's submit button reaches its form in a test that only calls `setupApplication`

## [7.34.0] - 2026-10-18

### Added

* **Top-aligned prefix icons** - `PrefixIconAlignment.top`, set through `InputField(prefixIconAlignment: ...)` or `FieldStyleTextField(prefixIconAlignment: ...)`, lines a multi-line field's prefix icon up with its first line of text, where a single-line field puts it. The icon keeps its theme colour and size, sits at the start edge in RTL, and tapping it focuses the field. `PrefixIconAlignment.center` stays the default ([#309](https://github.com/nylo-core/nylo/issues/309))

### Fixed

* **Textarea floating label** - A multi-line field with a `prefixIcon`, such as `Field.textArea`, floats its label to the same start position as single-line fields. Set `alignLabelWithHint: true` in `decoration` to keep the resting label on the first line instead ([#309](https://github.com/nylo-core/nylo/issues/309))

## [7.33.1] - 2026-10-17

### Fixed

* **Clearing a picker** - Tapping "Clear" on `NyFormPicker` now calls the field's `onChanged` with `null`, and a field cleared back to `null` is validated as empty, so `FormValidator.notEmpty()` fails again after the choice is removed ([#311](https://github.com/nylo-core/nylo/issues/311))

### Changed

* Updated `flutter_local_notifications` to ^22.3.2, `timezone` to ^0.11.2 and `flutter_timezone` to ^5.1.1

## [7.33.0] - 2026-10-14

### Added

* **Playbook countdown** - `playbooks.run` takes `countdown` (0–10 seconds). The overlay counts down on screen before the first step, so there's time to start a screen recording, and each second is streamed as a `countdown` event
* **Simulator in `status`** - On the iOS Simulator, `status` reports the simulator's UDID as `simulator`, read from the app's sandbox path because a Flutter iOS app has an empty `Platform.environment`. Metro uses it to record the right simulator
* Nylo Live protocol 10

### Changed

* **Playbooks hide the finger and step captions by default** - `Playbook.showFinger` is now `false` and `Playbook.caption` is `PlaybookCaption.hidden`. Override `showFinger => true` and `caption => PlaybookCaption.bottom` (or `.top`) to show them

## [7.32.0] - 2026-10-13

### Added

* **Playbooks** - `Playbook` lists the steps of a user journey (`tap`, `longPress`, `type`, `scrollTo`, `see`, `dontSee`, `waitFor`, `waitForPage`, `visit`, `back`, `pause`, `step`, `scene`), and the running app performs them on itself with a visible finger and a step caption. Touches go through `GestureBinding.handlePointerEvent` and typing through `EditableTextState`, so buttons, gestures, input formatters and `onChanged` see the same events as from a person. A plain string target is matched the way a person reads the screen: visible text, then a field's hint or label, a tooltip, a semantics label, a `ValueKey`, then text containing it. `Find` gives precise targets (`Find.icon`, `Find.type<T>()`, `Find.key`, `Find.field` for `NyForm` fields, `.inside()`, `.at()`). A tap is refused, not passed through, when something like a dialog barrier covers its target
* **`play()`** - Runs another playbook as a step, by instance or registered name, with its own `setUp` and `tearDown`. Data flows down (the child's defaults, then the parent's data, then `play(..., data:)`), the run's speed is inherited unless `speed:` is given, results nest in the report, a failing child fails the step, and cycles are refused with the chain named (`Playbook cycle: a → b → a`)
* **`PlaybookSpeed`** - `instant`, `fast`, `natural` and `slow`, and `.times(n)` for a custom pace
* **`showFinger` and `caption`** - Override `showFinger => false` on a playbook to run its steps without the finger, which comes back for a playbook it plays that leaves it on. `caption` puts the step caption at the top, the bottom or hides it. `--no-overlay` or `run(overlay: false)` hides both for a run
* **`PlaybookReport`** - Each step's status and time, nested for `play()` and `scene()`, with the text on screen when a step fails. `toString()` reads like Metro's output
* **Running playbooks from Metro** - `Nylo.addPlaybooks` / `getPlaybooks` and `configure(playbooks:)`, and the live commands `playbooks.list`, `playbooks.run` and `playbooks.stop`. A run returns its id straight away and streams each step as a `nylo.playbook` event, so it can outlast a command's timeout. `status` lists the playbooks. Nylo Live protocol 9
* **`PLAYBOOK_ON_BOOT`** - Comma-separated playbook names in `.env` to play once the app is on screen, at `PLAYBOOK_SPEED`, in debug and profile builds
* **Release builds** - Playbooks don't run in release builds: `Playbook.run()` throws `UnsupportedError`, `addPlaybooks` is ignored, Nylo Live and `PLAYBOOK_ON_BOOT` are off, and Metro's generated registry is empty. `Playbook.isAvailable` says whether this build can run them
* **Testing** - `NyTesterClock(tester)` runs a playbook in a widget test on the tester's clock, so a natural-speed journey takes about a second. `preparePlaybookBinding(binding)` lets a playbook's touches through in integration tests, and `expectPlaybookPassed(report)` fails with the report
* **`FieldStylePicker.decoration` and `prefixIcon`** - Replace the picker's `InputDecoration`, the same way `FieldStyleDateTimePicker.decoration` does for a date field, or just add an icon before the label. A custom decoration keeps the field's label, the dropdown icon and `prefixIcon` where it gives none of its own

### Changed

* **`NyFormPicker` lays out like a text field** - The picker is now an `InputDecorator`: "Select Category" sits as the label until an option is chosen, then floats above it as "Category", with the dropdown icon as the suffix. Defaults move closer to the other fields (16pt text, 13pt padding, 12pt corner radius), and the picker grows to fit its label and choice above `containerHeight`

### Deprecated

* **`FieldStylePicker.placeholderGap`, `widthBreakpoint`, `placeholderAlignment` and `selectedValuePadding`** - The picker lays out like a text field, so they no longer apply. They will be removed in 8.0

### Fixed

* **A saved language that isn't a locale code is dropped** - `NyLocalization` no longer loads a locale like `_v` from a stored value that isn't a language (such as a storage envelope). It logs the value and clears it, and the app starts in its default language
* **`NyLogger` before Nylo starts** - Logging before `Nylo` is initialized no longer throws while checking whether to show the date and time

## [7.31.4] - 2026-10-11

### Fixed

* **`refreshToken` gets a new `Dio` again** - 7.31.3 passed `refreshToken` the service's own client, so the refresh request ran through the service's interceptors and carried its headers, including a bearer token set with `setBearerToken`. An interceptor that reacts to auth, such as one that refreshes on a 401, could then trigger itself. `refreshToken` once more receives a new `Dio`, separate from the service's client and its interceptors

## [7.31.3] - 2026-10-11

### Added

* **`Nylo.hasApiDecoder<T>()`** - Whether an API service is registered for `T`, as a singleton or a factory. `api<T>()` now also finds services registered as singletons
* **`FormValidationResult.firstError`** - The first failing rule's `FormValidationError`, found without building the full error list, so it is cheap to call on every keystroke
* **`BaseThemeConfig.invalidateThemeData()`** - `themeData` is now built once and cached; call this after changing a theme's colors to rebuild it

### Changed

* **Faster boot** - Date formatting and the local time zone, theme setup and saved theme preferences, a language file and its fallback, and async service factories now load in parallel. `onInit`, `onReady` and `onAppReady` still run in list order. `syncKeys` reads storage once instead of once per key, and runs its callbacks together
* **Faster navigation** - Route patterns are compiled once when they are registered, and a route resolved for a push is reused when its page is built. Route guards attached to a route are added to its controller once
* **Faster formatting and validation** - `Number` reuses its `NumberFormat`s per locale, currency and precision (`useLocale` and `useCurrency` clear them), and validation rules compile their patterns once
* **Lighter network logging** - `NetworkLogger` reports payload size from the `Content-Length` header, or as `n items` / `n keys` for a list or map, instead of stringifying the body; `payloadSizeBytes` is `null` when the size is unknown. Deciding whether to pretty-print a body inline stops early instead of stringifying it. `NY_API_LOGS` keeps a summary of each request (method, URI, status code and time) instead of the whole response, and is skipped in release builds
* **Cached responses return sooner** - Writing a response to the cache no longer delays returning it
* **`refreshToken` gets the service's `Dio`** - The `dio` passed to `refreshToken` is now the service's own client, so the refresh request shares its base URL, headers and connection pool
* **Smoother page transitions** - The slide-and-fade transitions use `SlideTransition` and `FadeTransition`, so they animate without rebuilding the page each frame
* **Picker lists build lazily** - `Field.picker`'s option list builds only the visible options
* **Smaller time zone data** - Local notifications load the time zone database for the last and next ten years, which is quicker to initialize
* **Structured logs** - Event, provider, deep link, route, language file and disk log messages carry their details as `context` instead of inside the message text
* **Lint package** - The package now lints with `vibe_check` instead of `flutter_lints`

## [7.31.2] - 2026-09-30

### Fixed

* **Boot completes while the keychain is locked** - With `monitorAppUsage()` on, every boot records the launch in secure storage through `NyAppUsage.appLaunched`. iOS refuses keychain access while the device is locked (`errSecInteractionNotAllowed`), which happens when a push notification launches the app in the background, and the `PlatformException` from that write was thrown out of the boot. The launch now goes unrecorded and the error is logged instead. `appLaunchCount` still throws while the keychain is locked
* **`setLoading` works after its page has closed** - Async work that finished after its state was disposed, such as `CollectionView`'s `refreshData` still fetching when the page closed, called `setState` on the disposed state and threw. Once the state is disposed, `setLoading` stores the value without rebuilding

## [7.31.1] - 2026-09-30

### Fixed

* **`handleFailure` works when the request throws** - Dio throws for a status outside 2xx, so most failed requests reach `handleFailure` through a `DioException`. On that path `network` and `networkResponse` returned the callback's result as the response itself, so a callback that returned nothing (one that only shows a toast, say), plain or `async`, or one that returned a fallback value ended in a `TypeError`. The callback is now awaited when it's `async`, and what it returns is used the same way as for `handleSuccess`: nothing keeps the error response, a `NyResponse` replaces it, and any other value becomes its `data`, which is what `network` returns

## [7.31.0] - 2026-09-28

### Added

* **File storage** - Named disks for keeping files, in the style of Laravel's `Storage` facade: `disk('documents').put('reports/q3.pdf', bytes)`, or `FileStorage.put('notes.txt', 'Hello')` for the default disk. Five disks are ready without any configuration: `local` (the default, in the app's support folder under `nylo/`), `documents`, `cache`, `temp` (pruned after a day) and `assets` (the app bundle under `assets/`, read-only). `nylo.configure(disks: ..., defaultDisk: ...)` and `nylo.addDisks(...)` add or replace disks, built with `DiskConfig.local` (in a `DiskRoot`: `support`, `documents`, `cache`, `temporary`, `library`, `downloads` or `external`), `DiskConfig.path`, `DiskConfig.assets`, `DiskConfig.memory`, `DiskConfig.scoped` (a folder inside another disk) or `DiskConfig.custom` (your own `DiskDriver`), and `FileStorage.build(config)` makes one on demand. On the web, local disks live in memory. Everything is exported from `package:nylo_support/ny_core.dart`, along with `XFile`
* **`Disk`** - Reads files with `get`, `bytes`, `json<T>` (decoding models through `modelDecoders`) and `readStream`, and writes them with `put` (a `String`, bytes or a byte stream), `putJson`, `append` and `prepend`. `putFile` stores an `XFile` from image_picker, file_picker or camera, a `File`, a path or bytes under a random 40-character name with the extension its contents show, streaming it rather than loading it into memory; `putFileAs` takes the name. Also `copy`, `move`, `copyToDisk`, `moveToDisk`, `delete` (one path or many), `download` (through `NyApiService`, so your interceptors apply, with `onProgress` and `cancelToken`; an existing file is replaced only once the download finishes), `exists`, `missing`, `directoryExists`, `size`, `lastModified`, `mimeType` (from the file's first bytes and its extension), `checksum` (`md5` by default, or `sha1`, `sha224`, `sha256`, `sha384` or `sha512`), `path` and `url` for plugins that need a real file, `list`, `files`, `allFiles`, `directories`, `allDirectories`, `makeDirectory`, `deleteDirectory`, `scope` (a disk rooted at a folder, e.g. one per user), `usage` and `prune`. Paths are relative to the disk, always use `/`, and `..` can never climb above the disk's root. Every failure throws a `DiskException` that names the disk and path: `DiskFileNotFoundException`, `DiskReadOnlyException`, `DiskPathTraversalException`, `DiskCorruptedPathException` or `DiskNotConfiguredException`
* **`DiskImage`** - An `ImageProvider` for an image on a disk, e.g. `CircleAvatar(backgroundImage: DiskImage('avatars/me.jpg'))`. It reads through the disk, so it works with every driver and with fakes, and writing the file through its disk evicts the cached image, so the new picture shows on the next frame
* **`DiskDriver`** - The interface behind every disk, with `LocalDiskDriver`, `AssetDiskDriver` and `MemoryDiskDriver` built in. `testDiskDriver(description, create)` runs the contract every built-in writable driver passes against a driver of your own
* **File storage fakes** - `FileStorage.fake('photos')` swaps a disk for an empty in-memory `FakeDisk` with `assertExists`, `assertMissing`, `assertCount`, `assertDirectoryEmpty` and `assertEmpty`. `FakeFile.image('avatar.png', width: 64, height: 64)` makes a real, decodable PNG as an `XFile`, and `FakeFile.create('invoice.pdf', kilobytes: 120)` a file of that many zero bytes with the MIME type its name suggests; both live in memory, so they work inside `testWidgets`. `NyTest.init()` makes every writable disk an in-memory fake on first use (read-only disks such as `assets` stay real), `NyTest.reset()` empties them and `NyTest.dump()` lists their files. All exported from `package:nylo_support/testing/ny_testing.dart`
* **`lockRelease(onError:)`** - An `Exception` thrown by `perform` goes to `onError(error, stackTrace)` once the lock is released, so the caller can react: show what went wrong, undo an optimistic change, or try again. Available on `NyBaseState`, `NyController`, `StateAction` and `PageStateActions`. Without `onError` the exception is logged as before, now with its stack trace
* **New dependencies** - `cross_file` (`^0.3.5+5`, the line image_picker, file_picker and share_plus depend on), `mime`, `crypto` and `path`, for file storage

### Fixed

* **An empty `Field.date` stays empty** - The field showed today (or the style's `firstDate`) while its value was still null, so the form submitted nothing for the date on screen. It now shows nothing until a date is chosen, and the picker still opens on today. It also shows a date set after it opened through `setValue`, `clear` empties both what it shows and its value, and it keeps the field's label under a style `decoration` that has no label or hint of its own
* **`Field.picker` grows to fit its text** - The box had a fixed `containerHeight`, so a long choice or a large text size was clipped. `containerHeight` is now the minimum height, and the field name keeps to one line and the choice to two, ending in an ellipsis
* **`Field.chips` shows which chips are selected in dark mode** - Selected and unselected chips were both drawn in the dark surface color. Selected chips now use the selected color (white by default), and a label or checkmark that would be hard to read on its chip (below 4.5:1 contrast) switches to black or white
* **The password visibility toggle is a labelled button** - `InputField`'s show/hide password icon is now an `IconButton`, at least 48pt square, with a "Show password" / "Hide password" tooltip that screen readers announce (the new `nylo.input_field.show_password` and `nylo.input_field.hide_password` keys)

## [7.30.1] - 2026-09-23

### Changed

* **Nylo Live dartdoc names the commands as nylo_framework 7.2.0 ships them** - `Seeder`, `StorageSnapshot`, `SnapshotSeeder`, `LiveCommand.seed`, `SeedRecorder` and `Nylo.addSeeders` pointed at `metro live:seed`, `metro live:seed:rollback`, `metro live:export` and `metro live:import`, which aren't top-level commands. Seeding, rolling back and exporting run inside the `metro live` shell (`seed <name>`, `seed:rollback <name>`, `export`), and a snapshot file loads with `seed <file>`. `LiveCommand.description` is now documented as shown by the command's `--help`, since there is no `metro live:commands`. The 7.30.0 entry below uses the old names; read them as the shell commands

## [7.30.0] - 2026-09-23

### Added

* **Nylo Live** - While the app runs in debug or profile mode, Metro can reach into it over the Dart VM service: `Nylo.init` calls `NyLive.install`, which registers every built-in command as a service extension (`ext.nylo.<command>`) on the main isolate, unless the app calls `nylo.useLive(false)` first. Metro discovers the running app through the Dart Tooling Daemon and calls these extensions to drive routing (`routes`, `route.current`, `route.push`, `route.back`), deep links (`deeplink.show`, `deeplink.open`), storage and Backpack (`storage.list/get/set/delete/clear/export`, `snapshot.import`, `backpack.list/get/set/delete`), auth (`auth.show/login/logout`), locale and theme switching, on-screen page state (`state.data`, backed by the new `LiveStateInspector`, which walks the element tree and reads a state's own fields through the VM service's `evaluate` since Flutter has no reflection), and event/toast triggering. Route changes and log entries stream live to Metro via the new `NyLiveNavigatorObserver` and `NyLogger.addListener`. An app registers its own commands and data seeders with `nylo.addLiveCommands({...})` / `nylo.addSeeders({...})`, written as `LiveCommand` subclasses (`builder`/`handle`, with a `CommandBuilder`/`CommandResult` pair mirroring Metro's own command API) and runs them from the terminal while the app is live. Read-only commands work in profile builds too; commands that change the app are debug-only, and nothing is registered in release builds
* **`NyDeepLinkHandler.resolve`** and **`DeepLinkTarget`** - Reports where an incoming URI would take the app - the read `path`, whether it's `registered`, the `target` it actually resolves to (the registered path, or `fallbackRoute` when it isn't), the parsed `queryParameters`, and a computed `usedFallback` - without navigating. The existing dispatch path calls this same method, so a link is reported exactly as it will be handled
* **`Seeder`** - Puts a running app into a known state and back out again. Write `up()` to add data (sign in, mark onboarding complete, seed local records) using your models, `Auth` and `NyStorage`; every storage and Backpack value it touches is recorded automatically, so the default `down()` (`restore()`) puts each one back exactly as it was, in reverse order, even across a hot restart. A seeder can run others with `seed()`, recorded as nested runs and rolled back with them. Create one with `metro make:seeder <name>`, run it with `metro live:seed <name>`, undo it with `metro live:seed:rollback <name>`
* **`StorageSnapshot`** - Captures every storage and Backpack value (`StorageSnapshot.capture`, `metro live:export`) into a portable JSON shape and writes it back (`apply`, `metro live:import`, or `Seeder.importSnapshot` for a snapshot bundled into a seeder as a `SnapshotSeeder`). A `Model`, or any class with a registered decoder, is tagged by class name so it comes back through its own decoder rather than as a plain map; `only`/`except` glob patterns and a `backpack: false` flag narrow what's captured
* **Typed page actions (`PageStateActions`)** - `path.actions` (the new `RouteViewExt.actions` getter) returns a `PageStateActions` for calling a page from outside it: `showToast`, `refreshPage`, `pop`, `confirmAction`, `lockRelease`, `validate`, `changeLanguage`, and a generic `call(name, data)` (also reachable as `HomePage.actions("shake_the_logo")` now that `StateActions` has a `call` operator). Subclassing `PageStateActions` and declaring methods with no body turns each into a typed action, routed through `noSuchMethod` and sent as the method's `Symbol` plus its arguments; the receiving `NyPage`/`NyState` registers a handler for that symbol in `stateActions` (now `Map<Object, Function>`) and dispatches to it with `Function.apply`. A `Symbol` literal (`#shakeTheLogo`) survives `flutter build --obfuscate`
* **Built-in English translations for Nylo's own UI text** - `NyLocalization.translate` falls back to the new `nylo.*` keys (toasts, confirm dialogs, form validation messages, input field labels, form collection prompts, page-not-found, offline banner, language switcher, journey step labels, collection view states) when a key is missing from both the active and fallback language files, so an app whose `lang/` files predate a key still sees correct English text instead of the raw key
* **`NyLogger.addListener` / `removeListener`** - Registers any number of listeners that receive every log entry alongside the single `onLog` callback
* **`Backpack.keys`** - The keys currently held in Backpack, including internal ones (`nylo`, `event_bus`)
* **`MetroService.makeSeeder`** and the `lib/app/seeders` convention - Scaffolds a new seeder file; registering it with the app is left to the caller

### Changed

* **`NyFormWidget.submit`, `NyFormActions.submit` and `NyFormData.submit` return `Future<void>`** - The Future completes once `onSuccess` or `onFailure` (and any Future either one returns) has finished, so a button's `onPressed` can return it and stay locked for the whole submission; it completes with the error if either callback throws. `NyFormWidget.submit` also tracks how many mounted form states are listening under each name, so a submit sent to a name with nothing mounted is reported once via `NyLogger.error` and its Future completes immediately instead of waiting on an event nothing will answer
* **Built-in dialogs, toasts, form validation and input defaults resolve through translation keys** - Every built-in `FormRule`'s default `message` (e.g. `FormRuleEmail`, `FormRuleMinLength`), the default titles in `StateAction`'s toast helpers, `NyController.confirmAction`'s `dismissText`, `InputField.password`/`.emailAddress` label text, and `FormCollection`'s selection-error text now default to a `nylo.*` key resolved through the new built-in translations, so behavior is unchanged for an app with no matching `lang/` entry. `FormRule` gained a `messageArguments` map for rule-specific placeholders (`{{minLength}}`, `{{age}}`, etc.), and `FormValidationResponse` (and its `FormValidationError`/`FormValidationSuccess` subclasses) gained an `attribute` field and a `message` getter that runs the rule's message through translation with those arguments plus the field's own translated name
* **`NyLocalization.translate` resolves `nylo.*` keys even before `_values` is loaded**, falling back to the built-in defaults instead of returning the raw key

### Fixed

* **`ButtonState` and `NyFormWidget.submit` now lock for an `async`-declared callback typed as `void Function()`** - Whether the button locked was decided by checking `widget.onSubmit` against the static type `Future Function()`, which a method like `void submit() async {}` never matches even though calling it returns a `Future`. The button now locks based on what the callback actually returns (`result is Future`), and drops a second call outright while already locked, covering a tap that lands before the button redraws as locked
* **`lockRelease` now releases its lock however `perform` throws** - The lock was only released after the `try`/`on Exception catch`, so an `Error` (or anything not caught) propagated past it and left the name locked for good. Releasing the lock now happens in a `finally`, so it clears regardless of what `perform` throws, while the error still propagates as before
* **`NyPage` and `NyState` share one implementation for state actions** - Each previously kept its own copy of the restore-from-history and action-dispatch logic: `NyPage` guessed whether a handler took a parameter by string-matching its `runtimeType`, `NyState` called the handler and retried without arguments only after catching a `NoSuchMethodError` (which could also mask a real one thrown inside the handler). Both now share `NyBaseState.listenForStateUpdates`/`restoreStateFromHistory`/`handleStateAction`, which checks `handler is Function(Never)` / `Function()` directly
* **A dotted translation key now stops as soon as it runs past a string value** - `NyLocalization`'s nested lookup kept the last resolved string when a later segment of a key (e.g. `"hello.world"` where `"hello"` is itself a string) couldn't be indexed further, so an unrelated key could resolve to it
* **`FormRuleLowercase` keeps its default message** - Its constructor took `message` as a bare initializing formal (`this.message`) with no default, which set the field to `null` whenever no custom message was passed. It now follows the same `if (message != null) this.message = message;` pattern as every other rule, so the default (now `nylo.validation.lowercase`) is kept
* **`NavigationHub` tab titles follow a language change** - `didChangeDependencies` now compares the hub's `Localizations` locale against the one `pages` was last built with and regenerates the tabs when it changes, so titles built with `.tr()` update immediately on a language switch
* **Scheduling an exact notification on Android 14+ without the exact-alarm permission** - `LocalNotification` now checks `canScheduleExactNotifications()` first and automatically schedules with the nearest inexact equivalent instead of throwing `exact_alarms_not_permitted`, logging a warning

### Deprecated

* **`RouteViewExt.stateRefresh()`** - Replaced by `actions.refreshPage()` (see the new `PageStateActions` above)

## [7.29.0] - 2026-09-06

### Added

* **Metro commands contributed by packages** - A dependency can ship a `metro_commands.json` in its package root (entries shaped like `commands.json`, but `script` must name a Dart file directly inside the package's own `bin/` folder, e.g. `"my_command.dart"`), and Metro now discovers it automatically through `.dart_tool/package_config.json` via the new `MetroService.discoverPackageCommands`. Each discovered command runs as `dart run <package>:<executable>` from the project's working directory, so its imports resolve through the project rather than the package. `MetroService.discoverCustomCommands` now merges the project's own `commands.json` with every package's commands through the new `MetroService.mergeCommands`, with `reservedCommands` (built-ins) taking precedence over the project, and the project over packages; a shadowed command is dropped with a console warning naming whether "your project" or which package already claims it. `NyCommand` gained `package` (`null` for project commands), `description`, a computed `fullName` (`category:name`), and `isFromPackage`. The new `MetroService.customCommandsMenu` renders the menu text, listing project commands under `[Custom Commands]` and each package's under `[<package> Commands]`, with descriptions aligned in columns
* **`MetroService.runProcessWithArguments`** - Runs an executable with its arguments passed as a list rather than joined into one shell string, so an argument containing spaces survives, and returns the child process's exit code while sharing the terminal's stdio

### Changed

* **`MetroService.runCommand` returns the command's exit code** - Its return type changed from `Future<void>` to `Future<int>`; an action whose result is not an `int` is treated as success (`0`). Existing callers that await the call without using its result are unaffected
* **`MetroService.discoverCommands` gained `scriptDirectory`, `package`, `defaultCategory`, and `workingDirectory` parameters** - All optional, so existing calls are unaffected; they let package-contributed commands resolve their scripts from the package's own `bin/` folder and run from the project's directory instead of the built-in `lib/app/commands` convention

### Fixed

* **`MetroService.discoverCommands` treating same-named commands in different categories as duplicates** - Duplicate detection compared `name` alone, so `{category: "app", name: "sync"}` and `{category: "demo", name: "sync"}` in the same `commands.json` collapsed to one entry. The check now keys on `category:name`, matching the identity `fullName` and the menu already use

## [7.28.0] - 2026-08-21

### Added

* **`name` and `path` constructor parameters on `NavigationHub`** - `NavigationHub(this.pages, {super.name, super.path})` forwards both to `NyPage`, so a hub can declare the state name it is addressed by. This lets a hub and the `NavigationHubStateActions` that drive it agree on one name, e.g. `MyHub({super.key}) : super(child: () => _MyHubState(), stateName: path.stateName());` alongside `static NavigationHubStateActions stateActions = NavigationHubStateActions(path.stateName());`
* **`NyStatefulWidget.declaredStateName`** - Holds the `stateName` passed to the constructor, when one was given. The existing `state` member becomes a computed getter that returns `declaredStateName` when set and otherwise derives the name from the widget's own class, so the name a widget listens on is always available even where no `stateName` was declared
* **A reported route whose builder names no page** - A route built from a function declared to return `Widget` - a tear-off of a named function, or a variable typed as the `RouteView` signature - carries that declared type at runtime instead of the page class, so the page behind it cannot be read back from the route and the derived state name reaches nothing. `NyLogger.error` now names such a route once, with both ways to address it: build the route from a closure that returns the page, `("/my-page", (_) => MyPage())`, or give the page a name of its own via `super(child: () => _MyPageState(), stateName: "/my-page")`. Previously the state update was dropped by the event bus in silence
* **A reported state name that reaches no `NavigationHub`** - `NavigationHubStateActions.nextPage()` and `previousPage()` now report once, via `NyLogger.error`, when no hub is listening on the name they address, detected from the absence of the `${state}_current_tab` key a hub writes as the first thing its `init` does. A journey that could not advance previously did so without a trace

### Changed

* **State names are built from the page's widget class on both ends of a state update** - Every name now resolves through a single helper (`lib/helpers/src/state_name.dart`), so the listening end (`NyPage`, `NyState`) and the sending end (`RouteViewExt.stateName`, `updateState` with a `RouteView`, `stateAction`) build the same string from the same class. The widget class is the anchor because it is the only class both ends can see - a sender holds a `RouteView`, which knows the widget it builds and nothing about the state behind it. For the naming convention Metro scaffolds (`MyPage` with `_MyPageState`) the resulting name is unchanged; a state class named outside that convention now resolves to `Closure: () => _${WidgetClass}State` on both ends rather than to its own class name
* **`NyState` points its controller at the page it is used from** - `_controller.state` is now assigned the resolved `stateName` on every `initState`, rather than only when it still held the initial `"/"`. A controller registered as a singleton is shared by every page that asks for it, so `controller.refreshPage()` and the other controller state helpers now address the page they are called from instead of the name an earlier page left behind

### Fixed

* **State updates not arriving in obfuscated builds** - The listening end read the state class (`child.runtimeType`) while senders read the widget class from the route builder's return type. `flutter build --obfuscate` renames a widget and its state to two unrelated symbols, so the two ends produced names that no longer matched and every update sent to the page was dropped. Both ends now read the widget class, which a compiler that renames classes renames for both at once. `updateState`'s history lookup contributed the same failure through `element.event.runtimeType.toString() != 'UpdateState'`, a comparison against a class name that obfuscation rewrites; it now tests `event is! UpdateState` and reads the event's `data` field rather than `props[1]`
* **`NyPage` adopting another page's state data on init** - Restoring from the event bus history took the last `UpdateState` entry regardless of which state it was sent to, so a page could open holding a payload addressed to a different page. The lookup now matches `stateName` before taking the most recent entry
* **`JourneyState.isLastStep` reporting the last step where a journey has no steps** - With `totalSteps` at `0` the comparison read `0 >= -1` and answered true, so a step whose hub data had not been read yet was treated as the end of the journey. The getter now requires `totalSteps > 0`

## [7.27.5] - 2026-08-18

### Changed

* **Bumped `intl` from `^0.20.2` to `^0.20.3`, `flutter_local_notifications` from `^22.2.0` to `^22.3.0`, `app_badge_plus` from `^1.3.2` to `^1.3.4`, `win32` from `^6.3.0` to `^6.4.0`, and `patrol` (dev) from `^4.8.0` to `^4.9.0`** - routine compatibility refreshes
* **Excluded platform build output directories (`build/`, `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`) from static analysis in `analysis_options.yaml`** - keeps the analyzer focused on the package's Dart sources

### Fixed

* **`MetroService.discoverCustomCommands` returning an unawaited `Future` inside its try block** - an asynchronous failure from `discoverCommands` would escape the surrounding catch instead of surfacing the "Error loading custom commands" console message; the return is now awaited in `lib/metro/src/metro_service.dart`
* **`CollectionView` passing the deprecated `cacheExtent` parameter to its internal `ListView`s** - Flutter deprecated `cacheExtent` in favour of `scrollCacheExtent` after v3.41.0-0.0.pre. The three list builders in `lib/widgets/src/collection_view.dart` now pass `scrollCacheExtent`, converting the widget's `double? cacheExtent` to `ScrollCacheExtent.pixels(...)` - the same pixel semantics as before, so the public `CollectionView.cacheExtent` API is unchanged

## [7.27.4] - 2026-08-02

### Changed

* **Bumped `dio` from `^5.10.0` to `^5.11.0`, `connectivity_plus` from `^7.2.0` to `^7.3.1`, `flutter_local_notifications` from `^22.0.1` to `^22.2.0`, `uuid` from `^4.5.3` to `^4.6.0`, `app_links` from `^7.2.0` to `^7.2.1`, `app_badge_plus` from `^1.3.1` to `^1.3.2`, `get_time_ago` from `^2.4.0` to `^2.4.1`, `error_stack` from `^2.1.4` to `^2.1.5`, and `patrol` (dev) from `^4.6.1` to `^4.8.0`** - routine compatibility refreshes

## [7.27.3] - 2026-07-06

### Changed

* **Re-tightened `collection` from `^1.18.0` to `^1.19.1` and `characters` from `^1.4.0` to `^1.4.1`** - both packages are vendored by the Flutter SDK, and the `>=3.44.0` floor adopted in 7.27.2 ships `collection 1.19.1` and `characters 1.4.1`, so the constraints now match the versions the minimum supported Flutter provides
* **Bumped `dio` from `^5.9.2` to `^5.10.0`, `connectivity_plus` from `^7.1.1` to `^7.2.0`, `app_links` from `^7.1.1` to `^7.2.0`, `equatable` from `^2.0.8` to `^2.1.0`, `get_time_ago` from `^2.3.2` to `^2.4.0`, `flutter_local_notifications` from `^22.0.0` to `^22.0.1`, `path_provider` from `^2.1.5` to `^2.1.6`, `timezone` from `^0.11.0` to `^0.11.1`, and `app_badge_plus` from `^1.3.0` to `^1.3.1`** - routine compatibility refreshes

## [7.27.2] - 2026-06-08

### Changed

* **Bumped `flutter_local_notifications` from `^21.0.0` to `^22.0.0`** - the v22 line ships a dedicated web implementation (the new `flutter_local_notifications_web`) and advances the platform interface to `12.0.0`
* **Bumped `app_links` from `^7.0.0` to `^7.1.1`, `flutter_timezone` from `^5.0.2` to `^5.1.0`, `app_badge_plus` from `^1.2.10` to `^1.3.0`, `flutter_secure_storage` from `^10.3.0` to `^10.3.1`, and `patrol` (dev) from `^4.6.0` to `^4.6.1`** - routine compatibility refreshes
* **Raised the `environment` constraints to `sdk: ^3.12.0` and `flutter: ">=3.44.0"`** - the upgraded dependencies lift the resolved floor to Dart 3.12.0 / Flutter 3.44.0, so the declared minimums now state the true requirement

## [7.27.1] - 2026-06-02

### Fixed

* **`NetworkLogger` crashing the Flutter tool's log reader on multi-byte characters** - The interceptor wrapped long request/response lines with `String.substring`, which slices on UTF-16 code-unit boundaries and can cut a surrogate pair (any non-BMP character, e.g. an emoji) in half. The resulting lone surrogates are encoded as U+FFFD on stdout, which crashed the Flutter tool's log reader. Line wrapping now iterates grapheme clusters via `package:characters`, keeping emoji - along with composed sequences like flags and ZWJ emoji - whole. This affects both `_printBlock` and the key/value pretty-printer in `lib/networking/src/interceptors/network_logger.dart`

## [7.27.0] - 2026-05-25

### Added

* **Multi-instance `NyStateManaged` widgets** - `NyStateManaged` now exposes a `baseState` (widget-type identifier) and an `id` (instance identifier) constructor parameter, plus a composed `stateKey` getter that resolves to `baseState` when `id` is null and `"${baseState}_$id"` otherwise. Multiple instances of the same managed widget can now receive scoped state updates rather than sharing a single routing key
* **`stateAction(action, state:, id:)`** - The state-action helper accepts a new optional `id` argument; when `state` is a `String` and `id` is supplied, the dispatch key becomes `"${state}_$id"`, delivering the action to the matching `NyStateManaged` instance only
* **`name` constructor parameter on `NyBaseState`, `NyState`, `NyPage`, and `JourneyState`** - Provides an explicit state-name override. When set it takes precedence over the existing `path` argument (`stateName = name ?? path`). `NyState.initState` additionally adopts the parent `NyStateManaged.stateKey` as its `stateName` when the managed widget declares a `baseState`, so the routing key flows from the widget down to its state automatically

### Deprecated

* **`NyStateManaged.stateName` (constructor parameter and getter)** - Superseded by `id`. The constructor still accepts `stateName` and forwards it to `id` (`id = id ?? stateName`), and the `stateName` getter now returns `id`, so existing call sites keep compiling. New code should pass `baseState` + `id` and read `stateKey` for the composed routing key

## [7.26.2] - 2026-05-23

### Changed

* **Bumped `error_stack` from `^2.1.3` to `^2.1.4`** - routine compatibility refresh

## [7.26.1] - 2026-05-23

### Changed

* **Bumped `win32` from `^5.15.0` to `^6.3.0`** - the v6 API tightens the FFI surface: console handles are now exposed as the typed `HANDLE` struct (with `.value` returning the raw `int`), `SetConsoleMode` accepts a `CONSOLE_MODE` wrapper around its mode bitmask, and `CONSOLE_CURSOR_INFO.bVisible` is a `bool` instead of a `0`/`1` integer. `TermLibWindows` (`lib/dart_console/src/ffi/win/termlib_win.dart`) has been updated for each of these: `inputHandle`/`outputHandle` are now `HANDLE`, populated via `GetStdHandle(...).value`; `disableRawMode()` wraps its bitmask in `CONSOLE_MODE(...)`; `disabledRawModeMask` is now typed `CONSOLE_MODE`; and `hideCursor`/`showCursor` set `bVisible = false`/`bVisible = true`
* **Bumped `app_links` from `^6.3.2` to `^7.0.0`** - keeps the deep-link plumbing introduced in 7.26.0 (`Nylo.useDeepLinks`, `Nylo.onIncomingLink`, `NyDeepLinkHandler`) aligned with the latest plugin
* **Bumped `flutter_secure_storage` from `^10.0.0` to `^10.3.0`**, `error_stack` from `^2.1.2` to `^2.1.3`, `flutter_multi_formatter` from `^2.13.10` to `^2.13.11`, `app_badge_plus` from `^1.2.9` to `^1.2.10`, and `patrol` from `^4.5.0` to `^4.6.0` - routine compatibility refreshes

## [7.26.0] - 2026-05-21

### Added

* **Deep linking support** - New `Nylo.useDeepLinks({String? fallbackRoute})` opts the app into platform deep-link capture (Android App Links, iOS Universal Links, custom URL schemes, and web URLs) through the new `app_links` dependency. Captured URIs are routed through the registered `NyRouter`; a path that is not registered routes to `fallbackRoute` when one is supplied, otherwise it falls through to the existing unknown-route handler
* **`Nylo.onIncomingLink((Uri uri) async => bool)`** - Registers a callback invoked for every captured deep link before routing. Return `true` to let Nylo route automatically, or `false` to handle the URI yourself
* **`NyDeepLinkHandler`** - Exported from `router/ny_router.dart`; encapsulates cold-start and warm-start URI capture and dispatch, with injectable `AppLinks` and dispatcher seams for testing

### Changed

* **Relaxed `collection` from `^1.19.1` to `^1.18.0`** - `collection` is also vendored by the Flutter SDK; the looser floor removes the same class of resolution conflict as the `characters` fix below
* **Corrected the `environment` Flutter constraint from `>=3.24.0` to `>=3.38.4`** - the previous value could not be satisfied alongside the `sdk: ^3.10.7` Dart constraint (Flutter 3.24 ships Dart 3.5), so it now states the true minimum

### Deprecated

* **`Nylo.onDeepLink(callback)`** - Superseded by `Nylo.onIncomingLink`. The old form fires on every named route, not just deep links; it will be removed in 8.0

### Fixed

* **Nylo no longer crashes on Flutter web during boot** - `NyLogger._colorize()` accessed `stdout.supportsAnsiEscapes`, which throws `Unsupported operation` on web because `dart:io` is unavailable in the browser. `stdout` access is now guarded behind a `kIsWeb` check
* **`.dd()` no longer throws `UnsupportedError` on Flutter web** - the `dd()` ("dump and die") extensions on `String`, `int`, `double`, `bool`, `Map`, `List`, and `DateTime` called `dart:io`'s `exit(0)`, which is unavailable on web. Dump-and-exit now routes through the new `NyLogger.dd()` helper, which skips the `exit()` step on web and behaves like `dump()` there
* **`flutter pub get` now resolves across all supported Flutter releases** - `characters` was constrained to `^1.4.1`, but the Flutter SDK vendors `characters` at an exact version and the 3.38 stable line ships `1.4.0`. Dependency resolution therefore failed on any Flutter release that bundles `characters 1.4.0`. The constraint is now `^1.4.0`, which resolves whether the SDK bundles `1.4.0` or `1.4.1`
* **Router page transitions compile on Flutter 3.44+** - Flutter 3.44 relocated `CupertinoPageTransitionsBuilder` from the material library to the cupertino library. The router transition files (`ny_page_transition_settings.dart`, `page_transition.dart`, `transition_type.dart`) now import `package:flutter/cupertino.dart` so the class resolves on current Flutter releases

## [7.25.0] - 2026-05-15

### Added

* **Closure-based validator on `InputField`** - New `validate` parameter accepts `(FormValidator validate, dynamic data) { ... }`, letting you build rules inline without constructing a `FormValidator` up front. Use `validate.that(data, "Field").minLength(3)` inside the closure. Mutually exclusive with the existing `formValidator` parameter (enforced via assertion)
* **`FormValidator.that(data, [attribute])`** - New chainable configuration method that sets the value and attribute in a single call and returns `this`, designed for use inside `InputField.validate` closures
* **`FormValidatorCallback` typedef** - Public signature `void Function(FormValidator validate, dynamic data)` for the closure used by `InputField.validate`
* **`paddingOnly`, `paddingSymmetric`, and `visibleWhen` extensions on `StatefulWidget`** - Previously only available on `StatelessWidget`; `StyledText` and other `StatefulWidget`s can now be wrapped via these fluent helpers (e.g. `StyledText.template(...).paddingOnly(top: 20)`)

### Fixed

* **`InputField.handleValidationError` now fires when validation results change** - The callback was declared but never invoked by the internal `_validate` flow. Results are now reported on each transition (first run and whenever the error message changes), deferred to the next frame so handlers can safely call `setState`

## [7.24.2] - 2026-05-10

### Fixed

* **`MetroService.runProcess` no longer breaks the parent CLI's stdin** - the helper used to wire `stdin.pipe(process.stdin)` to the child, which left the parent's stdin in a consumed state once the child exited. Subsequent `readLineSync`-based prompts (e.g. in scaffold-ui's auth/iap dialogs) returned `null` and the unhandled `!`-on-null tore down the program. The child now inherits the parent's file descriptors directly via `ProcessStartMode.inheritStdio`, leaving the parent's stdin untouched
* **`dart_console.disableRawMode()` no longer zeroes the Windows console mode** - the disabled-mode bitmask was built with `&` instead of `|`, so the OR-only-makes-sense flags resolved to `0` and `SetConsoleMode(handle, 0)` killed line input, echo, and processed input. As a result, `stdin.readLineSync` on Windows could not detect Enter after a `Console.readKey` call. The mask is now correctly OR-combined

## [7.24.1] - 2026-05-10

### Fixed

* **`CollectionView` no longer crashes mid-refresh on long lists** - `_onRefresh` previously assigned `_data = []` synchronously *before* awaiting the new data, which could leave the live `SliverList` pointing at an empty list mid-frame and throw `RangeError` when cached children relayed out. `_data` is now mutated only inside `setState` after the new data resolves
* **`CollectionView` accepts `List<dynamic>` returned from JSON-decoded API responses** - previously a `List<dynamic>` (the typical shape from `jsonDecode`) would trip an internal `List<T>` assertion. The widget now lazily casts via `List.cast<T>()`, so callers no longer have to call `.cast<T>()` themselves
* **`CollectionView.stateActions(name).refreshData()` no longer clears the list mid-fetch** - `_data` was being cleared synchronously before the new data resolved, briefly showing an empty state. The list is now preserved until the new data is ready
* **Null result from `paginatedData` on pull-to-refresh now preserves the existing list** instead of incorrectly calling `loadNoData()`. The refresh indicator settles and the previous data remains visible

## [7.24.0] - 2026-05-07

### Added

* **`Str` helper class** - New static utility class for string manipulation. Includes search/position helpers (`after`, `before`, `between`, `contains`, `startsWith`, `endsWith`, `is_`, `position`, `match`, `excerpt`), case conversions (`camel`, `snake`, `kebab`, `studly`, `title`, `headline`), trimming/capping (`limit`, `words`, `finish`, `start`, `wrap`, `unwrap`, `squish`), replace/transform (`replace`, `remove`, `swap`, `deduplicate`, `ucsplit`), slug generation, padding (`padBoth`, `padLeft`, `padRight`, `padNumber`), substring/chars (`substr`, `take`, `charAt`, `reverse`, `repeat`), masking, random/IDs (`random`, `password`, `uuid`, `uuid7`, `ulid`), and validation (`isAscii`, `isJson`, `isUrl`, `isUuid`, `isUlid`)
* **`Number` helper class** - New static utility class for working with numbers. Includes formatting (`format`, `currency`, `percentage`, `fileSize`, `forHumans`, `abbreviate`), ordinal/spelling (`ordinal`, `spell`, `spellOrdinal`), parsing (`parseInt`, `parseFloat`), math/utility (`clamp`, `trim`, `pairs`, `between`, `round`, `floor`, `ceil`, `lerp`, `scale`, `gcd`, `lcm`, `degrees`, `radians`), random generation, file-size inverse/duration (`toBytes`, `duration`), and range/aggregates (`range`, `sum`, `average`, `median`, `min`, `max`). Configurable default locale and currency
* **`Arr` helper class** - New static utility class for working with lists. Includes type checks (`accessible`, `isList`, `isAssoc`), construction (`wrap`, `flatten`, `collapse`, `crossJoin`), filtering (`first`, `last`, `where`, `reject`, `whereNotNull`, `unique`, `exceptValues`, `onlyValues`), slicing/chunking (`take`, `chunk`, `prepend`, `push`, `interleave`), ordering (`shuffle`, `sort`, `sortDesc`, `sortRecursive`), random selection, iteration (`map`, `mapWithKeys`, `flatMap`, `indexed`, `partition`, `groupBy`), immutable mutations (`replaceAt`, `move`, `swap`), aggregates (`every`, `some`, `sole`, `join`, `sum`, `average`, `median`, `min`, `max`, `countBy`), and map-list operations (`pluck`, `keyBy`, `select`)
* **`Obj` helper class** - New static utility class for working with maps using dot notation. Includes read (`get`, `has`, `hasAny`, `hasAll`, `exists`), typed read (`getString`, `getInt`, `getDouble`, `getBool`, `getList`, `getMap`), mutating writes (`set`, `add`, `forget`, `pull`), subset (`only`, `except`, `prependKeysWith`, `divide`), filter (`whereNotNull`, `whereNotEmpty`), transform (`mapKeys`, `mapValues`, `flip`), flatten/inflate (`dot`, `undot`), and merge/compare/query helpers (`merge`, `deepEquals`, `query`)

## [7.23.1] - 2026-05-01

### Changed

* Bumped `error_stack` dependency from `^2.1.1` to `^2.1.2`

## [7.23.0] - 2026-04-30

### Added

* **`NyStateManaged` widget** - A new `StatefulWidget` that accepts a `child` (either a `State` instance or a function returning one) and an optional `stateName`, allowing pre-built states to be wired into the widget tree directly via `createState`. Exported from `package:nylo_support/widgets/ny_widgets.dart`

## [7.22.0] - 2026-04-28

### Added

* **Toast helper methods now accept `duration` and `data` parameters** - `showToastSorry`, `showToastWarning`, `showToastInfo`, `showToastDanger`, `showToastOops`, and `showToastSuccess` now forward optional `duration` (custom display time) and `data` (custom payload) arguments to the underlying `showToast` call

### Changed

* **`description` parameter on toast helpers is now optional** - `showToastSorry`, `showToastWarning`, `showToastInfo`, `showToastDanger`, `showToastOops`, and `showToastSuccess` no longer require `description`, aligning their signatures with the underlying `showToast` method. Existing call sites continue to work unchanged

## [7.21.0] - 2026-04-28

### Removed (BREAKING)

* **Metro CLI theme scaffolding commands removed** - The `make:theme` and `make:theme_colors` Metro commands have been removed along with their underlying methods (`MetroService.makeTheme`, `MetroService.makeThemeColors`, `MetroService.addToTheme`). The `themesFolder`, `themeColorsFolder`, and `themeDarkFlag` constants have also been removed. Themes can still be created manually in `lib/resources/themes/`

## [7.20.2] - 2026-04-26

### Changed

* Bumped `error_stack` dependency from `^2.0.1` to `^2.1.1`

## [7.20.1] - 2026-04-26

### Fixed

* **`NyScheduler.getKeyTaskOnce(name)` now returns the full prefixed storage key** (`ny_scheduler_${name}_once`) instead of the unprefixed `${name}_once`. This makes the documented reset pattern `await NyStorage.delete(NyScheduler.getKeyTaskOnce("welcome_to_app"))` actually delete the stored flag

### Added

* **`NyScheduler.clearTaskOnce(name)`** convenience method that clears a once-task's executed state without needing to compute the storage key manually

### Changed

* Bumped `app_badge_plus` dependency from `^1.2.8` to `^1.2.9`

## [7.20.0] - 2026-04-20

### Added

* **New `useSafeArea` option on `NavigationHubLayout.journey()`** - Controls whether journey content is wrapped in a `SafeArea`. Defaults to `true` (existing behavior). Set to `false` for edge-to-edge journey pages where backgrounds should extend under system UI (status bar, home indicator)

## [7.19.0] - 2026-04-12

### Changed (BREAKING)

* **`Connective` widget redesigned** - Flipped semantics from "show when connected" to "show when missing". Removed `onWifi`, `onMobile`, `onEthernet`, `onVpn`, `onBluetooth`, `onSatellite`, `onOther`, `onNone` parameters in favour of a single `noInternet` parameter that displays a fallback when the device has no internet (wifi, mobile, or ethernet). Migration: replace `onNone: widget` with `noInternet: widget`. Use `Connective.builder()` for any custom connectivity handling
* **Removed `showLoadingOnInit` and `loadingWidget`** from `Connective` - the initial connectivity check is near-instant, making a loading state unnecessary
* **`OfflineBanner` now checks for internet absence** (wifi/mobile/ethernet) rather than `NyConnectivityState.none`, correctly showing the banner when the device only has non-internet connections

### Added

* **New `NyConnectivity.hasInternet()` helper** - Checks specifically for wifi, mobile, or ethernet connectivity. Stricter than `isOnline()` which passes for any non-none result

### Fixed

* **`CollectionView.refreshData` state action** - Re-fetches data explicitly for both pullable and regular modes instead of relying on `reboot()`, resetting pagination, loading state, and footer state correctly

## [7.18.1] - 2026-04-11

### Fixed

* **CollectionView not updating when parent rebuilds with new data** - Sync data callbacks (e.g. `data: () => _filteredList`) were only read once due to `_syncDataInitialized` flag introduced in v7.16.0, breaking filtering/search patterns. Added `didUpdateWidget` override to reset the flag on parent rebuilds while preserving `stateActions` behavior

### Added

* **CollectionView test coverage** - Added 29 tests covering `CollectionItem` helpers, sync/async data, empty states, headers, spacing, transform/sort, separated/grid layouts, parent-driven data updates, and configuration options

## [7.18.0] - 2026-04-11

### Added

* **New `actingAsGuest()` test helper** - Semantic alias for `logout()` that reads better in test setup
* **New `expectApiCalledWith()` test helper** - Assert that an API endpoint was called with specific request data, checking both endpoint and request body via deep equality
* **New `expectWidgetCount()` test helper** - Assert that a widget of a given type appears exactly N times
* **New `expectTextVisible()` / `expectTextNotVisible()` test helpers** - Assert text presence or absence in the widget tree
* **New `expectVisible()` / `expectNotVisible()` test helpers** - Assert widget presence or absence using any Finder
* **New `assertOnRoute()` test helper** - Assert the current route matches a given route without implying navigation just occurred
* **New `navigateBack()` test helper** - Pop the current route and settle, simulating the back button
* **New `tapText()` test helper** - Find a widget by text, tap it, and settle in one call
* **New `fillField()` test helper** - Tap a form field, enter text, and settle in one call
* **New `scrollTo()` test helper** - Scroll until a widget is visible in the nearest Scrollable

## [7.17.0] - 2026-04-11

### Added

* **New `visit()` test helper** - Pump a route with full Nylo navigation support, setting up `MaterialApp` with the NyRouter's route generator, navigator key, and route history observer so that `routeTo` navigation works correctly in tests
* **New `assertNavigatedTo()` test helper** - Assert that the app navigated to a given route by checking `Nylo.getCurrentRouteName()` matches the expected route path
* **New `settle()` test helper** - A readable alias for `pumpAndSettle` that waits for all animations, frame callbacks, and pending UI updates to complete

## [7.16.0] - 2026-04-11

### Fixed

* **CollectionView `stateActions` not working with synchronous data** - State actions like `addItem`, `insertItem`, `removeFromIndex`, and `updateItemAtIndex` were being overwritten on every rebuild because `_buildRegularView` re-called the data callback. Now synchronous data is only fetched once and preserved across rebuilds
* **`NyPage` controller state name assignment** - Controller now receives the correct state name

### Added

* **New `InputField` state actions** - `focus()`, `unfocus()`, and `toggleObscure()` for programmatic control of text fields
* **New `LanguageSwitcher.stateActions()`** - `refresh()` and `setLanguage()` methods for programmatic language switching

### Changed

* Bumped `app_badge_plus` to `^1.2.8`
* Bumped `connectivity_plus` to `^7.1.1`

## [7.15.0] - 2026-04-06

### Added

* **Environment variable interpolation in `NyEnvRegistry`** - String env values now support `${VAR_NAME}` syntax to reference other env keys. For example, `APP_URL=https://${APP_DOMAIN}` will resolve by looking up `APP_DOMAIN`. Supports chained references, non-string value conversion, and circular reference protection

## [7.14.1] - 2026-04-03

### Fixed

* **`bottomToTop` and `topToBottom` page transitions animating the previous route** - Added `canTransitionFrom` override to `PageTransition` that returns `false` for `bottomToTop` and `topToBottom` transition types, preventing the outgoing page from sliding away during modal-style transitions

## [7.14.0] - 2026-04-02

### Added

* **`isDismissible` and `enableDrag` parameters for `NyBaseModal.show()`** - New optional parameters to control whether the modal can be dismissed by tapping the barrier (`isDismissible`, defaults to `true`) and whether the modal supports drag-to-dismiss gestures (`enableDrag`, defaults to `true`). Both are passed through to the underlying `showModalBottomSheet`

## [7.13.0] - 2026-03-31

### Added

* **Satellite connectivity support for `Connective` widget and `NyConnectivityState`** - Added `satellite` value to the `NyConnectivityState` enum with mapping from `ConnectivityResult.satellite`, and added `onSatellite` widget parameter to `Connective` for rendering satellite-specific UI
* **Wildcard `*` key for `StyledText.template` styles and onTap** - When no exact or pipe-delimited key matches a placeholder, the styles/onTap map now falls back to a `*` wildcard key, allowing a single style or tap handler to apply to all placeholders

### Changed

* Updated dependency constraint: `connectivity_plus` ^7.1.0

## [7.12.0] - 2026-03-29

### Added

* **`creationPath` support for Metro scaffolding commands** - Provider, route guard, form, and event scaffolding commands now support `creationPath` using `createPathForDartFile` and `createDirectoriesFromCreationPath` for consistent nested directory path handling
* **`setState` callback parameter for `NyFieldBuilder`** - The `NyFieldBuilder` typedef now includes a `setState` callback parameter. A `NyFieldBuilderLegacy` typedef is available for backward compatibility. `Field.builder` accepts both signatures

### Changed

* Updated dependency constraints: `flutter_timezone` ^5.0.2, `patrol` ^4.5.0

## [7.11.2] - 2026-03-12

### Fixed

* **Response data unavailable in `handleSuccess`/`handleFailure` callbacks** - When `skipMorph` was true (a callback was provided), `morphedData` was left null, so `nyResponse.data` was inaccessible inside the callback. The raw response data is now passed through to `morphedData` when the type matches, allowing callbacks to access `nyResponse.data`

## [7.11.1] - 2026-03-12

### Fixed

* **`toast-oops` calling wrong toast method** - The `toast-oops` state action was incorrectly calling `showToastInfo()` instead of `showToastOops()`, causing oops-style toasts to display as info-style toasts
* **`Field.password()` not respecting `viewable` parameter** - The `viewable` parameter was not being passed through to `FieldStyleTextField.password()`, so the password visibility toggle setting was ignored when constructing password fields

### Changed

* **`NyPage.initState()` state name resolution** - The state name for `NyStatefulWidget` is now resolved unconditionally in `initState()`, rather than only when `stateManaged` is true. The event bus subscription logic is now a single `stateManaged && allowStateUpdates` check with reduced nesting
* Updated dependency constraints: `flutter_local_notifications` ^21.0.0, `timezone` ^0.11.0, `patrol` ^4.3.0

## [7.11.0] - 2026-03-11

### Added

* **`action()` method on `StateActions`** - New convenience method to call `stateAction()` directly from any `StateActions` instance, accepting an action name and optional data parameter

### Fixed

* **Controller not initialized before `init()` in `NyPage` and `NyState`** - The controller is now eagerly constructed with the current `context` if it hasn't been initialized yet, and the widget's state name is propagated to the controller before use. This fixes issues where the controller was not ready during early lifecycle methods

## [7.10.0] - 2026-03-09

### Added

* **`enableInteractiveSelection` for `InputField` and `FieldStyleTextField`** - New parameter to control whether text selection handles and toolbar are shown. Available on `InputField`, `InputField.compact`, `InputField.password`, `InputField.email`, `InputField.fromFieldStyleText`, and `FieldStyleTextField`

### Fixed

* **`FieldStyleTextField.copyWith` losing existing values** - Parameters like `textCapitalization`, `maxLengthEnforcement`, `onAppPrivateCommand`, `inputFormatters`, `cursorWidth`, `dragStartBehavior`, and `clipBehavior` now correctly fall back to `this.xxx` instead of overriding with hardcoded defaults

## [7.9.1] - 2026-03-06

### Fixed

* **Form submit button not calling `onSubmit`** - Fixed `ButtonState` passing `NyFormData.stateName` (already prefixed with `form_`) to `NyFormWidget.submit()`, which added the prefix again resulting in `form_form_FormName`. Now correctly passes `NyFormData.name` so the state name resolves properly

## [7.9.0] - 2026-03-05

### Added

* **Data-aware toast notification styles** - Toast styles can now receive dynamic data at call time via a new `ToastStyleDataFactory` typedef. Register data-aware styles with `registerWithData()` or pass both static and data-aware factories to `registerAll()` and `addToastNotifications()`
* **`data` parameter for toast helpers** - Added optional `data` parameter to `showToastNotification()`, `NyBaseState.showToast()`, `NyBaseState.showToastCustom()`, `NyController.showToastCustom()`, and `StateAction.showToastCustom()` to pass custom key-value pairs to data-aware toast styles
* **`ToastNotificationRegistry.resolve()`** - New method that resolves a toast style by ID and passes data to data-aware factories, replacing direct `get()` calls internally
* **`enablePullDown` parameter for `CollectionView`** - Added `enablePullDown` option to all `CollectionView` constructors (`.list`, `.separated`, `.grid`, `.pullable`, `.pullableSeparated`, `.pullableGrid`) to control whether pull-to-refresh is enabled

### Changed

* **Renamed API pagination parameters** - `queryParamPage` renamed to `paramPage` and `queryParamPerPage`/`queryNamePerPage` renamed to `paramPerPage` in `nyApi()` and `api()` helpers for consistency
* **`NyFormWidget` state methods use `stateAction()`** - Refactored `stateSetValue()`, `stateSetOptions()`, `clearField()`, and `submit()` to use `stateAction()` instead of `updateState()` for cleaner form state management

## [7.8.1] - 2026-03-04

### Changed

* Updated dependency constraints: `dio` ^5.9.2, `skeletonizer` ^2.1.3, `error_stack` ^2.0.1, `app_badge_plus` ^1.2.7, `uuid` ^4.5.3, `characters` ^1.4.1, `ffi` ^2.2.0, `patrol` ^4.1.1

## [7.8.0] - 2026-03-03

### Added

* **`NavigationHubStateActions.refreshTab()`** - Refresh a specific tab by index, forcing it to rebuild with a new `UniqueKey`
* **`NavigationHubStateActions.refresh()`** - Refresh all tabs in the navigation hub, forcing them all to rebuild
* **`rootNavigator` parameter for `pop()`** - Added `rootNavigator` option to `NyBaseState.pop()`, `NyController.pop()`, `StateAction.pop()`, and `BuildContext.pop()` to support popping from the root navigator when using nested navigation

## [7.7.1] - 2026-03-02

### Fixed

* **`ArgumentsWrapper` JSON serialization crash** - Route arguments containing non-serializable objects (e.g. model instances, enums) would throw a `JsonUnsupportedObjectError` when Flutter's `NavigatorState` called `jsonEncode` during state restoration or post-navigation logging. A new `_safeEncode()` helper now recursively converts non-primitive values to safe representations before encoding
* **Missing `toJson()` on `ArgumentsWrapper`** - Added `toJson()` method required by Flutter's `NavigatorState` for JSON encoding route arguments

## [7.7.0] - 2026-03-01

### Added

* **`Field.builder` constructor** - New constructor that lets developers create custom form fields inline using a builder function, without needing to subclass `NyFieldStatefulWidget`. Includes `NyFormBuilder` widget and `FormBuilderStateActions` with `clear` and `setValue` support
* **`FormValidator.nullable()` method** - Mark a validator as nullable so that null or empty values automatically pass validation; non-empty values still have all rules applied
* **`LanguageSwitcherAnimationStyle`** - New configuration class for controlling animations on the `LanguageSwitcher` inline popup trigger and bottom modal list items, with preset factories: `none()`, `subtle()`, `bouncy()`, and `fadeIn()`
* **`useRootNavigator` parameter for `LanguageSwitcher.showBottomModal`** - Allows the bottom modal to be presented above all navigators when using nested navigation

### Fixed

* **`InputField` `autocorrect` property not forwarded** - The `autocorrect` parameter was accepted by the widget but never passed to the underlying `TextField`

### Changed

* Simplified `NyFormPicker` selected value layout from a `Stack` with `Positioned` widgets to a `Column`, improving readability and consistency
* `LanguageSwitcher` inline popup now supports trigger scale animation, popup content fade-in via `_PopupContentFade`, and configurable animation durations and curves for list item transitions

## [7.6.0] - 2026-02-26

### Added

* **`Backpack.read<T>()` Map deserialization** - When a value stored in the Backpack is a raw `Map<String, dynamic>` (e.g. from `syncKeys`), calling `read<T>()` with a typed parameter now automatically deserializes it into the corresponding model and caches the result for subsequent reads
* **Loading indicator for `LanguageSwitcher` list items** - Tapping a language in `LanguageSwitcher.showBottomModal` now displays a `CircularProgressIndicator` on the selected item while the language switch processes, providing clear visual feedback

### Fixed

* **`CollectionView` `findChildIndexCallback` renamed to `findItemIndexCallback`** - Updated the `ListView.separated` builder to use the renamed Flutter SDK parameter, fixing compatibility with recent Flutter versions
* **`LanguageSwitcher` modal not closing immediately on selection** - Moved `navigator.pop()` to execute before `storeLanguage` and `onLanguageChange` so the bottom sheet dismisses instantly rather than waiting for async operations to complete

### Changed

* Replaced `T.toString() != 'dynamic'` and `_isType<T, U>()` helper calls with direct `T != dynamic` / `T == Type` comparisons in `Backpack` and `NyStorage` for cleaner, more idiomatic type checking
* Changed `_LanguageListItem.onTap` type from `VoidCallback` to `Future<void> Function()` to support async tap handling with loading state

## [7.5.0] - 2026-02-21

### Added

* **`contentPadding` and `actionsPadding` for `NyBaseModal.show()` and `NyModalLayout`** - New optional padding parameters that allow fine-grained control over the modal's content area and actions section spacing

### Fixed

* **`FieldStyleTextField.password()` suffixIcon always rendered** - The password field style factory now conditionally sets the visibility toggle icon based on `passwordViewable`, returning `null` when disabled instead of always rendering a non-functional `IconButton`
* **`InputField` suffixIcon overriding password toggle** - Custom `suffixIcon` is now only applied when `passwordViewable` is not true, preventing it from replacing the password visibility toggle button

### Changed

* Removed hardcoded English default titles from toast notification methods (`showToastSorry`, `showToastWarning`, `showToastInfo`, `showToastDanger`, `showToastOops`, `showToastSuccess`, `showToastCustom`). The `title` parameter now passes through as-is, allowing the toast notification registry to handle default titles consistently with the i18n approach

## [7.4.0] - 2026-02-14

### Added

* **`onLanguageChange` callback for `LanguageSwitcher.showBottomModal`** - New optional callback parameter that fires when the user selects a different language, providing the selected language key

### Fixed

* **`LanguageSwitcher.showBottomModal` future completing immediately** - Added missing `return` before `showModalBottomSheet` so the method's future now correctly waits for the modal to close before completing

## [7.3.1] - 2026-02-14

### Fixed

* **App lifecycle not assigned in `Nylo.init()`** - The `appLifecycle` parameter was accepted but never assigned to `_appLifecycle`, causing `nylo.appLifecycleStates` to always return null. Now correctly assigns the value during initialization

### Changed

* Removed unused `_formCasts` field and related methods (`addFormCasts`, `getFormCasts`) from the `Nylo` class
* Removed unused `formCasts` parameter from `Nylo.configure()`
* Updated `flutter_local_notifications` constraint to `^20.1.0`
* Updated `timezone` constraint to `^0.10.0`

## [7.3.0] - 2026-02-14

### Added

* **Localization fallback locale support** - When a translation key is missing in the current locale, `NyLocalization` now automatically falls back to the default language before returning the raw key. Supports both top-level and nested (dot-notated) keys
* **`NyLocalization.setValuesForTesting()`** - New test helper method for directly setting translation values and fallback values in unit tests

### Fixed

* **Date formatting initialization** - Added `initializeDateFormatting()` call in `Nylo.init()` to ensure all locale-specific date format data is available, preventing failures when formatting dates in non-default locales
* **Modal keyboard overlap** - `NyBaseModal` now applies bottom padding matching `MediaQuery.viewInsets.bottom` when `isScrollControlled` is true, preventing the on-screen keyboard from covering modal content

## [7.2.0] - 2026-02-12

### Added

* **`FieldDefinition` class and `define()` helper** - Set both a value and options for form fields in `NyFormWidget.init`, enabling deferred option loading from APIs
* **`PickerListTileStyle`** - Style configuration for picker bottom sheet list tiles with `radio`, `checkmark`, and `custom` builder presets via `PickerListTileIndicator`
* **`FieldStylePicker` alignment properties** - Added `placeholderAlignment`, `selectedValueAlignment`, and `selectedValuePadding` for fine-grained picker layout control
* **`FieldStyleDateTimePicker` clear controls** - Added `canClear` and `clearIconData` properties to control date/time field clearing behavior
* **`FieldStyleSwitchBox` extended properties** - Added `activeTrackColor`, `inactiveThumbColor`, `inactiveTrackColor`, `thumbColor`, `trackColor`, `trackOutlineColor`, `thumbIcon`, `dragStartBehavior`, and thumb image properties
* **`InputField` suffixIcon support** - Added `suffixIcon` parameter across all `InputField` constructors and `copyWith`
* **`StyledText.template` key:text syntax** - New `{{key:text}}` placeholder syntax for localization-friendly styled text where the display text is separate from the style lookup key
* **`FormCollection.empty()` constructor** - New const constructor for empty form collections, useful as a default for fields with deferred options
* **`Field.datetime` / `Field.date` direct parameters** - Added `firstDate`, `lastDate`, `dateFormat`, and `initialPickerDateTime` directly on field constructors
* **`Field.picker` / `Field.radio` / `Field.chips` optional options** - The `options` parameter is no longer required; defaults to `FormCollection.empty()` for deferred loading via `define()`
* New `styled_text_test.dart` test suite for `StyledText.template` with key:text and pipe-key syntax

### Fixed

* **NavigationHub unselected label styling** - Now applies `unselectedLabelStyle` and `unselectedItemColor` to inactive tabs
* **NavigationHub activeIcon fallback** - Falls back to `page.value.icon` before text widget when no `activeIcon` is set
* **Form field state actions (picker, chips, radio)** - Changed `setValue` to `restoreValue` in clear/setValue actions to prevent redundant UI update cycles
* **`NyResponse.ifSuccessful` / `when` null safety** - Fixed type promotion with local variable for proper null-safety
* **`Field.currency` initial value** - Now uses `dummyData` as fallback for initial value when `value` is null
* **`InputField` format-on-init** - Initial text values now pass through input formatters so programmatic values (e.g. from `define()`) display formatted
* **`InputField` setValue with formatters** - The `setValue` state action now applies input formatters to the value

### Changed

* Added `WidgetsFlutterBinding.ensureInitialized()` to `Nylo.configure()` to ensure binding before configuration
* Added explicit return types and `dynamic` parameter types across multiple methods for lint compliance
* Removed global analyzer ignores for `non_constant_identifier_names` and `camel_case_types` from `analysis_options.yaml`; moved to targeted `ignore_for_file` comments
* Validation `errorResponses` now uses `whereType<FormValidationError>()` instead of `where().cast()`
* Updated test suite for Flutter Color API changes (`.r`/`.g`/`.b`/`.a`/`.toARGB32()`)
* Documentation comment fixes for escaped generic types in dartdoc

## [7.1.0] - 2026-02-10

### Added

* **Namespaced translation keys** - All hardcoded English strings in widgets now use namespaced translation keys for better i18n support. Keys added:
  * `nylo.page_not_found.title`, `nylo.page_not_found.message`, `nylo.page_not_found.go_back`
  * `nylo.collection_view.no_results`, `nylo.collection_view.pull_up`, `nylo.collection_view.failed`, `nylo.collection_view.release`
  * `nylo.offline_banner.message`
  * `nylo.form_picker.select`, `nylo.form_picker.clear`
  * `nylo.language_switcher.title`
  * `nylo.journey.of`, `nylo.journey.step`, `nylo.journey.back`, `nylo.journey.next`, `nylo.journey.finish`
  * `nylo.confirm_action.cancel`, `nylo.confirm_action.confirm`
* **NyBaseModal enhancements** - Added `useRootNavigator` and `modalBackgroundColor` parameters to `NyBaseModal.show()` and `NyModalLayout`
* **InputField multiline improvements** - Auto-sets `alignLabelWithHint` and `textAlignVertical` for multiline fields; passes through `prefixIconConstraints` from decoration
* Exported `CustomAnimationBuilder` from `flutter_styled_toast` via `ny_core.dart`

### Changed

* Event system parameter renamed from `params` to `data` across `NyListener`, `NyEventBus`, `NyEventCallbackListener`, and `NyEventExtension` for clarity
* `DioApiService.handleResponse` now conditionally skips data morphing when `handleSuccess` or `handleFailure` callbacks are provided, and properly returns callback results
* `DioApiService` caching logic fixed to avoid null reference when saving cached responses
* `NyBaseModal.show()` default for `useSafeArea` changed from `true` to `false`
* `JourneyContent` uses `Expanded` instead of `Flexible` for main content area
* Replaced `ny_metro.dart` imports with `collection` package in `InputField` and `LanguageSwitcher`
* Added `collection` package dependency (^1.19.1)

## [7.0.0] - 2026-02-06

### Breaking Changes

* **Complete library restructuring** - All modules have been reorganized from flat file layouts into `src/` subdirectories with barrel file exports. Import paths have changed across the entire library:
  * `lib/alerts/` files moved to `lib/alerts/src/` with barrel `ny_alerts.dart`
  * `lib/controllers/` files moved to `lib/controllers/src/` with barrel `ny_controllers.dart`
  * `lib/event_bus/` files moved to `lib/event_bus/src/` with barrel `ny_event_bus.dart`
  * `lib/events/` files moved to `lib/events/src/` with barrel `ny_events.dart`
  * `lib/helpers/` files moved to `lib/helpers/src/` with barrel `ny_helpers.dart`
  * `lib/local_notifications/` files moved to `lib/local_notifications/src/` with barrel `ny_local_notifications.dart`
  * `lib/local_storage/` files moved to `lib/local_storage/src/` with barrel `ny_local_storage.dart`
  * `lib/localization/` files moved to `lib/localization/src/` with barrel `ny_localization.dart`
  * `lib/metro/` files moved to `lib/metro/src/` with barrel `ny_metro.dart`
  * `lib/networking/` files moved to `lib/networking/src/` with barrel `ny_networking.dart`
  * `lib/providers/` files moved to `lib/providers/src/` with barrel `ny_providers.dart`
  * `lib/router/` files moved to `lib/router/src/` with barrel `ny_router.dart`
  * `lib/themes/` files moved to `lib/themes/src/` with barrel `ny_themes.dart`
  * `lib/widgets/` files moved to `lib/widgets/src/` with barrel `ny_widgets.dart`
  * `lib/dart_console/` reorganized with barrel `ny_dart_console.dart`
* **New unified entry point** - `lib/ny_core.dart` exports all modules in one import
* **Nylo.init() signature changed** - Now requires `env` parameter as `EnvGetter` type and accepts `BootConfig` for setup. The `setup` and `setupFinished` callbacks have been replaced by the `BootConfig` class pattern
* **NyEnvRegistry introduced** - Environment variables are now managed through `NyEnvRegistry.register(getter: Env.get)` instead of reading `.env` files directly
* **Theme system rewritten** - Replaced `theme_provider` package with new `NyThemeManager` singleton, `NyThemeProvider` widget, and `NyThemeStorage` for persistence. Theme registration now uses `nylo.addThemes()` with optional `initialThemeId` parameter
* **Removed `BaseColorStyles`** - Replaced by `ThemeColor` abstract class in `lib/themes/src/theme_color.dart`
* **Widget renames**:
  * `NyRichText` renamed to `StyledText` (with `StyledText.template()` constructor)
  * `NyTextField` renamed to `InputField`
  * `NyFutureBuilder` renamed to `FutureWidget`
  * `NyFader` renamed to `FadeOverlay` (with `.top()`, `.bottom()`, `.left()`, `.right()` constructors)
  * `NyPullToRefresh` and `NyListView` consolidated into `CollectionView` (with `CollectionItem` wrapper class)
  * `NyPullable` renamed to `Pullable`
  * `NyLanguageSwitcher` renamed to `LanguageSwitcher`
* **Removed `NyTextStyle`** - No longer part of the library
* **Removed `ValidationException`** - Validation exceptions moved to form-specific handling
* **Removed `NyLoginForm`** - Replaced by general `NyForm` capabilities
* **Removed `events.dart`** - Events now use dedicated `ny_events.dart` barrel with new architecture
* **Removed `router.dart`** - Router now uses dedicated `ny_router.dart` barrel
* **Removed `dart_console.dart`** - Dart console now uses dedicated `ny_dart_console.dart` barrel
* **Removed `validation/` directory** - Validation rules (`ny_validator.dart`, `rules.dart`, `validations.dart`) have been moved into the form system
* **Minimum Dart SDK raised to `^3.10.7`**
* **Minimum Flutter version raised to `>=3.24.0`**

### Added

* **Nylo Testing Framework** (`lib/testing/`) - A comprehensive testing framework with PHPUnit/Pest-like syntax:
  * `NyTest` - Main test orchestrator with `init()`, `actingAs()`, `travel()`, `travelForward()`, `travelBack()`, `freezeTime()`, `dump()`, `dd()` methods
  * `NyWidgetTest` - Widget testing utilities with `pumpNyWidget()` and `pumpNyWidgetSimple()` for easy widget testing
  * `NyTime` - Time manipulation for testing (freeze, advance, rewind)
  * `NyFactory` / `NyFaker` - Laravel-style model factories for generating test data
  * `NyMockApi` - API mocking with type-based handlers and URL pattern matching (supports `*` and `**` wildcards)
  * `NyMockChannels` - Platform channel mocking for tests
  * `NyMockRouteGuard` - Route guard mocking
  * `NyTestCache` - In-memory cache for tests
  * `NyStateTestHelpers` - State testing helpers
  * Pest-style test functions: `nyTest()`, `nyGroup()`, `nyWidgetTest()`, `nySetUp()`, `nyTearDown()`, `nySetUpAll()`, `nyTearDownAll()`, `nySkip()`, `nyFailing()`, `nyCi()`
  * Custom assertions: `expectAuthenticated()`, route assertions, backpack assertions, locale assertions
  * Automatic Google Fonts HTTP request disabling in tests
* **NyConnectivity** (`lib/helpers/src/ny_connectivity.dart`) - Network connectivity helper with `isOnline()`, `isOffline()`, `isWifi()`, `isMobile()`, `isEthernet()`, `isVpn()`, `isBluetooth()`, `stream()`, `whenOnline()`, `when()`, `connectionTypeString()`
* **Connective widget** (`lib/widgets/src/connective.dart`) - Reactive widget that rebuilds based on connectivity state. Includes `Connective.builder()`, `OfflineBanner` widget, and widget extensions `.connectiveOr()`, `.onlyOnline()`, `.onlyOffline()`
* **NyEnvRegistry** (`lib/helpers/src/ny_env.dart`) - New centralized environment variable management with `register()`, `get()`, `containsKey()`, `isInitialized`
* **BootConfig** (`lib/providers/src/providers.dart`) - New configuration class for bootstrapping Nylo applications with `setup` and `boot` lifecycle functions
* **ButtonAnimationStyle** (`lib/helpers/src/button_animation_style.dart`) - Composable button animation styles: `clickable` (Duolingo-style 3D press), `bounce`, `pulse`, `squeeze`, `jelly`, `shine`, `ripple`, `morph`, `shake`
* **ButtonSplashStyle** (`lib/helpers/src/button_splash_style.dart`) - Customizable button splash effects: `ripple`, `highlight`, `glow`, `ink`, `none`, `custom`
* **AnimatedButtonWrapper** widget (`lib/widgets/src/animated_button_wrapper.dart`)
* **NyBaseModal** (`lib/widgets/src/ny_base_modal.dart`) - Base class for creating modal bottom sheets with customizable layouts, headers, action rows/columns, close buttons, and drag handles
* **NyResponse** (`lib/networking/src/models/ny_response.dart`) - Enhanced API response class with `isSuccessful`, `isClientError`, `isServerError`, `isRedirect`, `isUnauthorized`, `isForbidden`, `isNotFound`, `isTimeout`, `isRateLimited`, `dataOrThrow()`, `dataOr()`, `ifSuccessful()`, `when()`, `errorMessage`
* **CachePolicy** (`lib/networking/src/models/cache_policy.dart`) - API request caching strategies: `networkOnly`, `cacheFirst`, `networkFirst`, `cacheOnly`, `staleWhileRevalidate`
* **NetworkLogger** (`lib/networking/src/interceptors/network_logger.dart`) - New Dio interceptor with log levels (verbose, minimal, none), color terminal output, structured JSON output, and UUID-based request ID tracking
* **HasApiService mixin** (`lib/helpers/src/mixins/api_service.dart`) - Mixin for classes that need typed API service access with `onApiSuccess()` and `onApiError()` callbacks
* **NyThemeManager** (`lib/themes/src/ny_theme_manager.dart`) - Singleton theme manager with reactive updates via `themeNotifier`, system theme following, theme change stream, typed color styles, multi-theme support with preferred themes
* **NyThemeProvider** (`lib/themes/src/ny_theme_provider.dart`) - Widget providing theme context with `AnimatedTheme` for smooth transitions
* **NyThemeStorage** (`lib/themes/src/ny_theme_storage.dart`) - Secure storage for theme persistence including preferred light/dark theme IDs and follow-system preference
* **openUrl() / canOpenUrl()** (`lib/helpers/src/ny_url.dart`) - URL launching helpers with `UrlLaunchModeType` enum (externalApplication, inAppWebView, inAppBrowserView, platformDefault)
* **FadeOverlay** widget - Replaces NyFader with directional constructors: `FadeOverlay.top()`, `.bottom()`, `.left()`, `.right()` and configurable `strength` parameter
* **CollectionItem** wrapper class - Provides `isFirst`, `isLast`, `isEven`, `isOdd`, `index`, `totalItems` helpers for list items in CollectionView
* **StyledText.template()** constructor - Template-based rich text with `{{placeholder}}` syntax and pipe-separated style groups
* **Storage exception hierarchy** (`lib/local_storage/src/storage_exceptions.dart`) - `StorageException`, `StorageSerializationException`, `StorageDeserializationException`, `StorageKeyNotFoundException`, `StorageTimeoutException`
* **Form field additions** - New `FormSlider` and `FormRangeSlider` form fields, new `FormTextField` field, new `FieldStyle` configuration class
* **Dart Console spinner** (`lib/dart_console/src/spinner.dart`) - New spinner component for CLI output
* **Nylo.configure()** method - Single-call configuration for all Nylo settings (loader, logo, themes, toastNotifications, modelDecoders, controllers, apiDecoders, events, formCasts, authKey, syncKeys, errorStack, localization, and more)
* **Nylo.getService() / Nylo.hasService()** - Service locator pattern for registered `Runnable` services
* **Nylo.wipeStorage()** - Renamed from `wipeAllStorageData()` with added `excludeKeys` parameter
* **Nylo.containsRoute()** (singular) - Convenience method alongside existing `containsRoutes()`
* **Nylo.user()** - Static method to get the authenticated user
* **Nylo.authKey()** - Static method to get the configured auth storage key
* **Nylo.isTestMode** flag - Static flag to indicate test mode, skipping timezone configuration and using in-memory cache
* **Service lifecycle support** in `Nylo.init()` - Services parameter accepting `List<FutureOr<Runnable>>` with three lifecycle phases: `onInit()`, `onReady()`, `onAppReady()`
* **useDevPanelLogging()** - Integration hooks for external dev panel logging with `onLog` and `onRouteChange` callbacks
* **NyApp** widget (`lib/widgets/src/ny_app.dart`) - New app-level widget
* **TextTr** widget (`lib/widgets/src/text_tr.dart`) - Text widget with built-in translation support
* **RouteMatcher** (`lib/router/src/route_matcher.dart`) - Dedicated route matching utility
* **RouterFunctions** (`lib/router/src/router_functions.dart`) - Extracted router utility functions
* **NyNavigator** (`lib/router/src/ny_navigator.dart`) - Extracted navigator class
* **BottomNavStyle** (`lib/widgets/src/navigation_hub/bottom_nav_style.dart`) - Navigation hub bottom nav styling
* Comprehensive test suite added across all modules (`test/alerts/`, `test/controllers/`, `test/core/`, `test/dart_console/`, `test/event_bus/`, `test/events/`, `test/helpers/`, `test/local_notifications/`, `test/local_storage/`, `test/localization/`, `test/metro/`, `test/networking/`, `test/providers/`, `test/router/`, `test/testing/`, `test/themes/`, `test/widgets/`)

### Changed

* **Nylo.init()** now accepts `env: EnvGetter` (required), `setup: BootConfig?`, `appLifecycle`, and `services` parameters
* **Toast notifications** now use a registry pattern with `ToastNotificationRegistry` and `ToastStyleFactory` - configure via `nylo.addToastNotifications()`
* **Local storage** split into focused modules: `StorageConfig`, `StorageManager`, `StorageUtils`, `StorageHelpers`, and `NyStorage`
* **Local notifications** restructured with dedicated configuration classes: `AndroidNotificationConfig`, `IOSNotificationConfig`, `LocalNotification`, `NotificationAttachment`, `NotificationException`
* **Events system** refactored into: `NyEvent` interface, `EventBus`, `EventSubscription`, event extensions, and `Listener`
* `NyLogger` now supports `onLog` callback for external logging integration
* `NyRouteHistoryObserver` now supports `onRouteChange` callback for external route tracking
* Theme persistence migrated from SharedPreferences to FlutterSecureStorage
* `NyLocalization` refactored with `NyLocalizationConfig` class for configuration
* Updated `service_runner` dependency
* Updated `flutter_local_notifications` to ^20.0.0
* Updated `connectivity_plus` to ^7.0.0
* Updated various other dependencies to latest versions
* `pubspec.yaml` repository URL updated to `7.x` branch
* `pubspec.yaml` SDK constraint updated to `^3.10.7`
* Added `patrol` as dev dependency for widget testing
* Updated logo/screenshot

### Removed

* Removed `theme_provider` package dependency - replaced by built-in `NyThemeManager`/`NyThemeProvider`
* Removed `pretty_dio_logger` package dependency - replaced by built-in `NetworkLogger` interceptor
* Removed `lib/validation/` directory (ny_validator.dart, rules.dart, validations.dart)
* Removed `lib/exceptions/validation_exception.dart`
* Removed `lib/forms/ny_login_form.dart`
* Removed `lib/helpers/ny_text_style.dart`
* Removed `lib/widgets/styles/ny_radio_tile_style.dart`
* Removed flat-file exports that have been replaced by barrel files (e.g., `lib/events/events.dart`, `lib/router/router.dart`, `lib/dart_console/dart_console.dart`, `lib/providers/providers.dart`, `lib/local_storage/local_storage.dart`, `lib/local_notifications/local_notifications.dart`, `lib/localization/app_localization.dart`, `lib/networking/ny_base_api_service.dart`)

## [6.35.0] - 2025-07-18

* Fix stateData in `NyState` to return the correct data type

## [6.34.0] - 2025-07-17

* Added `lifecycleActions` to `Nylo.init`. This will allow you to global handle your app's lifecycle.
* Add missing annotations
* Update pubspec.yaml

## [6.33.0] - 2025-07-14

* Added `lifecycleActions` to `NyPage`. This will allow you to handle lifecycle events in your pages.
* Update pubspec.yaml

## [6.32.0] - 2025-07-02

* Added `excludeKeys` to `NyStorage.deleteAll`. This will allow you to exclude certain keys from being deleted when calling `deleteAll`.
* Added `hasExecutedTaskOnce` in NyScheduler. This will allow you to check if a task has been executed.
* Update pubspec.yaml
 
## [6.31.0] - 2025-06-23

* Added `set` to NySession class. This will allow you to set a value in the session.
* Added `onFailure` parameter to isSuccessful method in `NyValidator`.
* Fix `getInitialRouteName` to return the correct initial route name when, `when` is used.

## [6.30.0] - 2025-06-23

* Added `PullableConfig` to pullable widget.
* Update pubspec.yaml

## [6.29.0] - 2025-06-20

* Added new `visibleWhen` extension to `Widget` class. This will allow you to show or hide a widget based on a condition.
* Added `onPop` to the `pushTo` method. This will allow you to receive a callback when the page is popped.
* Added `removeFromIndex` to NyPullToRefresh. This will allow you to remove an item from the list at a specific index.
* Bug fix for `NyTextField` onChanged method.
* Fix analysis_options.yaml
* Update pubspec.yaml

## [6.28.5] - 2025-05-23

* Fix: `getEnv` helper to return an empty string if a variable is set like this `APP_WEBSITE=""`
* Add Dart Console to project
* Update pubspec.yaml

## [6.28.4] - 2025-05-13

* Update pubspec.yaml 

## [6.28.3] - 2025-05-08

* Fix: `Field.date` not using the correct display format

## [6.28.2] - 2025-05-02

* Add: export 'form_chips and form_radio' to ny_widgets.dart
* Add: `prefixIcon` to Field.password

## [6.28.1] - 2025-04-30

* Fix: `_whenStateAction` method in `NyState`

## [6.28.0] - 2025-04-24

* Added: `nylo.broadcastEvents()`to broadcast events to all listeners.
* Added: `listenOn` to listen to events in your app. E.g. `listenOn<MyEvent>((event) {  });`
* Added: `listen` helper in NyPage and NyState to listen to events in your app. E.g. `listen<MyEvent>((event) {  });`
* Updated: `event` helper to support new `broadcast` parameter. E.g. `event<MyEvent>(data: {...}, broadcast: true);`

## [6.27.0] - 2025-04-19

* Small breaking change to `stateActions`: 
  * Was: `Map<String, Function()> get stateActions`
  * Now: `Map<String, Function> get stateActions`
* Added: `JourneyProgressStyle? progressStyle;` to journey widget
* Added: `JourneyButtonStyle? buttonStyle;` to journey widget
* Added: `backgroundGradient` to bottomNav, topNav and journey widget
* Updated: `stateAction` to support new `data` parameter
* New progress styles added to `JourneyProgressStyle` - `linear`, `dots`, `numbered`, `segments`, `circular`, `timeline`, `custom`
* New `JourneyButtonStyle` added to `JourneyState` - `default`, `primary`, `secondary`, `tertiary`
* New `JourneyButtonStyle` added to `JourneyState` - `standard`, `minimal`, `outlined`, `contained`, `custom`

## [6.26.0] - 2025-04-16

* Added: `JourneyState` class to help manage `NavigationHubLayout.journey`
* Added: `JourneyHelper` class to help manage JourneyState's
* Added: `makeJourneyWidget` method to `MetroService` class
* Added: `parentOption` to constants
* Added: `syncToStorage` method to NySession class. This will sync the session data to storage
* Added: `syncFromStorage` method to NySession class. This will sync the session data from storage

## [6.25.1] - 2025-04-09

* Fix `NyStorage.read` method

## [6.25.0] - 2025-04-08

* Added: `makeCommand` to MetroService class. This will allow you to create a custom command in your project.
* Added: `addPackages` method to MetroService
* Added: `dev` parameter to `addPackages` and `addPackage` methods
* Added: `withQueryParams` to RouteView class
* Added: `hasQueryParameter(String key)` to NyState class. This will allow you to check if a query parameter exists in the current route.
* Update: `runProcess` to connect all streams to the process

## [6.24.0] - 2025-04-02

* Merge PR contribution from [voytech-net](https://github.com/voytech-net) #37 

## [6.23.0] - 2025-04-01

* Added: `toTimestamp()` helper for `DateTime` to convert to a timestamp
* Tidy: `NyTextField` class
* Fix: `NyPage` stateName if not given correct closure name
 
## [6.22.1] - 2025-03-31

* Fix: `Auth.authenticate` method not setting the correct object data for the `Backpack` class

## [6.22.0] - 2025-03-27

* Update: `session` helper to support 'items'. E.g. `session('onboarding', {"first_name": "john"})`, now session will contain `{"first_name": "john"}`
* Update: `session` helper 'data' method to support `data([String? key])` to get the session data. E.g. `session('onboarding').data('first_name')`
* Fix: Cannot add new events after calling close in NyForm [231](https://github.com/nylo-core/nylo/issues/231)
* Update pubspec.yaml

## [6.21.0] - 2025-03-21

* Small fix for `BadgeTab`
* Refactor imports to not include `package:nylo_support`
* New PageTransitionTypes: scale, rotate, size, rightToLeftWithFade, leftToRightWithFade, leftToRightJoined, rightToLeftJoined, topToBottomJoined, bottomToTopJoined, leftToRightPop, rightToLeftPop, topToBottomPop, bottomToTopPop, sharedAxisHorizontal, sharedAxisVertical, sharedAxisScale
* New `TransitionType` added for route transitions. E.g. `routeTo(HomePage.path, transitionType: TransitionType.fade())`
* Ability to `setBadgeNumber` of app icon
* Update pubspec.yaml

## [6.20.1] - 2025-02-28

* Add `ny_future_builder.dart` to `ny_widgets` library

## [6.20.0] - 2025-02-27

* Added `label` to Forms. E.g. `Field.email('Email', label: 'Email Address')`
* Added `Radio` to Forms. E.g. `Field.radio("Favourite Color", options: ["Red", "Blue", "Green"])`
* Added `Widget` to Forms. E.g. `Field.widget(child: MyWidget())`
* Add `submitButton` to `NyFormData` Read more [here](https://nylo.dev/docs/6.x/forms#submit-button)
* Add ny_networking.dart, ny_router.dart, ny_alerts.dart, ny_helpers.dart to make it easier to import the different parts of the library
* Update sleep method to support micro seconds. E.g. `sleep(0, 500)` will sleep for 500 microseconds
* Small bug fix for `NavigationTab.alerts`
* Merge PR from [israelins85](https://github.com/nylo-core/support/pull/35)
* Update pubspec.yaml

## [6.19.4] - 2025-02-26

* Update pubspec.yaml

## [6.19.3] - 2025-02-23

* Fix issue when resetting the `NyPullToRefresh` widget
* Added new `stateAction()` helper to allow you to send state actions to the `NyState` or `NyPage` class
* New `whenStateAction(Map<String, Function()> actions)` method added to `NyState` and `NyPage` classes to handle state actions
  * E.g. `whenStateAction({"showDialog": () => showDialog()})`
* New `Map<String, Function()> get stateActions => {}` getter added to `NyState` and `NyPage` classes to handle state actions
  * E.g. `Map<String, Function()> get stateActions => {"showDialog": () => showDialog()};` 
* Update pubspec.yaml

## [6.19.2] - 2025-02-10

* Fix issue with Forms setting dummyData even if app env is not dev
* Update pubspec.yaml

## [6.19.1] - 2025-02-05

* Update pubspec.yaml

## [6.19.0] - 2025-02-04

* Forms - Ability to set fields as `readOnly`
  * Fix issue "stream has already been listened to" #215 
* Fixes for NavigationHub
* Small refactor to `Pullable` widget
* Update pubspec.yaml

## [6.18.0] - 2025-02-02

* Add new `NavigationTab.alert` widget for supporting alerts in the NavigationTab
* New extension `toBool` and `tryParseBool` added to `String` class
* New StateActions added to `NavigationHubStateActions`
  * `alertEnableTab` - Enable the alert for a specific tab
  * `alertDisableTab` - Disable the alert for a specific tab
* Update pubspec.yaml

## [6.17.1] - 2025-01-29

* Fix small issue with `NavigationHub` not using the correct `icon` when active
* Update pubspec.yaml

## [6.17.0] - 2025-01-26

* Added comprehensive DateTime manipulation methods:
  * Year operations: `addYears()` and `subtractYears()`
  * Month operations: `addMonths()` and `subtractMonths()`
  * Day operations: `addDays()` and `subtractDays()`
  * Hour operations: `addHours()` and `subtractHours()`
  * Minute operations: `addMinutes()` and `subtractMinutes()`
  * Second operations: `addSeconds()` and `subtractSeconds()`
* Update NavigationHub to support the following:
  * Set a default current tab index: Override `currentIndex` in your `NavigationHub` class
  * New `bottomNavBuilder` method to build the bottom navigation bar
* DateTime extension: 
  * Allow `toDateString` to accept a `String` format
  * Add `toDateStringUK` to format the date in UK format
  * Add `toDateStringUS` to format the date in US format
* New `localAsset` method added to `AssetImage`
* Update pubspec.yaml

## [6.16.1] - 2025-01-16

* Small change to `getPublicAsset` to remove first slash if it exists

## [6.16.0] - 2025-01-16

* Add `Field.capitalizeSentences` and `Field.capitalizeWords`

## [6.15.0] - 2025-01-12

* Make `updatePageState` public
* Ensure `handleSuccess` handles responses within the correct status code range. Fixes [207](https://github.com/nylo-core/nylo/issues/207)
* Fix `header` parameter in NyPullToRefresh and NyListView
* Small fix for NyForm
* Improvements to NavigationHub to support Text tabs and Icons
* Updates to `NavigationTab` to support updating the Page, Title, Icon, Background Color and Tooltip
* Update pubspec.yaml

## [6.14.4] - 2025-01-06

* Fix issue with `NyState`

## [6.14.3] - 2025-01-04

* Update pubspec.yaml

## [6.14.2] - 2025-01-04

* Fix updateState method when using NyPage.path
* Small fix for route guards when using redirect
* Make `updatePageState` private
* Update pubspec.yaml

## [6.14.1] - 2024-12-31

* Small fix for `NyLanguageSwitcher` to support dark mode

## [6.14.0] - 2024-12-31

* Update copyright year
* New `currentTabIndex` method added to `NavigationHubStateActions` to set the current tab index

## [6.13.1] - 2024-12-29

* Fix form.dart

## [6.13.0] - 2024-12-29

* Fix validation max and min rules
* New `init` method added to Forms
* Small refactor to `NyForm` class
* Update loadingStyle `render` method

## [6.12.2] - 2024-12-22

* Fix stateName in NyState
* Slight refactor to `NyBaseState`

## [6.12.1] - 2024-12-19

* Fix `useLocalNotifications` in `Nylo` class
* Add `kIsWeb` check to `clearBadgeNumber`
* Update `date_field` to ^6.0.0

## [6.12.0] - 2024-12-18

* Add `headerSpacing` and `footerSpacing` to `NyForm`

## [6.11.0] - 2024-12-18

* Fix stops in `NyFader`
* Merge PR from [ruwiss](https://github.com/nylo-core/support/pull/32)

## [6.10.0] - 2024-12-16

* New `NyTextStyle` class
* New `NyColor` class
* Update form picker, form chips and checkbox to support light and dark colors better
* New `NyColor.resolveColor` method
* Remove `Nylo.package` method
* New `getAuthKey()` method

## [6.9.1] - 2024-12-13

* Update `delete` request to support optional parameters
 
## [6.9.0] - 2024-12-12

* Add `LoadingStyle` to helpers/loading_style.dart
* New `loadingStyle: loadingStyle` parameter added to `ButtonState` class
* Fix https://github.com/nylo-core/nylo/discussions/187

## [6.8.1] - 2024-12-08

* Fix `saveRemember` and `saveForever` in NyCache
* Update pubspec.yaml

## [6.8.0] - 2024-12-06

* New `Field.switchBox` added to `NyForm` to create a switch box field
* Localization support for picker and datetime fields
* `currency.toLowerCase()` in Field.currency()
* Update pubspec.yaml

## [6.7.1] - 2024-11-29

* Fix BadgeTab

## [6.7.0] - 2024-11-27

* Add `NyLocaleHelper`
* New `Nylo.package` helper for initializing packages
* Fix `NyStoreage.read` helper

## [6.6.0] - 2024-11-25

* New `nyPageName` extension helper added to `RouteView`
* Update `StateAction` to support `RouteView` paths

## [6.5.0] - 2024-11-23

* Dark mode support for Form fields: picker, date picker, checkbox and chips
* New helper `color({light, dark})` to get the color based on the theme
* New helper `whenTheme({light, dark})` to handle widgets based on the theme
* Add `NyThemeType` to BaseThemeConfig. This will allow you to set if a theme is light or dark
* Contribution from [stensonb](https://github.com/stensonb) to update the documentation for the sleep method
* Update pubspec.yaml

## [6.4.1] - 2024-11-22

* Update pubspec.yaml

## [6.4.0] - 2024-11-15

* New `initDio(Dio dio)` method added to `DioApiService`

## [6.3.0] - 2024-11-13

* Update `updateState` to support RouteView paths
* Allow `NyPage` to support stateManaged methods using `bool get stateManaged => true;`
* Update pubspec.yaml
 
## [6.2.0] - 2024-11-10

* Override `build` in NyPage to support loading using a Scaffold
* Rename `Session` to `NySession`
* Fix typo with skeletonizer
* Update pubspec.yaml

## [6.1.1] - 2024-11-08

* Update local push notifications
 
## [6.1.0] - 2024-11-04

* Add local push notifications

## [6.0.0] - 2024-11-02

* New version of Nylo - read more about the changes [here](https://nylo.dev/)

## [5.82.0] - 2024-07-18

* New `create` method added to `NyFormData` class. This will allow you to create the form from the instance.
* Add `FormStyle` to NyForm. This will allow you to set a global style for the form. It currently only supports `TextField` and `NyFormCheckbox` widgets.
* Ability to create custom validation rules in `NyForm`'s
* Added `refreshState` to `NyForm` class. This will refresh the state of the form.
* Added new typedefs `FormStyleTextField` and `FormStyleCheckbox` for handling custom styles in `NyForm`
* Added `clear` method to `NyForm` class. This will clear the form.
* Added `clearField` method to `NyForm` class. This will clear a specific field in the form.
* Update `setField` and `setData` methods in `NyForm` class. This will now update the state of the form after setting the field.
* Small refactor to the `NyTextField` class
* Refactor `NyFormCheckbox` class to support global styles
* `FormStyle` added to Nylo class
* Update pubspec.yaml

## [5.81.2] - 2024-07-09

* Update default toast widget text style

## [5.81.1] - 2024-07-09

* Remove default validation rule from `NyLoginForm`

## [5.81.0] - 2024-07-08

* Refactor `FormValidator` class.
  * To set a validation rule, you must now use `FormValidator.rule("email")` instead of `FormValidator("email")`
  * You can now join multiple validation rules. E.g. `FormValidator().minLength(5).uppercase()` will check if the value is at least 5 characters long and has an uppercase letter.
* Fix autofocus on `Field`'s in `NyForm`

## [5.80.0] - 2024-07-07

* Ability to create forms using slate packages

## [5.79.1] - 2024-07-06

* Fix slight issue with NyForm when handling validation rules
* Update `validate` helper in NyState to skip null values

## [5.79.0] - 2024-07-06

* Add new Forms
  * `NyFormCheckbox` - This will create a checkbox form field
  * `NyFormDateTimePicker` - This will create a date time picker form field
* Refactor `NyFormData` class
* pubspec.yaml dependency updates

## [5.78.1] - 2024-07-05

* Fix `deleteAll()` method in Backpack to not remove the `nylo` key

## [5.78.0] - 2024-07-03

* Remove `deepLink` required parameter for deep linking

## [5.77.0] - 2024-07-02

* New `NyForm` widget! Designed to help you create forms easier in your app.
* Fix password_v1 & password_v2 validation rule not working in all cases
* Update NyTextField to support different types of text fields
* Add `makeForm` to `MetroService` class to create a form
* Update `EmailRule`, `URLRule` to support `null` values
* Rename `PhoneNumberUsaRule` to `PhoneNumberUsRule`
* Update `textFieldMessage` on some validation rules
* Small refactor of `NyTextField` widget. The `copyWith` contains new parameters.
  * New `passwordViewable` parameter added to `NyTextField` widget
  * New `validateOnFocusChange` parameter added to `NyTextField` widget
* Update `NyState` to check when post frame is complete for a better user experience
* New `NyFormPicker` Widget added to the library - This will create a bottom modal with a picker. It can be used in NyForm's and as a standalone widget.
* New `NyForm.login` method added to `NyForm` class - This will create a login form
* Ability to add custom form casts to `NyForm` class via Nylo. E.g. `Nylo.addFormCasts({"my_cast": (value) => value.toString()});`
* Update docs
* Update pubspec.yaml

## [5.76.0] - 2024-06-16

* Add support for the `child` parameter in NyStatefulWidget to be a Function that returns a State.
* Update pubspec.yaml

## [5.75.3] - 2024-06-14

* Add await to `ErrorStack.init`

## [5.75.2] - 2024-06-14

* Update Error Stack to use `ErrorStackLogLevel.verbose` (default)
* Update pubspec.yaml

## [5.75.1] - 2024-06-14

* Update pubspec.yaml

## [5.75.0] - 2024-06-13

* Add new extensions `labelSmall`, `labelMedium` and `labelLarge` to `Text` widget

## [5.74.0] - 2024-06-12

* Small refactor to `NyRichText` widget
* Add `_errorStackErrorWidget` to `Nylo` class
* Update pubspec.yaml

## [5.73.1] - 2024-06-11

* Fix `MetroService` not properly suffixing the file names

## [5.73.0] - 2024-06-11

* Added `StorageConfig` class to the library. This will allow you to set the storage configuration for your app.
``` dart
StorageConfig.init(
   androidOptions: AndroidOptions(
      resetOnError: true,
      encryptedSharedPreferences: false
   )
);
```
* Set `NyRichText` style color to `Colors.black` by default

## [5.72.1] - 2024-06-11

* Update pubspec.yaml

## [5.72.0] - 2024-06-08

* Added `loadJson` method to helpers to load a json file

## [5.71.0] - 2024-06-06

* Added `containsRoutes` method to `Nylo` class. Now you can check if a route exists in your app. E.g. `Nylo.containsRoutes(["/home", "/settings"])`
* Fix `MetroService` duplicating slate file names

## [5.70.0] - 2024-06-05

* Update `NotEmptyRule` Validation rules to include `null`, `Map` and `List` types
* Update pubspec.yaml

## [5.69.5] - 2024-05-22

* Update pubspec.yaml

## [5.69.4] - 2024-05-17

* Update pubspec.yaml

## [5.69.3] - 2024-05-14

* Update pubspec.yaml

## [5.69.2] - 2024-05-12

* Update pubspec.yaml

## [5.69.1] - 2024-05-12

* Downgrade `flutter_secure_storage` to 9.0.0

## [5.69.0] - 2024-05-11

* Fix `NyState` not receiving state updates
* New `stateReset` method added to `NyListView` and `NyPullToRefresh`
* Add `StateAction.setState` method
* Update `flutter_secure_storage`
* Update pubspec.yaml

## [5.68.1] - 2024-05-05

* Update pubspec.yaml

## [5.68.0] - 2024-05-01

* Add `ErrorStack` to the library
* New `useErrorStack` helper added to Nylo. This will enable [ErrorStack](https://github.com/nylo-core/error-stack) in your application.
* Update pubspec.yaml

## [5.67.1] - 2024-04-29

* Update pubspec.yaml

## [5.67.0] - 2024-04-28

* Update `confirmAction` method in `NyState` to support more options

## [5.66.0] - 2024-04-25

* Add `updateRouteStack` to Nylo. This method will update the route stack with a new routes.
``` dart
  Nylo.updateRouteStack([
    HomePage.path,
    SettingPage.path
    ], dataForRoute: {
    SettingPage.path: {"name": "John Doe"}
    });
```
* Add `nylo.onDeepLink` to listen for deep link events in your app.
``` dart
  nylo.onDeepLink((String route, dynamic data) {
    print(data);
  });
```

## [5.65.2] - 2024-04-25

* Update `NyState` to check that `data` is of Type Map before calling `data[key]`

## [5.65.1] - 2024-04-20

* Fix `web` builds - https://github.com/nylo-core/nylo/discussions/122

## [5.65.0] - 2024-04-20

* Update `NyPullToRefresh` validate that the `data` is a List
* Update `NyListView` validate that the `data` is a List

## [5.64.0] - 2024-04-17

* Add the ability to set a custom transition to a `route.group` e.g. `router.group(() => {'transition': PageTransitionType.fade}, (router) { ... })`
* Add the ability to set a transition_settings to a `route.group` e.g. `router.group(() => {'transition_settings': PageTransitionSettings(duration: Duration(milliseconds: 500)}, (router) { ... })`
* Update `_getPageTransitionIsIos` to detect if the platform is iOS to use the CupertinoPageRoute for the transition
* Small refactor to `_getPageTransition.*` methods in router.dart
* Update pubspec.yaml

## [5.63.0] - 2024-04-08

* New `NyAction` class added to the library
  * `limitPerDay` method added to `NyAction` class - This will limit the number of times an action can be performed in a day.
  * `authorized` method added to `NyAction` class - This will check if the user is authorized to perform an action.

## [5.62.0] - 2024-04-01

* Add extra parameters to `ListView` for `NyListView.grid`

## [5.61.0] - 2024-03-29

* Added `updateCollectionWhere` to `NyStorage` class

## [5.60.1] - 2024-03-28

* Update pubspec.yaml

## [5.60.0] - 2024-03-26

* Added `footerLoadingIcon` to `NyPullToRefresh` widget

## [5.59.0] - 2024-03-26

* Remove `initializeDateFormatting` call in Nylo and app_localization.dart
* Update `_loggerPrint` not to print `Exception` if the message is empty
* Update `NyPullToRefresh`
* Update pubspec.yaml

## [5.58.0] - 2024-03-24

* Refactor app_localization.dart file. Breaking changes to the way you set up your app localization.
  * Removed `languagesList` parameter
  * Removed `valuesAsMap` parameter

## [5.57.0] - 2024-03-21

* Update `NyListView` to use default state management
* Added `router.add` so you can create routes easier
* Change `NyApiService` to use getter on `interceptors`
* Fix `MetroService` not automatically adding routes to router
* Update pubspec.yaml

## [5.56.1] - 2024-03-18

* Remove `Equatable` from `Model` class

## [5.56.0] - 2024-03-18

* Add `Equatable` to `Model` class
* Fix `modelDecoders` on NyStorage.addToCollection

## [5.55.0] - 2024-03-17

* Added `sort` method to `NyPullToRefresh` widget
* Added `sort` method to `NyListView` widget
* New parameter `modelDecoders` on `NyStorage.read` to define the model decoders when reading from storage
* New parameter `modelDecoders` on `NyStorage.readCollection` to define the model decoders when reading from storage
* New parameter `modelDecoders` on `dataToModel` to define the model decoders when reading from storage
* Remove `async` from `addModelDecoders` method

## [5.54.0] - 2024-03-10

* Added `router.group` method

## [5.53.0] - 2024-03-07

* Added `Future<void> wipeAllStorageData()` to `Nylo` class. Usage `Nylo.wipeAllStorageData()`
* Added `scheduleOnceAfterDate(String name, Function() callback, {required DateTime date})` to `Nylo` class. Usage `Nylo.scheduleOnceAfterDate('my_task', () => print('Hello'), date: DateTime.now().add(Duration(days: 1)))`
* Added `scheduleOnceDaily(String name, Function() callback, {DateTime? endAt})` to `Nylo` class. Usage `Nylo.scheduleDaily('my_task', () => print('Hello'), endAt: DateTime.now().add(Duration(days: 2)))`
* Added `scheduleOnce(String name, Function() callback)` to `Nylo` class. Usage `Nylo.scheduleOnce('my_task', () => print('Run once'))`
* Added `Future<DateTime?> appFirstLaunchDate()` to `Nylo` class. Usage `DateTime? dateTime = Nylo.appFirstLaunchDate()`
* Added `Future<int> appTotalDaysSinceFirstLaunch()` to `Nylo` class. Usage `int days = Nylo.appTotalDaysSinceFirstLaunch()`
* Added `Future<int?> appLaunchCount()` to `Nylo` class. Usage `int? count = Nylo.appLaunchCount()`
* Added `Future<void> appLaunched()` to `Nylo` class. Usage `Nylo.appLaunched()`
* Added `isSameDay(DateTime date)` to DateTime extension
* Added new `NyAppUsage` class to the library
* Added `monitorAppUsage()` to `Nylo` class. Usage `Nylo.monitorAppUsage()` - This will start monitoring the app usage like the first launch date, total days since first launch, launch count and more.
* Added `showDateTimeInLogs()` to optional show the date and time in logs
* Updated log method to add a ":" in-between log messages
* Fix `withGap` extension for `Column` widgets

## [5.52.0] - 2024-03-05

* Add new `toggleValue` method for `List`'s. This will toggle a value in a list. E.g. `myList.toggleValue(10);`

## [5.51.0] - 2024-03-03

* Add new `toSkeleton()` extension for `Widget`'s
* New `NyScheduler` class added to the library

## [5.50.0] - 2024-02-28

* Add new `NyRichText` widget

## [5.49.1] - 2024-02-28

* Remove debug print statement

## [5.49.0] - 2024-02-26

* New method `setSendTimeout` added to NyApiService
* New method `setReceiveTimeout` added to NyApiService
* New method `setConnectTimeout` added to NyApiService
* New method `setMethod` added to NyApiService
* New method `setContentType` added to NyApiService

## [5.48.1] - 2024-02-24

* Fix `NyTextField` to use `validationRules`
* Update `Dio` to 5.4.1

## [5.48.0] - 2024-02-16

* Add `toTimeAgoString` extension to DateTime
* Fix `onLanguageChange` method in `NyLanguageSwitcher`

## [5.47.0] - 2024-02-14

* Add `deleteFromCollectionWhere` for NyStorage. E.g. `NyStorage.deleteFromCollectionWhere((value) => value == 1, key: "myKey");`

## [5.46.0] - 2024-02-14

* Add `defaultValue` on the `match` function

## [5.45.0] - 2024-02-12

* New `StateAction` class for handling state actions

## [5.44.0] - 2024-02-08

* Add `NyTextField.emailAddress()` widget - This will create an email address text field
* Add `NyTextField.password()` widget - This will create a password text field
* Ability to set `passwordVisible` on `NyTextField` widget
* Add `NyTextField.compact()` widget - This will create a compact text field
* Add `password_v1` validation rule for checking if a password is valid
* Add `password_v2` validation rule for checking if a password is valid

## [5.43.1] - 2024-02-07

* Fix `NyListView.grid` Widget

## [5.43.0] - 2024-02-07

* Ability to set a Grid view in `NyListView` e.g. `NyListView.grid()`
* Ability to set a Grid view in `NyPullToRefresh` e.g. `NyPullToRefresh.grid()`
* Change `getRouteHistory` to return a `list` of the route history
* Change `getCurrentRouteArguments` to return a `map` of the current route arguments
* Change `getPreviousRouteArguments` to return a `map` of the previous route arguments
* Add `flutter_staggered_grid_view` to pubspec.yaml

## [5.42.1] - 2024-02-04

* Fix `_initLanguage` method in `app_localization.dart`

## [5.42.0] - 2024-02-04

* Add `NyLanguageSwitcher` widget
* Add check in app_localization.dart to see if an existing language is set

## [5.41.0] - 2024-02-02

* New `beforeRefresh` method added to NyPullToRefresh widget
* New `afterRefresh(dynamic data)` method added to NyListView widget

## [5.40.1] - 2024-02-02

* Update pubspec.yaml

## [5.40.0] - 2024-02-01

* Add `isMorning` extension to DateTime
* Add `isAfternoon` extension to DateTime
* Add `isEvening` extension to DateTime
* Add `isNight` extension to DateTime
* Update pubspec.yaml

## [5.39.0] - 2024-01-29

* Add new `updateCollectionByIndex` method in `NyStorage` class
* Add new `readJson` method in `NyStorage` class
* Add new `storeJson` method in `NyStorage` class

## [5.38.1] - 2024-01-28

* Change `sleep` to use seconds instead of milliseconds
* Rename `toJson` to `parseJson` on String extension

## [5.38.0] - 2024-01-28

* New `showInitialLoader` property added to `NyState` class

## [5.37.0] - 2024-01-27

* Add new `toDateTime` extension for Strings
* Update pubspec.yaml

## [5.36.0] - 2024-01-26

* Add new `toJson` extension for Strings
* Add `useSkeletonizer` to `NyPullToRefresh` widget
* Add `useSkeletonizer` to `NyListView` widget
* Add `useSkeletonizer` to NyFutureBuilder widget
* Update pubspec.yaml

## [5.35.1] - 2024-01-24

* Small refactor to `NyRouteGuard` class

## [5.35.0] - 2024-01-23

* Add new `sleep` helper
* Add `connectionTimeout` to network helper
* Add `receiveTimeout` to network helper
* Add `sendTimeout` to network helper
* New parameter `baseOptions` added to `NyApiService` constructor

## [5.34.1] - 2024-01-23

* Set `Intl.defaultLocale` in Nylo class

## [5.34.0] - 2024-01-22

* Add `setRetryIf` to DioApiService
* Add `retryIf` to `api` helper

## [5.33.0] - 2024-01-21

* Update `build` method in `NyState` to Skeletonize the `loading(BuildContext context)` widget

## [5.32.0] - 2024-01-17

* Add `queryParameters` to `routeTo` helper
* Add `queryParameters` to `NyState` helper
* Add `queryParameters` to `NyRequest` class
* Add `queryParameters` to `onTapRoute` helper
* Add `bottomNavFlag` to Strings

## [5.31.0] - 2024-01-15

* You can now set an API service as a singleton in your project.
* Add `setRetry` to `api` helper
* Add `setRetryDelay` to `api` helper
* Add `setShouldSetAuthHeaders` to `api` helper
* Change `immortal` to `singleton` in `NyController`
* Add new validation helpers:
* date_age_is_younger - usage e.g. `date_age_is_younger:18` - This will check if the date is younger than the given age.
* date_age_is_older - usage e.g. `date_age_is_older:30` - This will check if the date is older than the given age.
* date_in_past - usage e.g. `date_in_past` - This will check if the date is in the past.
* date_in_future - usage e.g. `date_in_future` - This will check if the date is in the future.
* Refactor `apiDecoders` and `apiControllers` in `Nylo` class to support singletons.
* Tweaks to `MetroService` to support singletons.
* Add `skeletonizer` package to pubspec.yaml
* New `view(BuildContext context)` method added to `NyState` class - This can be used to create the view for your widget.
* New `loading(BuildContext context)` method added to `NyState` class - This can be used to create the loading widget for your widget.
* Update `max` and `min` validation rules to now validate Strings, Numbers, Lists and Maps.
* Added more docs to NyApiService
* `isDebuggingEnabled` added to `Nylo` class - This will check if the app is running in debug mode.
* `isEnvProduction` added to `Nylo` class - This will check if the app is running in production mode.
* `isEnvDeveloping` added to `Nylo` class - This will check if the app is running in development mode.

## [5.30.1] - 2024-01-13

* Patch for `_loggerPrint` function to resolve https://github.com/nylo-core/nylo/issues/96

## [5.30.0] - 2024-01-13

* New `dump` function added for printing out data in a readable format.

## [5.29.0] - 2024-01-11

* Add `skipIfExist` to **makeModel** method in `MetroService`

## [5.28.0] - 2024-01-06

* Change `languageCode` to use `locale` in `Nylo` class
* Add metaData to `ToastMeta`
* Update pubspec.yaml

## [5.27.0] - 2024-01-03

* Fix `NyPullToRefresh` widget not using the `padding` parameter
* Add new `locale` variable to `Nylo` class - Use `Nylo.locale` to get the current locale.

## [5.26.0] - 2024-01-03

* Add `isAgeYounger(int age)` helper to DateTime extension - This will check if the DateTime is younger than the given age.
* Add `isAgeOlder(int age)` helper to DateTime extension - This will check if the DateTime is older than the given age.
* Add `isAgeBetween(int min, int max)` helper to DateTime extension - This will check if the DateTime is between the given ages.
* Add `isAgeEqualTo(int age)` helper to DateTime extension - This will check if the DateTime is equal to the given age.
* Add locale to intl.DateFormat methods to allow you to set the locale of the date.

## [5.25.1] - 2024-01-02

* Change `toTimeString` to accept a `withSeconds` parameter

## [5.25.0] - 2024-01-01

* Fix `toShortDate` method
* New parameter added to `network` called `shouldSetAuthHeaders` - This will tell the network method if it should set the auth headers or not. You can also override `shouldSetAuthHeaders` in your `DioApiService` class.

## [5.24.0] - 2024-01-01

* Big updates to `DioApiService`
  * `network` method now accepts a `retry` parameter - Set how many times you want to retry the request if it fails.
  * `network` method now accepts a `retryIf` parameter - A function to check if the request should be retried.
  * `network` method now accepts a `retryDelay` parameter - Set how long you want to wait before retrying the request.
  * Three new methods added to `DioApiService`:
    * `refreshToken` - Override this method to refresh your token.
    * `shouldRefreshToken` - Override this method to check if you should refresh the token.
    * `setAuthHeaders` - Override this method to set your own auth headers.
* Big updates to `MetroService` to allow you to create files in sub folders.
* Update **import paths** to support a `creationPath` when creating files in the project.
* Update `validate` method inside NyPage to support the latest way of validating data.
* Add more docs to library
* New extension `hasExpired` on DateTime object - This will check if the DateTime has expired. It's usage is for checking if a token has expired.
* Add queryParameters to `get` method inside API Service
* Add intl package to pubspec.yaml
* Remove dead code in Router

## [5.23.0] - 2023-12-25

* New `flexible` helper added for Stateless and Stateful widgets, e.g. `TextField().flexible()`
* Add `showToastSorry` method to `NyState` class
* Fix `addRouteGuard` helper for routes
* Add `pop` helper to controller
* New `is_type`, `is_true` and `is_false` validation rules
* Implement Pull to refresh for empty data
* Introducing a new flag you can set in your controllers `bool immortal = true;` this will allow your controller to live forever and not be disposed when the widget is removed from the tree.
* New `NyFader` widget added, this widget allows you to add a gradient fade from the bottom/top/right/left of a widget.
* You can also use the `faderBottom`, `faderTop`, `faderLeft` and `faderRight` helpers on a widget to add a gradient fade to the bottom/top/left/right of a widget.
* New `withGap` extension added to `Row` and `Column` widgets to add a gap between children.
* NyState new helper method added `confirmAction`, this will show a dialog to confirm an action.

## [5.22.0] - 2023-12-09

* Breaking changes
* You can no longer set `appLoader` as a variable in your `Nylo` class. You must now use the `addLoader(widget)` helper method.
* You can no longer set `appLogo` as a variable in your `Nylo` class. You must now use the `addLogo(widget)` helper method.
* Use `Nylo.appLoader()` to get the loading widget
* Use `Nylo.appLogo()` to get the app logo
* Use `Nylo.isCurrentRoute(MyHomePage.path)` to check if the current route matches the given route
* Set `apiDecoders` using `Nylo.addApiDecoders(apiDecoders)`
* Navigator observers added to Nylo
  * Get the observers using `Nylo.getNavigatorObservers()`
  * Add an observer using `Nylo.addNavigatorObserver()`
  * Remove an observer using `Nylo.removeNavigatorObserver(observer)`
* Upgrade router
  * Get the route history using `Nylo.getRouteHistory()`
    * Get the current route using `Nylo.getCurrentRoute()`
    * Get the previous route using `Nylo.getPreviousRoute()`
    * Get the current route name using `Nylo.getCurrentRouteName()`
    * Get the previous route name using `Nylo.getPreviousRouteName()`
    * Get the current route arguments using `Nylo.getCurrentRouteArguments()`
    * Get the previous route arguments using `Nylo.getPreviousRouteArguments()`
* Add `loading` parameter to `NyPullToRefresh` widget
* Add `loading` parameter to `NyListView` widget
* New `NyThemeOptions` added to store theme colors
* New `NyRouteHistoryObserver` class for handling route history
* Ability to chain a `transition` on a route e.g. `router.route(DashboardPage.path, (_) => DashboardPage()).transition(PageTransitionType.bottomToTop)`
* Ability to chain a `transitionSettings` on a route e.g. `router.route(DashboardPage.path, (_) => DashboardPage()).transitionSettings(PageTransitionSettings(duration: Duration(milliseconds: 500)))`
* Ability to chain a `addRouteGuard` on a route e.g. `router.route(DashboardPage.path, (_) => DashboardPage()).addRouteGuard(MyRouteGuard())`
* Ability to chain a `addRouteGuards` on a route e.g. `router.route(DashboardPage.path, (_) => DashboardPage()).addRouteGuards([MyRouteGuard(), MyRouteGuardTwo()])`
* Ability to chain a `authRoute` on a route e.g. `router.route(DashboardPage.path, (_) => DashboardPage()).authRoute() // new auth route`
* Ability to chain a `initialRoute` on a route e.g. `router.route(DashboardPage.path, (_) => DashboardPage()).initialRoute() // new initial route`

## [5.21.0] - 2023-12-03

* New `store()` method added to String extension. E.g. `await StorageKey.userToken.store("123");`
* New `read` method added to String extension. E.g. `await StorageKey.userToken.read()`
* New `addToCollection` method added to String extension. E.g. `await StorageKey.userToken.addToCollection("10");`
* New `readCollection` method added to String extension. E.g. `await StorageKey.userToken.readCollection()`
* Update `fromStorage` and `fromBackpack` method to accept a default value. E.g. `await StorageKey.userToken.fromStorage(defaultValue: "123");`

## [5.20.0] - 2023-12-02

* Add new `jsonFlag` to metro constants

## [5.19.0] - 2023-12-02

* New helper in `NyState` called `data()` to get data from the state.
* A lot of new Extensions added to the package.
  * `paddingOnly` and `paddingSymmetric` added to the following widgets:
    * `Text`
    * `Row`
    * `Column`
    * `Container`
    * `SingleChildRenderObjectWidget`
    * `StatelessWidget`
  * New `Image` extensions added:
    * `localAsset()` can be used to load an image from your assets folder. e.g. `Image.asset('my-image.png').localAsset() // load from assets folder`
    * `circleAvatar` can be used to load an image as a circle avatar. e.g. `Image.asset('my-image.png').circleAvatar()`
  * New `shadow` extension added to `Container` widget. e.g. `Container().shadow()` or `Container().shadowLg()`
* New `onTap` helper added to `StatelessWidget` e.g. `Text('Hello').onTap(() => print('Hello'))`
* New `onTapRoute` helper added to `StatelessWidget` e.g. `Text('Home Page').onTapRoute(HomePage.path)`

## [5.18.1] - 2023-12-01

* Update the pubspec.yaml

## [5.18.0] - 2023-11-27

* New extension `toMap` on `Iterable<MapEntry<String, dynamic>>` to convert a list of MapEntry's to a Map.

## [5.17.0] - 2023-11-25

* `NyStatefulWidget` controller is now not nullable. You can call the controller like this `widget.controller.myMethod()`.
* Add a mounted check in `NyState`'s validate helper.
* Slight change to the `network` helper to now always accept new bearerToken passed into the method.
* Update the `data()` method to accept a new `key` parameter. Now you can check for a key using `widget.controller.data('my_key')`.

## [5.16.0] - 2023-11-23

* Ability to set routes as the initial page and auth route in `MetroService`
* `NyTemplate` now contains a new **options** variable to set more meta data about the template
* Fix `MetroService` not adding api services to the config file

## [5.15.0] - 2023-11-22

* New `makeInterceptor` helper added to MetroService.
* New NyPage helpers added to `NyController`.
* Small refactor to NyPage class.
* Add `DioApiService` class to the package.
* Add `state` to Controller.
* Add more docs to methods/classes.
* Add dio and pretty_dio_logger to pubspec.yaml

## [5.14.0] - 2023-11-04

* New `runProcess` helper added to MetroService.

## [5.13.0] - 2023-10-23

* New `addToTheme` helper added to MetroService.

## [5.12.0] - 2023-10-19

* Update the look for Toast Notifications
* Add new parameter **setState** on `refreshPage` to set the state of the Widget.
* New helpers added to `NyPage`
  * context
  * textTheme
  * mediaQuery

## [5.11.0] - 2023-10-17

* Improve regex to auto add classes and routes
* New `NyPage` widget - Learn more [here](https://nylo.dev/docs/6.x/ny-page)
* New helper for the Nylo class - `addControllers`
* Improve Metro to auto add controllers when created
* Add more docs
* New extensions added to BuildContext:
  * textTheme
  * mediaQuery
  * pop
  * widgetWidth
  * widgetHeight

## [5.10.1] - 2023-10-08

* Fix typo in log
* update validator & updateState docs

## [5.10.0] - 2023-10-01

* Ability to create config files
* Add `event_bus_plus` to the library
* Update pubspec.yaml

## [5.9.1] - 2023-09-22

* Update pubspec.yaml

## [5.9.0] - 2023-09-15

* Add optional **builder** callback to the `route.generator()` method. This can be used to override the default Widget returned.
* Update pubspec.yaml

## [5.8.2] - 2023-08-31

* Fix nyColorStyle to use the correct theme color

## [5.8.1] - 2023-08-31

* New helper to check if the device is in dark mode.

## [5.8.0] - 2023-08-31

* Ability to set a default value on NyStorage
* Fix https://github.com/nylo-core/framework/issues/35
* Ability to set a default value on `NyStorage.read`
* Update pubspec.yaml

## [5.7.0] - 2023-08-26

* Add new toast notification helpers to `NyState`
  * showToastWarning
  * showToastInfo
  * showToastDanger
* Fix toast_meta.dart style types

## [5.6.0] - 2023-08-25

* New feature - `paginate` through your `List`'s, you can now call `[1,2,3,4,5].paginate(itemsPerPage: 2, page: iteration).toList();`
* New Widget - `NySwitch` this widget allows you to provide a `List` of widgets and `index` for which should be the **child** widget.
* New paginate feature for the `nyApi` helper. Now you can pass in a page like `api<ApiService>((request) => request.listOfDataExample(), page: 1);`. This will add a query parameter on your url like "my-example-site.com/todos?page=1".
* Remove `color` helper from NyState
* Remove `stateInit` from NyState
* Add `stateData` to NyState
* Change afterLoad, afterNotNull and afterNotLocked to use `loading` as the new parameter when you need to override the Loading widget.
* Ability to set custom toast notifications
* Refactor toast notifications
* Refactor addToCollection() method `newItem` to `item`

## [5.5.1] - 2023-08-21

* Update pubspec.yaml

## [5.5.0] - 2023-08-21

* Add event_bus_plus to pubspec.yaml
* Add pull_to_refresh_flutter3 to pubspec.yaml
* Add new method `addEventBus` to Nylo class
* Ability to use `lockRelease` on the validate helper
* New widget - `NyPullToRefresh` this new widget provides a simple way to implement pull to refresh on your list views.
* New widget - `NyListView` this new widget provides a simple way to implement a list view.
* Change NyFutureBuilder to accept null in the `child` callback
* New `updateState` helper to allow your to update the state of a NyState from anywhere in your project
* Fix `syncToBackpack` method
* New extension `fromBackpack` on Strings - Allows you to read a model from your Backpack instance. E.g. `User user = StorageKey.authUser.fromBackpack()`.
* Fix validation rule `numeric`
* Improve `NyFutureBuilder` to allow null types to be returned in the `child(context, data)` callback
* New `reboot` method added to NyState, it will re-run your `boot()` method
* New route helpers `routeToAuth()` & `routeToInitial()`
* New `afterNotLocked()` method added to NyState.

## [5.4.0] - 2023-07-13

* New helper added to `Nylo` class `initRoutes()`

## [5.3.1] - 2023-07-03

* Add generic type to `saveCollection()` helper.

## [5.3.0] - 2023-06-17

* Fix validator

## [5.2.2] - 2023-06-14

* add lang folder to constants

## [5.2.1] - 2023-06-13

* fix issues from dart analyze

## [5.2.0] - 2023-06-13

* Add new constants
* Fix Slate's when using `MetroService`
* update git actions

## [5.1.3] - 2023-06-08

* Add new method to MetroService `runCommand` to replace `command` method in metro.
* Small refactor to **extensions.dart** file.

## [5.1.2] - 2023-05-28

* Add new extensions for bool types

## [5.1.1] - 2023-05-24

* Add generic type to `SyncAuthToBackpackEvent`.
* Fix `NyLogger.json` helper not formatting the output to JSON
* Add **key** parameter to `auth`

## [5.1.0] - 2023-05-23

* New parameter added to `NyTextField` widget called `handleValidationError` - This new helper is a callback that can be used to handle any validation errors thrown
* New String extension `toHexColor()` - This will convert your strings into a `Color`. Try it "DB768E".toHexColor()
* Fix `api` helper not returning request data
* Added new extensions for `Text`

## [5.0.0] - 2023-05-16

* Router
  * `authRoute` added to redirect to a certain route when a user is authenticated
  * `initialRoute` added to set an initial route in your project
  * `routeGuards` added to 'guard' a route
* Add new NyTextField widget.
* New `Model` class replaces `Storable`
* Auth
  * `Auth.user()` to find the authenticated user
  * `Auth.set( User() )` to set an authenticated user
  * `Auth.remove()` to remove an authenticated user
  * `Auth.loggedIn()` to check if a user is logged in
* Change `validator` in NyState to `validate`.
* Allow Nylo to accept custom validation rules from a project.
* Add to the `Backpack` class new methods:
  * **auth** to return the authenticated user
  * **isNyloInitialized** to check if Nylo is initialized
* Backpack `read` method will now accept a **defaultValue** parameter to be returned if no data is found.
* New helper methods:
  * **match** - Matches
  * **nyHexColor**
  * **nyColorStyle**
* `nyApi` will now accept `NyEvent`s so the data returned from your API requests will be passed to the events.
* The `NyLogger` class will now only log if the project's **APP_DEBUG** is set to true.
* `NyProvider` class now has an `afterBoot` method which will be called after Nylo has finished 'booting'.
* Remove `Storable` class
* New helper in MetroService `makeRouteGuard`
* New Extensions added for objects
* `showNextLog()` added to force a log to show when the APP_DEBUG var is set to false
* Remove `logger` package
* DocBlocks added to some methods
* Pubspec.yaml dependency updates
* Version bump

## [4.4.0] - 2023-05-16

* Flutter v3.10.0 fixes:
  * Update: theme_provider package

## [4.3.1] - 2023-03-03

* Change `NyFutureBuilder` to a Stateless widget to fix refreshing data.

## [4.3.0] - 2023-02-22

* Allow the `BaseThemeConfig` class to accept generics.
* **--dart-define** variable change - `ENV_FILE_PATH` is now `ENV_FILE`.

## [4.2.0] - 2023-02-20

* Allow passing custom env file path

## [4.1.1] - 2023-02-14

* Add logo to package
* Fix `syncToBackpack` method
* Pubspec.yaml dependency updates
* Version bump

## [4.1.0] - 2023-01-30

* Ability to set a baseUrl to a ApiService from the `nyApi` helper.
* Fix `Nylo.init` to call `setupFinished` if setup is null.
* New `NyFutureBuilder` widget which is a wrapper around FutureBuilder. Docs coming soon.
* You can now pass a **key** into the `data` variable.
* Update TextTheme styles for the `getAppTextTheme` method.
* New `syncToBackpack()` helper in the `NyStorage` class.
* Metro: Fix add page method
* NyStorage: New helpers to deleteAll from the `Backpack` class.
* Backpack: New `delete` & `deleteAll` methods.
* Version bump

## [4.0.0] - 2023-01-01

* MetroService - new `addToRouter` & `addToConfig` methods to allow you to manipulate config files.
* `NyTemplate` class added for building pre-made templates.
* Helper added for the Backpack class to return an instance of `Nylo` easier.
* `initialRoute` added to Nylo class.
* New `boot() async {}` added to NyState widget. If you override this method and call an async method, it will allow you to use the `afterLoad(child: () => MyWidget())` helper to display a loader until the async method completes.
* Pubspec.yaml dependency updates
* Version bump

## [3.5.0] - 2022-09-19

* Move `routeTo` helper from NyState to Router.
* New `PageTransitionSettings` class to pass transition settings such as Duration when using routeTo and the router.
* Version bump

## [3.4.0] - 2022-08-27

* Add base theme config for theme management in Nylo
* Add theme colors for color management in Nylo
* New helper for NyState class to fetch colors easier
* Ability to add a duration for page transitions
* Pubspec.yaml dependency updates
* Version bump

## [3.3.0] - 2022-07-27

* Merge PR from [youssefKadaouiAbbassi](https://github.com/youssefKadaouiAbbassi) that adds query parameters to the router e.g. "/my-page?hello=world" = {"hello": "world"}

## [3.2.0] - 2022-06-28

* New optional parameter `inBackpack` added to the `store` when using NyStorage class to also save to your Backpack instance
* Merge pull request [#17](https://github.com/nylo-core/support/pull/17) from @lpdevit to fix router navigation when using `transitionDuration`
* Pubspec.yaml dependency updates
* Version bump

## [3.1.0] - 2022-05-19

* New helpers added to NyState: `awaitData` and `lockRelease`.
* Version bump

## [3.0.1] - 2022-05-04

* Fix `nyApi` helper not returning a value
* Remove resource flag

## [3.0.0] - 2022-04-29

* New arguments for Nylo's `init` method: setup, setupFinished
* Add init method for NyState class
* New helpers: nyEvent, nyApi and Backpack
* assert condition added to DefaultResponse class

## [2.8.0] - 2022-04-21

* Revert new init method in Nylo

## [2.7.0] - 2022-04-21

* Version bump

## [2.6.1] - 2022-04-21

* Fix Nylo init method with router param

## [2.6.0] - 2022-04-21

* Revert init change in NyState.
* New Metro command to create events in Nylo.
* bootApplication helper added.
* Small refactor to folder names

## [2.5.0] - 2022-04-19

* New Metro command to create Providers in Nylo.
* New Metro command to create API Services in Nylo.
* NyProvider added as a base class for Providers.

## [2.4.0] - 2022-03-29

* New helper method added to NyState `whenEnv`
* Fix translations when supplying more than 1 argument
* Generic class for networking requests added
* Pubspec.yaml dependency updates

## [2.3.1] - 2021-12-17

* Add @mustCallSuper for construct method

## [2.3.0] - 2021-12-12

* Fix [BaseController] construct method
* override setState in NyState

## [2.2.1] - 2021-12-10

* Upgrade to Dart 2.15
* Update toast notifications
* Refactor methods in localization

## [2.2.0] - 2021-12-07

* New validator added to NyState. Allows you to validate data in widgets.
* Added toast notification helper
* Refactored localization class
* Ability to create themes and theme colors from Metro Cli
* Pubspec.yaml dependency updates
* Bug fixes

## [2.1.0] - 2021-09-21

* Fix `updateLocale` method
* Ability to add additional Router's to Nylo

## [2.0.1] - 2021-09-18

* Upgrade Dart (v2.14.0)

## 2.0.0 - 2021-09-10

* Add routes from NyPlugin
* NyState has new 'get' helpers for TextTheme and MediaQuery
* NyStorage 'read' method now returns more accurate data types if a type is not specified
* New template for NyPlugin's
* Added a MetroService and MetroConsole class for cli operations
* Pubspec.yaml dependency updates

## 1.0.0 - 2021-07-07

* Initial release.
