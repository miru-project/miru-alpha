import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';

/// A settings tile that edits one value along a discrete or continuous range.
///
/// The tile itself only shows the current value as a small badge — an inline
/// track is too loud for a settings list, it dominates the row and its thumb
/// invites accidental drags while scrolling the list. Tapping the tile opens
/// an editor chosen by the range's shape:
///
/// * **Few stops** ([maxWheelStops]) — a picker wheel, in a bottom sheet on
///   mobile (thumb-reachable) and a dialog on desktop. A wheel is the better
///   control for a handful of clearly-labelled choices.
/// * **Many stops** (an unmanageable wheel) — a dialog with an [FSlider],
///   where a full-width track makes fine adjustment possible.
/// * **Continuous** (no meaningful step) — always the slider; snapping a
///   continuum to wheel stops invents values the setting never had.
///
/// Changes apply live while the editor is open; dismissing it leaves the
/// last touched value — the same bargain the inline slider made.
class SettingsSliderTile extends HookWidget with FTileMixin {
  const SettingsSliderTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.stepPercentage = 0.01,
    this.isMobileLayout = false,
    this.valueLabel,
    this.enabled = true,
    this.maxWheelStops = 20,
  });

  final String title;
  final String? subtitle;
  final double value;
  final void Function(double) onChanged;
  final double min;
  final double max;

  /// Step as a fraction of [min]..[max]. `0` (or a value that does not divide
  /// the span) marks the range as continuous — the slider always wins then.
  final double stepPercentage;
  final bool isMobileLayout;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;

  /// Optional readout override (e.g. "46 px"). When null the value is shown
  /// as a percentage of [min]..[max].
  final String? Function(double fraction)? valueLabel;

  /// Ranges with at most this many stops get the wheel editor. A range the
  /// wheel cannot present readably (hundreds of stops) falls to the slider.
  final int maxWheelStops;

  /// Total stops the step divides the span into, or null when the range is
  /// continuous (step 0, or a step that does not tile the span).
  int? get _steps {
    if (stepPercentage <= 0) return null;
    final raw = 1 / stepPercentage;
    final rounded = raw.round();
    if ((raw - rounded).abs() > 0.001) return null;
    return rounded.clamp(1, 100000);
  }

  bool get _useWheel => (_steps ?? maxWheelStops + 1) <= maxWheelStops;

  String _readout(double v) =>
      valueLabel?.call(v) ??
      '${((v - min) / (max - min) * 100).toStringAsFixed(0)}%';

  /// Index of [v] on the wheel's stop ladder.
  int _indexOf(double v) => ((_steps ?? 1) * (v - min) / (max - min)).round();

  /// Value at wheel stop [index].
  double _valueAt(int index) => min + index / (_steps ?? 1) * (max - min);

  @override
  Widget build(BuildContext context) {
    final val = useState(value);

    final tile = SettingBaseTile(
      title: title,
      subtitle: subtitle,
      isMobileLayout: isMobileLayout,
      onTap: enabled
          ? () =>
                _useWheel ? _openWheel(context, val) : _openSlider(context, val)
          : null,
      child: Align(
        alignment: .centerRight,
        child: FBadge(
          variant: .secondary,
          child: Text(_readout(val.value), maxLines: 1, overflow: .ellipsis),
        ),
      ),
    );

    if (!enabled) return tile;
    // The tile row itself carries the tap (SettingBaseTile.onTap), so no
    // FTappable wrapper is needed — and wrapping an FTile in one is what
    // produced stray hit-test areas.
    return tile;
  }

  Future<void> _openSlider(BuildContext context, ValueNotifier<double> val) {
    return showMiruDialog<void>(
      context: context,
      title: Text(title.i18n),
      body: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FSlider(
              // Lifted, not managed: a managed control reads `initial` once,
              // so a dialog rebuilt with a new value would keep the old thumb.
              control: FSliderControl.liftedContinuous(
                value: FSliderValue(
                  max: (val.value - min).clamp(0, max - min),
                  min: min,
                ),
                stepPercentage: stepPercentage > 0 ? stepPercentage : null,
                onChange: (FSliderValue newValue) {
                  val.value = newValue.max;
                  onChanged(newValue.max);
                },
              ),
              tooltipBuilder: (_, double fraction) => Text(_readout(fraction)),
            ),
            const SizedBox(height: 12),
            Text(
              _readout(val.value),
              style: context.theme.typography.body.sm.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
      actions: [
        FButton(
          onPress: () => Navigator.of(context).pop(),
          child: Text('common.confirm'.i18n),
        ),
      ],
    );
  }

  Future<void> _openWheel(BuildContext context, ValueNotifier<double> val) {
    final child = SizedBox(
      height: 220,
      child: FPicker(
        control: FPickerControl.managed(
          initial: [_indexOf(val.value)],
          onChange: (indexes) {
            final v = _valueAt(indexes.first);
            val.value = v;
            onChanged(v);
          },
        ),
        children: [
          FPickerWheel.builder(
            builder: (context, index) =>
                Center(child: Text(_readout(_valueAt(index)))),
          ),
        ],
      ),
    );
    // Mobile gets a bottom sheet: the wheel lives where the thumb is, and a
    // full-width sheet gives the stops room. Desktop keeps the dialog.
    if (isMobileLayout) {
      return showFSheet<void>(
        context: context,
        side: .btt,
        mainAxisMaxRatio: 0.5,
        builder: (context) => _WheelSheetPanel(
          title: title.i18n,
          onConfirm: () => Navigator.of(context).pop(),
          child: child,
        ),
      );
    }
    return showMiruDialog<void>(
      context: context,
      title: Text(title.i18n),
      body: child,
      actions: [
        FButton(
          onPress: () => Navigator.of(context).pop(),
          child: Text('common.confirm'.i18n),
        ),
      ],
    );
  }
}

/// Opaque rounded-top panel for the wheel sheet.
///
/// FORUI's `showFSheet` draws only a barrier and no surface of its own, so
/// without this the settings list reads straight through the picker wheel.
/// The panel takes its colour from the context theme (`colors.card`), which
/// follows whichever FTheme the sheet was pushed under.
class _WheelSheetPanel extends StatelessWidget {
  const _WheelSheetPanel({
    required this.title,
    required this.onConfirm,
    required this.child,
  });

  final String title;
  final VoidCallback onConfirm;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          top: BorderSide(color: colors.border),
          left: BorderSide(color: colors.border),
          right: BorderSide(color: colors.border),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: context.theme.typography.body.lg.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                FButton(
                  size: .sm,
                  onPress: onConfirm,
                  child: Text('common.confirm'.i18n),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
