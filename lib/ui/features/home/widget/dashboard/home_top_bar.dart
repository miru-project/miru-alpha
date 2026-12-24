import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/home_trending_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/connection/backend_connection_title.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/core/scaffold/snapsheet_header.dart';

/// Pinned title bar: same [SnapSheetHeader] as the other tabs, over an opaque
/// hairline-backed surface so content scrolls beneath it.
class HomeTopBar extends ConsumerWidget {
  const HomeTopBar({super.key});

  /// Pinned extent; [HomeViewMobile] sizes its sliver header with it.
  static const double extent = SnapSheetHeader.tabExtent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    return Container(
      height: extent,
      color: colors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SnapSheetHeader(
            title: 'common.home'.i18n,
            // Right 0: the action's own 12 is the gutter.
            padding: const EdgeInsets.only(
              left: kPageGutter,
              bottom: SnapSheetHeader.tabBottom,
            ),
            // `Connecting + server:port` slides up into `Home` once the core
            // answers; scales down when the endpoint is long.
            titleBuilder: (title) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: BackendConnectionTitle(title: title),
            ),
            suffix: [
              FTappable(
                onPress: () => context.push('/search/input'),
                semanticsLabel: 'common.search_globally'.i18n,
                child: SizedBox.square(
                  dimension: 44,
                  child: Icon(
                    FLucideIcons.search,
                    size: 20,
                    color: colors.foreground,
                  ),
                ),
              ),
            ],
          ),
          // Overlaid: takes no layout space, ends on the page gutter.
          Positioned(
            left: kPageGutter,
            right: kPageGutter,
            bottom: 0,
            height: 0.5,
            child: ColoredBox(color: colors.border),
          ),
        ],
      ),
    );
  }
}

/// Reloads every source the dashboard reads: extension catalogue, library
/// lists and the trending cache. Run by the home pull-to-refresh gesture —
/// there is no manual sheet; the local library data keeps itself current
/// because its writers update the providers directly.
Future<void> refreshDashboard(WidgetRef ref) async {
  await ref.read(extensionPageProvider.notifier).reloadRepos();
  await ref.read(favoritePageProvider.notifier).refreshFavoritesAndGroup();
  ref.invalidate(historyPageProvider);
  await ref.read(homeTrendingProvider.notifier).refresh();
  showSimpleToast('common.force_refresh_success'.i18n);
}
