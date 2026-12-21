import 'package:material_ui/material_ui.dart';

/// Tracks whether a widget is showing, for screen policy holds and pages.
///
/// Showing means `TickerMode` and `Visibility` both say so, and no full page
/// covers the widget's route. A page counts as covered once a page pushed on
/// top finishes its animation, and showing again as soon as that page starts
/// to pop. Dialogs and sheets on top don't cover it.
///
/// The route check matters because Nylo's page transitions aren't opaque,
/// so a covered page keeps its ticker running.
class ScreenPolicyVisibility {
  /// Calls [onChanged] whenever showing changes.
  ScreenPolicyVisibility(this.onChanged);

  /// Called with the new value.
  final void Function(bool showing) onChanged;

  Animation<double>? _secondary;
  bool _base = false;
  bool? _value;

  /// Whether the widget is showing.
  bool get value => _value ?? false;

  /// Re-reads the widget's surroundings. Call from `didChangeDependencies`.
  void update(BuildContext context) {
    // ignore: deprecated_member_use
    _base = TickerMode.of(context) && Visibility.of(context);
    final Animation<double>? secondary = ModalRoute.of(
      context,
    )?.secondaryAnimation;
    if (!identical(secondary, _secondary)) {
      _secondary?.removeStatusListener(_onStatus);
      _secondary = secondary;
      _secondary?.addStatusListener(_onStatus);
    }
    _emit();
  }

  void _onStatus(AnimationStatus status) => _emit();

  void _emit() {
    final bool covered = _secondary?.status == AnimationStatus.completed;
    final bool showing = _base && !covered;
    if (showing == _value) return;
    _value = showing;
    onChanged(showing);
  }

  /// Stops listening.
  void dispose() {
    _secondary?.removeStatusListener(_onStatus);
    _secondary = null;
  }
}
