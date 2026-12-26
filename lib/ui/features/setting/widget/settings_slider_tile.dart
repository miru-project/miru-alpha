import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';

/// A settings tile that edits one value along a discrete or continuous range.
///
/// Desktop: an inline slider + value readout — see [_desktop].
///
/// Mobile: the tile itself only shows the current value as a small badge — an inline
/// track is too loud for a settings list, it dominates the row and its thumb
/// invites accidental drags while scrolling the list. Tapping the tile opens
/// a dialog with an [FSlider], where a full-width track makes fine
/// adjustment possible; a picker wheel is the RADIOS tile's shape (few
/// discrete NAMED options), never a slider's — snapping a numeric range to
/// wheel stops invents values the setting never had.
///
/// By default the value applies live while the editor is open — the bargain
/// an inline slider made. [applyOnConfirm] previews instead and applies only
/// when the user confirms, for settings whose apply is EXPENSIVE: the
/// concurrency cap re-plans the whole download queue over RPCs, so firing
/// it on every drag tick costs a round-trip per pixel and visibly stops and
/// starts transfers under the user's finger.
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
    this.marks = const [],
    this.applyOnConfirm = false,
    this.isMobileLayout = false,
    this.inline = false,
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

  /// The track's marks — a tick per selectable stop. Opt-in: an unmarked
  /// track is the default every continuous range wants, and a discrete
  /// range passes its stops in.
  final List<FSliderMark> marks;
  final bool isMobileLayout;

  /// Phone: the track under the title instead of a dialog, for the player's
  /// panel, where the picture shows the change.
  final bool inline;

  /// UI-only: gates the control; the persisted value is left untouched.
  final bool enabled;

  /// Previews the value while dragging and applies it only on the editor's
  /// Confirm — see the class doc. Opt-in so the cheap live-apply sliders
  /// keep their bargain.
  final bool applyOnConfirm;

  /// Optional readout override (e.g. "46 px"). When null the value is shown
  /// as a percentage of [min]..[max].
  final String? Function(double fraction)? valueLabel;

  String _readout(double v) =>
      valueLabel?.call(v) ??
      '${((v - min) / (max - min) * 100).toStringAsFixed(0)}%';

  @override
  Widget build(BuildContext context) {
    final val = useState(value);

    if (!isMobileLayout) return _desktop(context, val);
    if (inline) return _inline(context, val);

    final badge = FBadge(
      variant: .secondary,
      child: Text(_readout(val.value), maxLines: 1, overflow: .ellipsis),
    );
    // The tile row itself carries the tap (SettingBaseTile.onTap), so no
    // FTappable wrapper is needed — and wrapping an FTile in one is what
    // produced stray hit-test areas.
    return SettingBaseTile(
      title: title,
      subtitle: subtitle,
      isMobileLayout: true,
      onTap: enabled ? () => _openSlider(context, val) : null,
      child: badge,
    );
  }

  Widget _inline(BuildContext context, ValueNotifier<double> val) => FTile(
    enabled: enabled,
    // in the title's row: the track takes the width `details` would need
    title: Row(
      children: [
        Expanded(child: Text(title.i18n)),
        Text(
          _readout(val.value),
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
    subtitle: FSlider(
      enabled: enabled,
      control: FSliderControl.managedContinuous(
        initial: FSliderValue(max: val.value.clamp(0, 1)),
        stepPercentage: stepPercentage > 0 ? stepPercentage : null,
        onChange: (v) {
          val.value = v.max;
          if (!applyOnConfirm) onChanged(v.max);
        },
      ),
      onEnd: applyOnConfirm ? (v) => onChanged(v.max) : null,
      semanticValueFormatterCallback: _readout,
    ),
  );

  /// Readout column width: fits "-10.0 s" / "100%" without the track
  /// shifting as the digits change.
  static const double _readoutWidth = 56;

  /// Desktop preset: the slider sits INLINE in the control slot with its
  /// value echoed beside it (slider + readout, Designing Interfaces ch.10).
  /// The badge-then-dialog flow is a touch answer (fat-finger drags while
  /// scrolling); with a pointer it only costs two extra clicks and a modal,
  /// and hides the range. Mouse drag, track click and arrow keys all work
  /// in place. [applyOnConfirm] maps to forui's `onEnd` — fired once on
  /// drag release, track click or key step — so the expensive apply still
  /// runs once per gesture, not per tick, without a Confirm button.
  Widget _desktop(BuildContext context, ValueNotifier<double> val) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    return SettingBaseTile(
      enabled: enabled,
      title: title,
      subtitle: subtitle,
      child: Row(
        children: [
          Expanded(
            child: FSlider(
              enabled: enabled,
              control: FSliderControl.managedContinuous(
                initial: FSliderValue(max: val.value.clamp(0, 1)),
                stepPercentage: stepPercentage > 0 ? stepPercentage : null,
                onChange: (v) {
                  val.value = v.max;
                  if (!applyOnConfirm) onChanged(v.max);
                },
              ),
              onEnd: applyOnConfirm ? (v) => onChanged(v.max) : null,
              marks: marks,
              tooltipBuilder: (_, fraction) => Text(_readout(fraction)),
              semanticValueFormatterCallback: _readout,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: _readoutWidth,
            child: ValueListenableBuilder<double>(
              valueListenable: val,
              builder: (context, v, _) => Text(
                _readout(v),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.sm.copyWith(
                  color: enabled ? colors.foreground : colors.mutedForeground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
                  // applyOnConfirm previews: the drag updates the readout
                  // and nothing else, so the apply fires once — on Confirm
                  // — rather than a round-trip per drag tick.
                  if (!applyOnConfirm) onChanged(newValue.max);
                },
              ),
              marks: marks,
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
          onPress: () {
            if (applyOnConfirm) onChanged(val.value);
            Navigator.of(context).pop();
          },
          child: Text('common.confirm'.i18n),
        ),
      ],
    ).whenComplete(() {
      // Restoring the APPLIED value on close keeps the badge honest: after
      // a previewed-but-never-confirmed drag it would otherwise sit on a
      // value the setting never took.
      val.value = value;
    });
  }
}
