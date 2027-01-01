import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_poster_rail.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// "Favorite Tags" — the favorite-group chip strip. The selected chip
/// scopes the Dynamic Feed below it; Manage opens the tag manager sheet,
/// which also owns tag creation (no add chip in the rail). This header is
/// the dashboard's local-collection hub: the Quick Access Favorites tile was
/// consolidated here (UX audit round 2 — duplicate pathway). The strip's
/// right edge fades out (mockup `mask-image`) to hint at the scrollable
/// overflow.
class HomeTagStrip extends ConsumerWidget {
  const HomeTagStrip({super.key, this.horizontalPadding = kPageGutter});

  /// The page gutter the header and chip rail align to; the desktop dashboard
  /// passes its wider 28px edge, mobile keeps the default 16.
  final double horizontalPadding;

  static const _chipHeight = 34.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    final loading = ref.watch(favoritePageProvider.select((s) => s.loading));
    final hidden = watchHiddenExtensions(ref);
    // Tags whose every favorite belongs to a hidden extension disappear;
    // empty tags are the user's own and stay.
    final visibleGroups = groups.where((g) => tagVisible(g, hidden)).toList();
    final selectedFavGrp = ref.watch(
      favoritePageProvider.select((s) => s.selectedFavoriteGroups),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: HomeSectionHeader(
            // No leading glyph: the hash read as noise next to the title
            // (UX-review) — the strip's chips carry the tag identity.
            title: 'home.favorite_tags'.i18n,
            // Manage opens the favorites page's own tag-manager sheet —
            // a sheet, not a page, so no chevron.
            trailing: HomeSectionAction(
              label: 'common.manage'.i18n,
              icon: null,
              onPress: () => showFavoriteGroupSheet(context),
            ),
          ),
        ),
        // No add chip in the rail: tags are created in the Manage sheet.
        // With no tags the rail is omitted rather than left as an empty band.
        if (visibleGroups.isEmpty && loading) ...[
          const SizedBox(height: 12),
          HomeSkeletonRail(
            height: _chipHeight,
            width: 88,
            gap: 8,
            padding: horizontalPadding,
          ),
        ] else if (visibleGroups.isNotEmpty) ...[
          const SizedBox(height: 12),
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [0, 0.85, 1],
              colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00000000)],
            ).createShader(bounds),
            child: SizedBox(
              height: _chipHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                itemCount: visibleGroups.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => _GroupChip(
                  group: visibleGroups[index],
                  hidden: hidden,
                  selected: selectedFavGrp.any(
                    (g) =>
                        favoriteGroupKey(g.name) ==
                        favoriteGroupKey(visibleGroups[index].name),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _GroupChip extends ConsumerWidget {
  const _GroupChip({
    required this.group,
    required this.hidden,
    required this.selected,
  });

  final FavoriteGroup group;
  final Set<String> hidden;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FButton(
      variant: selected ? .primary : .outline,
      mainAxisSize: .min,
      onPress: () =>
          ref.read(favoritePageProvider.notifier).toggleGroupName(group.name),
      prefix: selected ? const Icon(FLucideIcons.check, size: 13) : null,
      style: .delta(
        contentStyle: FButtonContentStyleDelta.delta(
          constraints: const BoxConstraints(minHeight: 34),
          padding: EdgeInsetsGeometryDelta.value(
            const EdgeInsets.symmetric(horizontal: 14),
          ),
        ),
      ),
      child: Text(favoriteGroupLabel(group, hidden)),
    );
  }
}

/// Inline group creation for the desktop shelves row's "New Shelf", persisted
/// through the favorites provider (unlike the legacy dialog's state-only add).
/// Mobile creates tags in the Manage sheet instead.
Future<void> showCreateFavoriteGroupDialog(
  BuildContext context,
  WidgetRef ref,
) => _showNewTagDialog(context, ref);

Future<void> _showNewTagDialog(BuildContext context, WidgetRef ref) async {
  final controller = TextEditingController();
  try {
    final name = await showMiruDialog<String>(
      context: context,
      title: Text('common.new_tag'.i18n),
      body: FTextField(
        control: .managed(controller: controller),
        label: Text('favorite.add_new_group'.i18n),
        hint: 'favorite.enter_group_name'.i18n,
        onSubmit: (value) => Navigator.of(context).pop(controller.text.trim()),
      ),
      actions: [
        FButton(
          variant: .ghost,
          onPress: () => Navigator.of(context).pop(),
          child: Text('common.cancel'.i18n),
        ),
        FButton(
          onPress: () => Navigator.of(context).pop(controller.text.trim()),
          child: Text('common.confirm'.i18n),
        ),
      ],
    );
    if (name == null || name.isEmpty) return;
    await ref.read(favoritePageProvider.notifier).createFavoriteGroup(name);
  } finally {
    controller.dispose();
  }
}
