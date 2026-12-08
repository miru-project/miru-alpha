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
/// a dialog with an [FSlider], where a full-width track makes fine
/// adjustment possible; a picker wheel is the RADIOS tile's shape (few
/// discrete NAMED options), never a slider's — snapping a numeric range to
/// wheel stops invents values the setting never had.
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
  });

  final String title;
  final String? subtitle;
  final double value;
  final void Function(double) onChanged;
  final double min;
  final double max;

  /// Step as a fraction of [min]..[max]. `0` (or a value that does not divide
  /// the span) marks the range as continuous.
  final double stepPercentage;
  final bool isMobileLayout;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;

  /// Optional readout override (e.g. "46 px"). When null the value is shown
  /// as a percentage of [min]..[max].
  final String? Function(double fraction)? valueLabel;

  String _readout(double v) =>
      valueLabel?.call(v) ??
      '${((v - min) / (max - min) * 100).toStringAsFixed(0)}%';

  @override
  Widget build(BuildContext context) {
    final val = useState(value);

    final badge = FBadge(
      variant: .secondary,
      child: Text(_readout(val.value), maxLines: 1, overflow: .ellipsis),
    );
    final tile = SettingBaseTile(
      title: title,
      subtitle: subtitle,
      isMobileLayout: isMobileLayout,
      onTap: enabled ? () => _openSlider(context, val) : null,
      child: isMobileLayout
          ? badge
          : Align(alignment: .centerRight, child: badge),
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
              control: FSliderControl.managedContinuous(
                initial: FSliderValue(max: val.value.clamp(0, 1)),
                stepPercentage: stepPercentage > 0 ? stepPercentage : null,
                onChange: (FSliderValue newValue) {
                  val.value = newValue.max;
                  onChanged(newValue.max);
                },
              ),
              tooltipBuilder: (_, double fraction) => Text(_readout(fraction)),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<double>(
              valueListenable: val,
              builder: (context, value, child) => Text(
                _readout(value),
                style: context.theme.typography.body.sm.copyWith(
                  color: context.theme.colors.mutedForeground,
                ),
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
}
