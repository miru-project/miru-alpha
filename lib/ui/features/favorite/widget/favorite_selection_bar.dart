import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/favorite_selection_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Batch actions, in the nav bar's place while titles are being selected:
/// what is selected on the left, what to do with it on the right.
class FavoriteSelectionBar extends HookConsumerWidget {
  const FavoriteSelectionBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticked = ref.watch(favoriteSelectionProvider) ?? const <Favorite>{};
    final shown = ref.watch(
      favoritePageProvider.select((s) => s.filteredFavorites),
    );
    final selection = ref.read(favoriteSelectionProvider.notifier);
    final busy = useState(false);
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    final hidden = ticked.difference(shown.toSet()).length;
    final allTicked = shown.isNotEmpty && ticked.containsAll(shown);
    final idle = ticked.isNotEmpty && !busy.value;

    Future<void> tags() async {
      final saved = await showFavoriteTagsSheet(
        context,
        ticked.toList(),
        confirm: true,
      );
      if (saved ?? false) selection.stop();
    }

    Future<void> remove() async {
      final confirmed = await showMiruDialog<bool>(
        context: context,
        title: Text(
          ticked.length == 1
              ? 'favorite.remove_one_title'.i18n
              : 'favorite.remove_count_title'.i18n.fill({
                  'count': '${ticked.length}',
                }),
        ),
        body: Text(
          [
            'favorite.remove_count_body'.i18n,
            if (hidden > 0)
              'favorite.selected_hidden'.i18n.fill({'count': '$hidden'}),
          ].join('\n'),
        ),
        actions: [
          Builder(
            builder: (context) => FButton(
              variant: .outline,
              onPress: () => Navigator.of(context).pop(false),
              child: Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('common.cancel'.i18n),
                ),
              ),
            ),
          ),
          Builder(
            builder: (context) => FButton(
              variant: .destructive,
              onPress: () => Navigator.of(context).pop(true),
              child: Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_removeLabel(ticked.length)),
                ),
              ),
            ),
          ),
        ],
      );
      if (confirmed != true) return;
      busy.value = true;
      final failed = await ref
          .read(favoritePageProvider.notifier)
          .deleteFavorites(ticked);
      if (context.mounted) busy.value = false;
      // What couldn't be removed stays ticked, ready for another try.
      if (failed.isEmpty) selection.stop();
      showSimpleToast(
        failed.isEmpty
            ? 'favorite.removed'.i18n
            : 'favorite.remove_favorite_failed'.i18n,
      );
    }

    final nav = context.theme.bottomNavigationBarStyle;
    return DefaultTextStyle(
      style: typography.body.xs.copyWith(color: colors.mutedForeground),
      child: DecoratedBox(
        decoration: nav.decoration,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            // The nav bar's own box, so nothing jumps when they swap.
            padding: nav.padding.add(
              EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom * 2 / 3,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hidden > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      kPageGutter,
                      6,
                      kPageGutter,
                      2,
                    ),
                    child: Text(
                      'favorite.selected_hidden'.i18n.fill({
                        'count': '$hidden',
                      }),
                      textAlign: TextAlign.center,
                    ),
                  ),
                Row(
                  children: [
                    _BarAction(
                      icon: allTicked
                          ? FLucideIcons.listX
                          : FLucideIcons.listChecks,
                      label: allTicked
                          ? 'common.deselect_all'.i18n
                          : 'common.select_all'.i18n,
                      onPress: shown.isEmpty || busy.value
                          ? null
                          : () => selection.toggleAll(shown),
                    ),
                    _BarAction(
                      icon: FLucideIcons.tag,
                      label: 'favorite.tags'.i18n,
                      onPress: idle ? tags : null,
                    ),
                    _BarAction(
                      icon: FLucideIcons.heartMinus,
                      label: _removeLabel(ticked.length),
                      color: colors.destructive,
                      busy: busy.value,
                      onPress: idle ? remove : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _removeLabel(int count) => count == 0
      ? 'common.remove'.i18n
      : 'favorite.remove_count'.i18n.fill({'count': '$count'});
}

/// Drawn like a nav item (icon over label), but a button: it acts, it is
/// never the selected one.
class _BarAction extends StatelessWidget {
  const _BarAction({
    required this.icon,
    required this.label,
    required this.onPress,
    this.color,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final bool busy;

  /// Null: greyed out.
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final item = theme.bottomNavigationBarStyle.itemStyle;
    final tone = color ?? theme.colors.foreground;
    return Expanded(
      child: FTappable(
        behavior: HitTestBehavior.opaque,
        semanticsLabel: label,
        excludeSemantics: true,
        onPress: onPress,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: onPress == null && !busy ? 0.4 : 1,
          child: Padding(
            padding: item.padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: busy
                      ? const Center(child: FCircularProgress())
                      : Icon(icon, size: 22, color: tone),
                ),
                SizedBox(height: item.spacing),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.xs3.copyWith(
                    color: tone,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
