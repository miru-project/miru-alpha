import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_controls.dart';

/// Desktop number field between − and +, kept within 0 and [max].
class NumberStepper extends HookWidget {
  const NumberStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.max,
    this.step = 1,
    this.decimals = false,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  /// Null = open end.
  final double? max;
  final double step;

  /// Lets one decimal be typed.
  final bool decimals;

  /// An emptied field counts as 0.
  static double _parse(String text) => double.tryParse(text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: trackerScoreText(value));
    // The field reports the sync below too, mid-build, through the callback of
    // the build before: compare with the number now, not with that one's.
    final current = useRef(value)..value = value;
    // Only when the number differs: "8." stays while it is being typed.
    useEffect(() {
      if (_parse(controller.text) != value) {
        controller.text = trackerScoreText(value);
      }
      return null;
    }, [value]);
    final pattern = RegExp(decimals ? r'^(\d+([.]\d?)?)?$' : r'^\d*$');
    final max = this.max;

    Widget button(IconData icon, double to, {required bool enabled}) =>
        FButton.icon(
          variant: .outline,
          semanticsLabel: '$label ${trackerScoreText(to)}',
          onPress: enabled ? () => onChanged(to) : null,
          child: Icon(icon),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          label,
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.foreground,
            fontWeight: FontWeight.w500,
          ),
        ),
        Row(
          spacing: 8,
          children: [
            button(
              FLucideIcons.minus,
              (value - step).clamp(0, double.infinity),
              enabled: value > 0,
            ),
            Expanded(
              child: FTextField(
                control: .managed(
                  controller: controller,
                  onChange: (text) {
                    final next = _parse(text.text);
                    if (next != current.value) onChanged(next);
                  },
                ),
                keyboardType: TextInputType.numberWithOptions(
                  decimal: decimals,
                ),
                inputFormatters: [
                  // A key that would leave the range does nothing.
                  TextInputFormatter.withFunction(
                    (before, after) =>
                        pattern.hasMatch(after.text) &&
                            (max == null || _parse(after.text) <= max)
                        ? after
                        : before,
                  ),
                ],
                hint: '0',
                suffixBuilder: max == null
                    ? null
                    : (context, _, _) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: Text(
                          '/ ${trackerScoreText(max)}',
                          style: context.theme.typography.body.xs.copyWith(
                            color: context.theme.colors.mutedForeground,
                          ),
                        ),
                      ),
              ),
            ),
            button(
              FLucideIcons.plus,
              (value + step).clamp(0, max ?? double.infinity),
              enabled: max == null || value < max,
            ),
          ],
        ),
      ],
    );
  }
}
