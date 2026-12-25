import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';

/// The title's groups (seasons, sub / dub, versions) with how far the user is
/// in each. Resolves to the pick; null when dismissed.
Future<int?> showEpisodeGroupSheet(
  BuildContext context, {
  required List<ExtensionEpisodeGroup> groups,
  required int selected,
  required List<History> history,
  required bool video,
}) => showFSheet<int>(
  context: context,
  side: .btt,
  // Own height below; the default ratio would clip it.
  mainAxisMaxRatio: null,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.heightOf(context) * 0.75),
    child: HubSheetScaffold(
      title: 'detail.groups'.fill({'n': '${groups.length}'}),
      subtitle: null,
      onClose: () => Navigator.of(context).pop(),
      child: FTileGroup(
        divider: .full,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final (i, group) in groups.indexed)
            _tile(
              context,
              group,
              on: i == selected,
              done: finishedCount(group.urls, history),
              video: video,
              onPress: () {
                context.theme.hapticFeedback.selectionClick();
                Navigator.of(context).pop(i);
              },
            ),
        ],
      ),
    ),
  ),
);

FTile _tile(
  BuildContext context,
  ExtensionEpisodeGroup group, {
  required bool on,
  required int done,
  required bool video,
  required VoidCallback onPress,
}) {
  final total = group.urls.length;
  final key = done > 0
      ? (video ? 'detail.watched_of' : 'detail.read_of')
      : (video ? 'detail.episode_count' : 'detail.chapter_count');
  return FTile(
    selected: on,
    title: Text(
      group.title,
      // Told apart by their ends: "… Season 1", "… Season 2".
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontWeight: on ? FontWeight.w600 : null),
    ),
    subtitle: Text(
      key.fill({'n': '$done', 'total': '$total', 'count': '$total'}),
    ),
    suffix: on
        ? Icon(FLucideIcons.check, color: context.theme.colors.primaryInk)
        : null,
    onPress: onPress,
  );
}
