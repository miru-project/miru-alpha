import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/source_colour.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/ui/features/search/widget/directory_source_card.dart';
import 'package:miru_alpha/ui/features/search/widget/extension_load_status.dart';
import 'package:miru_alpha/ui/features/search/widget/pinned_extensions_strip.dart';
import 'package:miru_alpha/ui/features/search/widget/search_results_body.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// One per-source shelf: source header band + horizontal rail of tiles.
///
/// The section is a single hover SURFACE: pointing at anywhere in it — the
/// header or any tile — tints the whole group, which is what signals "these
/// results are this source" and that the group is clickable. Tiles under the
/// pointer still lift individually; the group signal is background only.
class SearchSourceSection extends ConsumerStatefulWidget {
  const SearchSourceSection({
    super.key,
    required this.source,
    required this.query,
  });

  final SourceResults source;
  final String query;

  @override
  ConsumerState<SearchSourceSection> createState() =>
      _SearchSourceSectionState();
}

class _SearchSourceSectionState extends ConsumerState<SearchSourceSection> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  void _openSource() {
    final meta = widget.source.meta;
    if (extensionLoadState(meta)?.failed ?? false) {
      showExtensionError(context, meta);
      return;
    }
    context.push(
      '/search/single',
      extra: SearchPageParam(meta: meta, query: widget.query),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    final meta = source.meta;
    final colors = context.theme.colors;
    final count = source.snapshot.value?.length ?? 0;
    final accent = SourceColour.accentOf(meta.name);

    return MouseRegion(
      // Any pointer motion inside the panel re-arms the hover, and only
      // leaving the panel clears it. Entering a card fires the card's exit as
      // well as the section's enter, in that order, so a card that reported
      // `false` left the group dead when the pointer came back to the empty
      // area — this is why the action button only lit up on the first pass.
      onEnter: (_) => _setHovered(true),
      onHover: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      // Cursor hint: the whole group is clickable (the header opens the
      // source's own search page).
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        // The panel is a tap target: a click anywhere that is NOT a card (the
        // title band, the gaps, the empty area beside a short rail) opens the
        // extension's own results page. Translucent, not opaque, so a card's
        // own tap stays the winner for taps that land on a tile.
        behavior: HitTestBehavior.translucent,
        onTap: _openSource,
        child: SizedBox(
          // Full width: the title band's trailing action only reaches the
          // row's end if the panel spans it.
          width: double.infinity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            decoration: BoxDecoration(
              color: _hovered ? colors.muted.withAlpha(96) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _hovered ? colors.border : Colors.transparent,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The title band: full width so its Spacer can push the
                // trailing action to the row's end, zero horizontal inset so
                // the icon starts on the cards' column.
                SizedBox(
                  width: double.infinity,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: _hovered
                          ? colors.background.withAlpha(150)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        // The source's real icon with the app's TextCover
                        // fallback — the same mark the pinned rail, the
                        // extension page and the sidebar use.
                        RailSourceIcon(meta: meta, size: 22),
                        const SizedBox(width: 8),
                        // Plain Text, not Flexible: a Flexible shares flex 1
                        // with the Spacer below, so the two split the free
                        // width and the trailing action parked mid-row.
                        Text(
                          meta.name,
                          style: context.theme.typography.body.md.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.foreground,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(width: 8),
                        // The result count appears ONCE, next to the name.
                        Text(
                          (count == 1
                                  ? 'search.result_one'
                                  : 'search.results_count')
                              .i18n
                              .fill({'count': '$count'}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.theme.typography.body.sm.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 12),
                        // Trailing detail action: opens the source's own search
                        // page (name/desc search, its filter sheet, paging).
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 160),
                          opacity: _hovered ? 1 : 0.6,
                          child: FButton(
                            variant: _hovered ? .primary : .outline,
                            size: .xs,
                            mainAxisSize: .min,
                            onPress: _openSource,
                            suffix: const Icon(
                              FLucideIcons.arrowRight,
                              size: 13,
                            ),
                            child: Text('search.open_source'.i18n),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                source.snapshot.when(
                  // The rail's height must be the card's, not a guess: the
                  // text block is fixed and the cover takes 2:3 of the width.
                  data: (data) => data.isEmpty
                      ? const SizedBox.shrink()
                      : SizedBox(
                          height: DesktopResultCard.heightForWidth(
                            kSearchRailCardWidth,
                          ),
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: data.length,
                            itemBuilder: (context, index) {
                              final item = data[index];
                              return Padding(
                                padding: const EdgeInsets.only(right: 14),
                                child: DesktopResultCard(
                                  width: kSearchRailCardWidth,
                                  title: item.title,
                                  source: meta.name,
                                  cover: item.cover,
                                  typeLabel: directorySourceTypeLabel(meta.type)
                                      .toUpperCase(),
                                  // No source badge here: the rail is already
                                  // inside this source's group panel, so
                                  // repeating the badge on every tile is noise.
                                  sourceAccent: accent,
                                  onHoverChanged: _setHovered,
                                  onTap: () => context.push(
                                    '/search/single/detail',
                                    extra: DetailParam(
                                      meta: meta,
                                      url: item.url,
                                      items: data,
                                      index: index,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                  error: (error, stack) => Text(
                    error.toString(),
                    style: context.theme.typography.body.sm.copyWith(
                      color: colors.destructive,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  loading: () => const Center(child: FCircularProgress()),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
