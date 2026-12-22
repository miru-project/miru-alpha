import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_continue.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_feed.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_filter.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_trending.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Page gutter (the shell scaffold adds its own 12) and widest column.
const kDesktopHomeGutter = 12.0;
const kDesktopHomeMaxWidth = 1440.0;
const kDesktopSectionGap = 40.0;

/// Desktop home: stage + queue to resume, then favorites and trending as
/// paged shelves. Sized so the first two fit a 1300x800 window.
class HomeDesktopDashboard extends HookConsumerWidget {
  const HomeDesktopDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = watchHomeType(ref);
    final controller = useScrollController();
    final shown = useRef(type);
    // another type is another page: start at its top
    useEffect(() {
      if (shown.value == type) return null;
      shown.value = type;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (controller.hasClients) controller.jumpTo(0);
      });
      return null;
    }, [type]);
    final loading =
        ref.watch(historyPageProvider.select((s) => s.loading)) ||
        ref.watch(favoritePageProvider.select((s) => s.loading));
    // novels have no trending shelf: without own titles nothing is left
    final blank =
        type == ExtensionType.fikushon &&
        !loading &&
        watchHomeHistory(ref).isEmpty &&
        watchHomeFavorites(ref).isEmpty;
    if (blank) return _NothingOfType(type: type);

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        controller: controller,
        key: const PageStorageKey('HomeDesktopDashboardScroll'),
        padding: EdgeInsets.symmetric(
          vertical: 20,
          horizontal: math.max(
            kDesktopHomeGutter,
            (constraints.maxWidth - kDesktopHomeMaxWidth) / 2,
          ),
        ),
        // each section owns its bottom gap: a hidden one leaves no hole
        children: const [
          HomeDesktopContinue(),
          HomeDesktopFeed(),
          HomeDesktopTrending(),
        ],
      ),
    );
  }
}

/// One state for the whole page instead of an empty box per section.
class _NothingOfType extends ConsumerWidget {
  const _NothingOfType({required this.type});

  final ExtensionType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            extensionTypeIcon(type),
            size: 32,
            color: t.colors.mutedForeground,
          ),
          const SizedBox(height: 12),
          Text(
            'home.type_empty'.fill({'type': searchExtensionTypeLabel(type)}),
            style: t.typography.body.lg.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'home.type_empty_hint'.i18n,
            style: t.typography.body.sm.copyWith(
              color: t.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              FButton(
                mainAxisSize: .min,
                onPress: () => context.push('/extension'),
                child: Text('home.favorites_empty_cta'.i18n),
              ),
              FButton(
                variant: .outline,
                mainAxisSize: .min,
                onPress: () => ref
                    .read(homeDashboardProvider.notifier)
                    .setType(ExtensionType.all),
                child: Text('home.show_all_types'.i18n),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
