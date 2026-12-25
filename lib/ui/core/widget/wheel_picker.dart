import 'dart:math' as math;
import 'dart:ui';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// One wheel of a [WheelPicker].
class WheelColumn {
  const WheelColumn({
    required this.count,
    required this.text,
    this.row,
    this.label,
  });

  WheelColumn.texts(List<String> texts, {String? label})
    : this(count: texts.length, text: (i) => texts[i], label: label);

  final int count;

  /// Shown, and read out by screen readers.
  final String Function(int index) text;

  /// Shown instead of the bare [text].
  final Widget Function(int index)? row;

  /// What the wheel picks, for screen readers.
  final String? label;
}

/// The app's wheel: rows of at least 44 that a tap turns to, a bar as high as
/// a row, and it can be dragged with a mouse.
class WheelPicker extends StatelessWidget {
  const WheelPicker({
    super.key,
    required this.controller,
    required this.columns,
    this.separator,
    this.onChange,
    this.onTapRow,
    this.rows = 4.5,
    this.sideOpacity,
  });

  final FPickerController controller;
  final List<WheelColumn> columns;

  /// Between two columns.
  final String? separator;

  /// Once the wheels stand still.
  final ValueChanged<List<int>>? onChange;

  /// Instead of turning to the row.
  final ValueChanged<int>? onTapRow;

  /// How many rows high.
  final double rows;

  /// Of the rows that are not picked.
  final double? sideOpacity;

  /// Where the wheels are, also while they still turn; the controller lags.
  static List<int> read(FPickerController controller) => [
    for (final wheel in controller.wheels) wheel.selectedItem,
  ];

  void _turn(BuildContext context, int column, int row) {
    final wheel = controller.wheels[column];
    MediaQuery.disableAnimationsOf(context)
        ? wheel.jumpToItem(row)
        : wheel.animateToItem(
            row,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          );
  }

  @override
  Widget build(BuildContext context) {
    final style = context.theme.pickerStyle;
    final line = FPickerWheel.estimateExtent(style, context);
    final extent = math.max(44.0, line + 12);
    return SizedBox(
      height: math.min(rows * extent, MediaQuery.heightOf(context) * 0.45),
      child: ScrollConfiguration(
        // Flutter leaves the mouse out: it couldn't drag.
        behavior: ScrollConfiguration.of(context)
            .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
        child: FPicker(
          style: .delta(
            selectionHeightAdjustment: extent - line * style.magnification,
            overAndUnderCenterOpacity:
                sideOpacity ?? style.overAndUnderCenterOpacity,
          ),
          control: .managed(controller: controller, onChange: onChange),
          children: [
            for (final (c, column) in columns.indexed) ...[
              if (c > 0 && separator != null) Text(separator!),
              FPickerWheel(
                itemExtent: extent,
                semanticsLabel: column.label,
                semanticsValueBuilder: (i) =>
                    column.text(i.clamp(0, column.count - 1)),
                children: [
                  for (var i = 0; i < column.count; i++)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTapRow == null
                          ? _turn(context, c, i)
                          : onTapRow!(i),
                      child: SizedBox.expand(
                        child: Center(
                          child:
                              column.row?.call(i) ??
                              Text(
                                column.text(i),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
