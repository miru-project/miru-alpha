import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/home_banner_model.dart';
import 'package:miru_alpha/model/home_trending_model.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/home/home_trending_provider.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_trending_rail.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_filter.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_shelf.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Trending shelf. A poster searches the installed
/// sources for its title, so it leads to something playable.
class HomeDesktopTrending extends ConsumerWidget {
  const HomeDesktopTrending({super.key});

  /// Whether [format] belongs under the top bar's media [type].
  static bool matches(HomeBannerFormat format, ExtensionType type) =>
      switch (type) {
        ExtensionType.all => true,
        ExtensionType.manga => format == HomeBannerFormat.manga,
        ExtensionType.bangumi => format != HomeBannerFormat.manga,
        _ => false,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = watchHomeType(ref);
    // the catalogues carry no novels
    if (type == ExtensionType.fikushon) return const SizedBox.shrink();
    final mixed = ref.watch(homeTrendingProvider);
    final typed = ref.watch(homeTypedTrendingProvider(type));
    // the mixed list answers the switch at once; the type's own ranking
    // replaces it when it lands
    final items =
        typed.value ??
        [
          for (final item in mixed.value ?? const <HomeTrendingItem>[])
            if (matches(item.format, type)) item,
        ];

    return HomeDesktopShelf(
      title: 'home.trending'.i18n,
      resetKey: (type, ref.watch(homeTrendingSourceProvider)),
      action: const HomeTrendingSourcePicker(),
      placeholder: items.isNotEmpty
          ? null
          : mixed.isLoading || typed.isLoading
          ? const HomeShelfSkeleton()
          : mixed.hasError || typed.hasError
          ? HomeTrendingError(error: mixed.error ?? typed.error)
          : HomeEmpty(text: 'home.trending_empty'.i18n),
      textHeight: MediaQuery.textScalerOf(context)
          .scale(DesktopResultCard.textBlockHeightWithMeta),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        return FTooltip(
          key: ValueKey(item.id),
          tipBuilder: (_, _) => Text('home.find_in_sources'.i18n),
          child: DesktopResultCard(
            growWithText: true,
            title: item.title,
            cover: item.cover,
            subtitle: [
              item.format.i18nKey.i18n,
              if (item.score case final score?) '★ ${score.toStringAsFixed(1)}',
            ].join('  ·  '),
            onTap: () => context.push('/search', extra: item.title),
          ),
        );
      },
    );
  }
}
