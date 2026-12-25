import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Above the episodes: "Episodes 12" and the order. With several groups the
/// heading is the group's name, and opens them.
class EpisodeRail extends StatelessWidget {
  const EpisodeRail({
    super.key,
    required this.groups,
    required this.selectedGroup,
    required this.onGroups,
    required this.count,
    required this.video,
    required this.reversed,
    required this.onReverse,
  });

  final List<ExtensionEpisodeGroup> groups;
  final int selectedGroup;
  final VoidCallback onGroups;
  final int count;
  final bool video;
  final bool reversed;
  final VoidCallback onReverse;

  static const extent = 44.0;

  bool get _many => groups.length > 1;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: extent),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: _many
              ? FTappable(
                  behavior: HitTestBehavior.opaque,
                  onPress: onGroups,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: extent),
                    child: Row(
                      spacing: 6,
                      children: [
                        Flexible(child: _heading(context)),
                        Icon(
                          FLucideIcons.chevronsUpDown,
                          size: 16,
                          color: context.theme.colors.mutedForeground,
                          semanticLabel: 'detail.groups'.fill({
                            'n': '${groups.length}',
                          }),
                        ),
                      ],
                    ),
                  ),
                )
              : _heading(context),
        ),
        _sortButton(),
      ],
    ),
  );

  Widget _heading(BuildContext context) {
    final typography = context.theme.typography;
    return Row(
      mainAxisSize: MainAxisSize.min,
      // Two sizes, one line to stand on.
      crossAxisAlignment: .baseline,
      textBaseline: .alphabetic,
      spacing: 6,
      children: [
        Flexible(
          child: Text(
            _many
                ? groups[selectedGroup].title
                : video
                ? 'media.episodes'.i18n
                : 'detail.chapters'.i18n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.md.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.25,
              leadingDistribution: .even,
            ),
          ),
        ),
        Text(
          '$count',
          style: typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
            height: 1.25,
            leadingDistribution: .even,
          ),
        ),
      ],
    );
  }

  Widget _sortButton() => SizedBox.square(
    dimension: extent,
    child: FButton.icon(
      variant: .ghost,
      style: const .delta(
        iconContentStyle: .delta(padding: .value(EdgeInsets.zero)),
      ),
      semanticsLabel: 'detail.sort_order'.i18n,
      onPress: onReverse,
      // Ghost has no edge: the glyph ends on the gutter.
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Icon(
          reversed ? FLucideIcons.arrowUp10 : FLucideIcons.arrowDown01,
          size: 18,
        ),
      ),
    ),
  );
}
