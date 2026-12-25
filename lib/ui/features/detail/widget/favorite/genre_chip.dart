import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';

class GenreChip extends HookConsumerWidget {
  const GenreChip({
    super.key,
    required this.genre,
    required this.title,
    required this.mine,
  });

  final String genre;
  final FavoriteTitle title;

  /// Also one of the user's tags on this title.
  final bool mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final popover = useFPopoverController();
    List<ContextMenuAction> actions() => [
      ContextMenuAction(
        label: 'detail.genre_search'.fill({'source': title.meta.name}),
        icon: FLucideIcons.search,
        onPress: () => context.push(
          '/search/single',
          extra: SearchPageParam(query: genre, meta: title.meta),
        ),
      ),
      ContextMenuAction(
        label: mine ? 'detail.genre_untag'.i18n : 'detail.genre_tag'.i18n,
        icon: mine ? FLucideIcons.tagX : FLucideIcons.tag,
        onPress: () => title.setTag(ref, genre, on: !mine),
      ),
    ];
    Widget pill(VoidCallback open) => Semantics(
      selected: mine,
      child: SearchPill(
        label: genre,
        selected: false,
        leading: mine ? const Icon(FLucideIcons.tag, size: 12) : null,
        onTap: open,
      ),
    );

    if (DeviceUtil.isMobileLayout(context)) {
      return ContextMenuRegion(
        label: genre,
        actions: actions,
        builder: (context, open) => GestureDetector(
          onLongPress: open,
          child: ContextMenuTarget(child: pill(open)),
        ),
      );
    }
    return FPopoverMenu(
      control: .managed(controller: popover),
      menuAnchor: .topLeft,
      childAnchor: .bottomLeft,
      menu: [
        FItemGroup(
          children: contextMenuItems(context, actions(), close: popover.hide),
        ),
      ],
      child: pill(popover.toggle),
    );
  }
}
