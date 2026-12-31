import 'dart:math';

import 'package:flutter/widgets.dart';

/// A list whose rows stand side by side once there is room: one column on a
/// phone, two on a tablet, so a row's end is never far from its start.
///
/// Rows keep their own heights. Lazy.
class SliverColumns extends StatelessWidget {
  const SliverColumns({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.gap = 0,
  });

  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;

  /// Between columns.
  final double gap;

  static const double _minWidth = 440;

  static int of(double width) => max(1, (width / _minWidth).floor());

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final columns = of(constraints.crossAxisExtent);
      if (columns == 1) {
        return SliverList.builder(
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        );
      }
      return SliverList.builder(
        itemCount: (itemCount / columns).ceil(),
        itemBuilder: (context, row) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            for (var i = row * columns; i < (row + 1) * columns; i++)
              Expanded(
                child:
                    (i < itemCount ? itemBuilder(context, i) : null) ??
                    const SizedBox.shrink(),
              ),
          ],
        ),
      );
    },
  );
}
