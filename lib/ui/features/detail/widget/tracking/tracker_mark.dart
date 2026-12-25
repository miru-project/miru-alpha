import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';

/// A service's logo in a small bordered chip.
class TrackerMark extends StatelessWidget {
  const TrackerMark(this.tracker, {super.key});

  final Tracker tracker;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.border),
      ),
      child: tracker.logo(size: 14, color: colors.foreground),
    );
  }
}
