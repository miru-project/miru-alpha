import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/wheel_picker.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

Future<T?> _show<T>(BuildContext context, WidgetBuilder builder) =>
    showFSheet<T>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: null,
      builder: builder,
    );

/// Asks for one of [column]; null when closed without the button.
Future<int?> showWheelSheet(
  BuildContext context, {
  required String title,
  required WheelColumn column,
  required int initial,
  String? action,
}) => _show(
  context,
  (_) => _ChoiceSheet(
    title: title,
    column: column,
    initial: initial,
    action: action ?? 'common.save'.i18n,
  ),
);

/// One of [column], in use as soon as the wheel stops: no button to confirm
/// what already happened.
Future<void> showLiveWheelSheet(
  BuildContext context, {
  required String title,
  required WheelColumn column,
  required int initial,
  required ValueChanged<int> onChanged,
  double? sideOpacity,
}) => _show(
  context,
  (_) => _ChoiceSheet(
    title: title,
    column: column,
    initial: initial,
    onChanged: onChanged,
    sideOpacity: sideOpacity,
  ),
);

/// Asks for a number from 0 to [max] by wheel or keyboard; null when closed
/// without the button. Without [max] the wheel grows with what is typed.
Future<int?> showNumberWheelSheet(
  BuildContext context, {
  required String title,
  required int initial,
  required int? max,
  String? action,
}) => _show(
  context,
  (_) => _NumberSheet(
    title: title,
    initial: initial,
    max: max,
    action: action ?? 'common.save'.i18n,
  ),
);

/// Title, [child], and the button that hands over the pick.
class WheelSheetFrame extends StatelessWidget {
  const WheelSheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
    this.onAction,
    this.destructive = false,
    this.gap = 0,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final String? action;
  final VoidCallback? onAction;
  final bool destructive;

  /// More room above the button, for a [child] with an edge of its own.
  final double gap;

  static Widget _capped(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      // A phone on its side: no button from edge to edge.
      constraints: const BoxConstraints(maxWidth: 460),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );

  @override
  Widget build(BuildContext context) => HubSheetScaffold(
    title: title,
    subtitle: subtitle,
    onClose: () => Navigator.of(context).pop(),
    footer: action == null
        ? null
        : _capped(
            FButton(
              variant: destructive ? .destructive : .primary,
              onPress: onAction,
              child: Text(action!),
            ),
          ),
    child: Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: _capped(child),
    ),
  );
}

class _ChoiceSheet extends HookWidget {
  const _ChoiceSheet({
    required this.title,
    required this.column,
    required this.initial,
    this.action,
    this.onChanged,
    this.sideOpacity,
  });

  final String title;
  final WheelColumn column;
  final int initial;
  final String? action;
  final ValueChanged<int>? onChanged;
  final double? sideOpacity;

  @override
  Widget build(BuildContext context) {
    final start = initial.clamp(0, column.count - 1);
    final controller = useMemoized(() => FPickerController(indexes: [start]));
    useEffect(() => controller.dispose, [controller]);
    final applied = useRef(start);
    void apply(int i) {
      if (i == applied.value) return;
      applied.value = i;
      onChanged?.call(i);
    }

    return PopScope(
      // Closed while still turning: what is under the bar.
      onPopInvokedWithResult: (_, _) =>
          apply(WheelPicker.read(controller).single),
      child: WheelSheetFrame(
        title: title,
        action: action,
        onAction: () =>
            Navigator.of(context).pop(WheelPicker.read(controller).single),
        child: WheelPicker(
          controller: controller,
          columns: [column],
          sideOpacity: sideOpacity,
          onChange: (value) => apply(value.single),
        ),
      ),
    );
  }
}

class _NumberSheet extends HookWidget {
  const _NumberSheet({
    required this.title,
    required this.initial,
    required this.max,
    required this.action,
  });

  final String title;
  final int initial;
  final int? max;
  final String action;

  /// Rows past the current number while the end is unknown.
  static const _ahead = 200;

  /// Nothing has more episodes; keeps a slip from building a huge wheel.
  static const _most = 99999;

  @override
  Widget build(BuildContext context) {
    final controller = useMemoized(() => FPickerController(indexes: [initial]));
    useEffect(() => controller.dispose, [controller]);
    final text = useTextEditingController(text: '$initial');
    // The service may count more than the total it gives.
    final last = useState(
      max == null ? initial + _ahead : (max! < initial ? initial : max!),
    );

    void typed(String value) {
      final n = int.tryParse(value);
      if (n == null) return;
      final to = n.clamp(0, max == null ? _most : last.value);
      if (to > last.value - _ahead && max == null) last.value = to + _ahead;
      // The rows it needs are there after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) controller.wheels.single.jumpToItem(to);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
      if (to != n) {
        text.value = TextEditingValue(
          text: '$to',
          selection: TextSelection.collapsed(offset: '$to'.length),
        );
      }
    }

    void turned(int n) {
      if (max == null && n > last.value - 20) last.value = n + _ahead;
      if (int.tryParse(text.text) != n) text.text = '$n';
    }

    return WheelSheetFrame(
      title: title,
      subtitle: max == null
          ? null
          : 'tracking.out_of'.fill({'total': '${last.value}'}),
      action: action,
      onAction: () {
        // An emptied field says nothing: the wheel does.
        Navigator.of(context).pop(WheelPicker.read(controller).single);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 120,
            child: FTextField(
              control: .managed(
                controller: text,
                onChange: (value) => typed(value.text),
              ),
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
            ),
          ),
          const SizedBox(height: 8),
          WheelPicker(
            controller: controller,
            rows: 3.5,
            columns: [
              WheelColumn(
                count: last.value + 1,
                text: (i) => '$i',
                label: title,
              ),
            ],
            onChange: (value) => turned(value.single),
          ),
        ],
      ),
    );
  }
}
