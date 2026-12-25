import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/wheel_picker.dart';
import 'package:miru_alpha/ui/core/widget/wheel_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Asks for a score from 0 to 10; null when closed without saving. [step]:
/// the smallest difference the service keeps, in tenths.
Future<double?> showTrackerScoreSheet(
  BuildContext context, {
  required double initial,
  int step = 1,
  String? action,
}) => showFSheet<double>(
  context: context,
  side: .btt,
  mainAxisMaxRatio: null,
  builder: (context) => TrackerScoreSheet(
    initial: initial,
    step: step,
    action: action ?? 'common.save'.i18n,
  ),
);

/// Two wheels, 8 . 5. On 10 the second holds 0 alone: there is no 10.9.
class TrackerScoreSheet extends HookWidget {
  const TrackerScoreSheet({
    super.key,
    required this.initial,
    required this.action,
    this.step = 1,
  });

  final double initial;
  final int step;
  final String action;

  static const _top = 10;

  @override
  Widget build(BuildContext context) {
    final controller = useMemoized(() {
      final steps = (initial.clamp(0, _top) * 10 / step).round();
      final perPoint = 10 ~/ step;
      return FPickerController(indexes: [steps ~/ perPoint, steps % perPoint]);
    });
    useEffect(() => controller.dispose, [controller]);
    final top = useState(controller.value.first == _top);

    double read() {
      final [whole, part] = WheelPicker.read(controller);
      return whole >= _top ? _top.toDouble() : (whole * 10 + part * step) / 10;
    }

    return WheelSheetFrame(
      title: 'tracking.anilist.score'.i18n,
      subtitle: 'tracking.score_hint'.i18n,
      action: action,
      onAction: () => Navigator.of(context).pop(read()),
      child: Center(
        heightFactor: 1,
        child: SizedBox(
          // Close together: it reads as one number.
          width: MediaQuery.textScalerOf(context).scale(200).clamp(200, 300),
          child: WheelPicker(
            controller: controller,
            separator: '.',
            onChange: (value) => top.value = value.first == _top,
            columns: [
              WheelColumn.texts([
                for (var i = 0; i <= _top; i++) '$i',
              ], label: 'tracking.score_whole'.i18n),
              WheelColumn.texts([
                if (top.value) '0' else for (var i = 0; i < 10; i += step) '$i',
              ], label: 'tracking.score_part'.i18n),
            ],
          ),
        ),
      ),
    );
  }
}
