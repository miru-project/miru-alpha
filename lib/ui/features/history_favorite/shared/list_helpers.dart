import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// The packages the user toggled hidden in /search (the card's eye
/// button). Watch this — never `MiruSettings.getSettingSync` — so the
/// surface reacts to the toggle. Hidden extensions are hidden everywhere,
/// not just in the search tab.
Set<String> watchHiddenExtensions(WidgetRef ref) =>
    ref.watch(searchPageProvider.select((s) => s.hiddenExtensions));

/// The [group]'s favorites that don't belong to a hidden extension.
List<Favorite> visibleGroupFavorites(FavoriteGroup group, Set<String> hidden) =>
    group.favorites.where((f) => !hidden.contains(f.package)).toList();

/// A favorite-tag chip disappears only when every favorite in it belongs
/// to a hidden extension. An empty tag is the user's own — keep it.
bool tagVisible(FavoriteGroup group, Set<String> hidden) =>
    group.favorites.isEmpty ||
    group.favorites.any((f) => !hidden.contains(f.package));

/// Looks up the [ExtensionMeta] for [package] from the loaded extension list.
ExtensionMeta? findMeta(WidgetRef ref, String package) {
  return ref
      .read(extensionPageProvider)
      .metaData
      .where((e) => e.packageName == package)
      .firstOrNull;
}

/// Navigates to the detail page for the given [meta] and [url].
void openDetail(BuildContext context, ExtensionMeta meta, String url) {
  context.push(
    '/search/single/detail',
    extra: DetailParam(meta: meta, url: url),
  );
}

/// Series page of [history]; says so when its extension is gone.
void openHistoryDetail(BuildContext context, WidgetRef ref, History history) {
  final meta = findMeta(ref, history.package);
  if (meta == null) {
    showSimpleToast('common.package_not_found'.i18n);
    return;
  }
  // detailUrl = series page; url = the episode's watch URL.
  openDetail(context, meta, history.detailUrl);
}

/// Drops [history]'s whole series, with an undo toast. The DB delete waits
/// for the toast's window.
void removeHistorySeries(
  WidgetRef ref,
  History history, {
  required String message,
}) {
  final notifier = ref.read(historyPageProvider.notifier);
  notifier.removeSeriesDeferred(history);
  showUndoToast(
    title: message,
    icon: FLucideIcons.trash2,
    duration: kHistoryUndoWindow,
    onUndo: () => notifier.undoSeriesRemoval(historySeriesKey(history)),
  );
}

/// Opens a confirmation dialog and calls [onConfirm] when the user agrees.
Future<void> showDeleteConfirmDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String title,
  required String body,
  required VoidCallback onConfirm,
}) async {
  final confirmed = await showMiruDialog<bool>(
    context: context,
    title: Text(title),
    body: Text(body),
    actions: [
      FButton(
        variant: FButtonVariant.secondary,
        onPress: () => Navigator.pop(context, false),
        child: Text('common.cancel'.i18n),
      ),
      FButton(
        variant: FButtonVariant.destructive,
        onPress: () => Navigator.pop(context, true),
        child: Text('common.delete'.i18n),
      ),
    ],
  );
  if (confirmed == true) onConfirm();
}

/// Confirms, then removes [favorite]; a failed delete is toasted.
Future<void> confirmRemoveFavorite(
  BuildContext context,
  WidgetRef ref,
  Favorite favorite,
) => showDeleteConfirmDialog(
  context: context,
  ref: ref,
  title: 'common.remove_favorite'.i18n,
  body: 'favorite.remove_favorite_confirm'.i18n,
  onConfirm: () async {
    final removed = await ref
        .read(favoritePageProvider.notifier)
        .deleteFavorite(favorite);
    if (!removed && context.mounted) {
      showSimpleToast('favorite.remove_favorite_failed'.i18n);
    }
  },
);

/// Drops [favorite] with an undo toast instead of a dialog, for paths that
/// already took two steps. The DB delete waits for the toast's window.
void removeFavoriteWithUndo(WidgetRef ref, Favorite favorite) {
  final notifier = ref.read(favoritePageProvider.notifier);
  notifier.deleteFavoriteDeferred(favorite);
  showUndoToast(
    title: 'favorite.removed'.i18n,
    icon: FLucideIcons.heartMinus,
    duration: kFavoriteUndoWindow,
    onUndo: () => notifier.undoFavoriteDelete(favorite),
  );
}

/// One entry in a [showActionsSheet] bottom sheet.
class SheetAction {
  const SheetAction({
    required this.label,
    required this.icon,
    required this.onPress,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPress;

  /// Tints the icon with the destructive colour for actions that remove data.
  final bool destructive;
}

/// Opens a bottom sheet listing [actions] that apply to [title].
///
/// Each row closes the sheet before running its handler, so the handler can
/// navigate or raise a dialog without the sheet still sitting underneath it.
void showActionsSheet({
  required BuildContext context,
  required String title,
  required List<SheetAction> actions,
}) {
  showFSheet(
    context: context,
    side: .btt,
    builder: (context) => MiruCard(
      child: Padding(
        padding: const EdgeInsets.only(
          top: 10,
          left: 10,
          right: 10,
          bottom: 20,
        ),
        child: FTileGroup(
          label: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(title),
          ),
          children: [
            for (final action in actions)
              FTile(
                prefix: Icon(
                  action.icon,
                  color: action.destructive
                      ? context.theme.colors.destructive
                      : null,
                ),
                title: Text(action.label),
                onPress: () {
                  Navigator.pop(context);
                  action.onPress();
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// Opens a bottom sheet with a single "remove" action.
void showRemoveSheet({
  required BuildContext context,
  required String title,
  required String actionLabel,
  required IconData actionIcon,
  required VoidCallback onRemove,
  bool destructive = false,
}) {
  showActionsSheet(
    context: context,
    title: title,
    actions: [
      SheetAction(
        label: actionLabel,
        icon: actionIcon,
        onPress: onRemove,
        destructive: destructive,
      ),
    ],
  );
}
