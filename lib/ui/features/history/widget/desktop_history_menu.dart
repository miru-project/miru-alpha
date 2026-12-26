import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/watch/history_session.dart';

/// Primary press of a row or a cover, as on the phone.
void resumeHistory(BuildContext context, WidgetRef ref, History item) =>
    openHistoryWatchSession(context: context, ref: ref, history: item);

/// One menu behind both the ⋯ button and a right-click.
List<FItemGroupMixin> desktopHistoryMenu(
  BuildContext context,
  WidgetRef ref, {
  required History item,
  required ExtensionMeta? source,
  required VoidCallback close,
}) {
  final destructive = context.theme.colors.destructive;
  VoidCallback then(VoidCallback action) => () {
    close();
    action();
  };
  return [
    FItemGroup(
      children: [
        FItem(
          prefix: const Icon(FLucideIcons.play),
          title: Text('home.resume'.i18n),
          enabled: source != null,
          onPress: then(() => resumeHistory(context, ref, item)),
        ),
        FItem(
          prefix: const Icon(FLucideIcons.info),
          title: Text('history_tools.go_to_detail'.i18n),
          enabled: source != null,
          onPress: then(() => openHistoryDetail(context, ref, item)),
        ),
        FItem(
          prefix: source == null
              ? const Icon(FLucideIcons.puzzle)
              : ExtensionIcon(meta: source, size: 16),
          title: Text('favorite.go_to_source'.i18n),
          enabled: source != null,
          onPress: then(
            () => context.push(
              '/search/single',
              extra: SearchPageParam(meta: source!),
            ),
          ),
        ),
      ],
    ),
    FItemGroup(
      children: [
        FItem(
          prefix: Icon(FLucideIcons.trash2, color: destructive),
          title: Text(
            'history_tools.remove'.i18n,
            style: TextStyle(color: destructive),
          ),
          onPress: then(
            () => removeHistorySeries(
              ref,
              item,
              message: 'history_tools.removed'.i18n,
            ),
          ),
        ),
      ],
    ),
  ];
}
