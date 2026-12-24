import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/home_banner_model.dart';
import 'package:miru_alpha/model/home_trending_model.dart';
import 'package:miru_alpha/provider/home/home_trending_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_poster_rail.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/tracking/tmdb.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// "Trending" — the selected catalogue's trending list (AniList or TMDB,
/// the sources the desktop banner also offers). The header's source picker
/// swaps the catalogue; a poster opens its page on that catalogue, the only
/// destination this data has. No rank badges — only the score chip.
class HomeTrendingRail extends ConsumerWidget {
  const HomeTrendingRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trending = ref.watch(homeTrendingProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
          child: HomeSectionHeader(
            title: 'home.trending'.i18n,
            trailing: const HomeTrendingSourcePicker(),
          ),
        ),
        const SizedBox(height: 12),
        // Riverpod reports a failed build as AsyncLoading carrying the error,
        // so the branch is chosen by shape rather than AsyncValue.when.
        if (trending.hasError)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
            child: HomeTrendingError(error: trending.error),
          )
        else if (trending.isLoading)
          const _TrendingSkeleton()
        else
          _TrendingData(items: trending.value ?? const []),
      ],
    );
  }
}

/// Source picker in the header's action slot: forui popover menu, one row
/// per catalogue with its media kinds, check on the active one.
class HomeTrendingSourcePicker extends HookConsumerWidget {
  const HomeTrendingSourcePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(homeTrendingSourceProvider);
    final controller = useFPopoverController();
    return FPopoverMenu(
      control: .managed(controller: controller),
      // Right edges aligned: the trigger sits on the page gutter.
      menuAnchor: .topRight,
      childAnchor: .bottomRight,
      menu: [
        FItemGroup(
          children: [
            for (final option in HomeBannerSource.values)
              FItem(
                selected: option == source,
                title: Text(option.label),
                subtitle: Text(
                  option.formats.map((f) => f.i18nKey.i18n).join(' · '),
                ),
                suffix: option == source
                    ? const Icon(FLucideIcons.check)
                    : null,
                onPress: () {
                  controller.hide();
                  ref.read(homeTrendingSourceProvider.notifier).select(option);
                },
              ),
          ],
        ),
      ],
      child: HomeSectionAction(
        label: 'extension.source'.i18n.fill({'name': source.label}),
        icon: FLucideIcons.chevronDown,
        onPress: controller.toggle,
      ),
    );
  }
}

/// Failure state: TMDB without a key gets the key hint and a way to the
/// setting; anything else is "unreachable" plus retry.
class HomeTrendingError extends ConsumerWidget {
  const HomeTrendingError({super.key, required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(homeTrendingSourceProvider);
    if (error is TmdbApiKeyMissingException) {
      return HomeEmpty(
        icon: FLucideIcons.keyRound,
        text: 'home.banner.no_key'.i18n,
        action: FButton(
          variant: .outline,
          mainAxisSize: .min,
          onPress: () => context.push('/settings/general'),
          child: Text('common.settings'.i18n),
        ),
      );
    }
    return HomeEmpty(
      text: 'home.trending_offline'.i18n.fill({'source': source.label}),
      action: FButton(
        variant: .outline,
        mainAxisSize: .min,
        onPress: () => ref.read(homeTrendingProvider.notifier).refresh(),
        child: Text('search.retry'.i18n),
      ),
    );
  }
}

/// The loaded catalogue: poster rail with score chips.
class _TrendingData extends StatelessWidget {
  const _TrendingData({required this.items});

  static const _maxCards = 10;

  final List<HomeTrendingItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
        child: HomeEmpty(text: 'home.trending_empty'.i18n),
      );
    }
    final shown = items.length < _maxCards ? items.length : _maxCards;
    return HomePosterRail(
      itemCount: shown,
      builder: (context, index) {
        final item = items[index];
        return HomePosterCard(
          key: ValueKey(item.id),
          title: item.title,
          cover: item.cover,
          overlay: item.score == null
              ? null
              : HomeChip(
                  icon: FLucideIcons.star,
                  // One decimal, like the mockup's badge.
                  label: item.score!.toStringAsFixed(1),
                ),
          subtitle: item.format.i18nKey.i18n,
          onTap: () => _open(item),
        );
      },
    );
  }

  Future<void> _open(HomeTrendingItem item) async {
    final url = item.externalUrl;
    if (url == null) return;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      showSimpleToast('common.error'.i18n);
    }
  }
}

/// Three inset placeholders while the catalogue request is in flight.
class _TrendingSkeleton extends StatelessWidget {
  const _TrendingSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return SizedBox(
      height: kHomePosterRailHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, _) => Container(
          width: kHomePosterWidth,
          height: kHomePosterWidth * 3 / 2,
          decoration: BoxDecoration(
            color: colors.muted,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.border),
          ),
        ),
      ),
    );
  }
}
