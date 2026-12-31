import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/ui/features/search/widget/directory_source_card.dart';
import 'package:miru_alpha/ui/features/search/widget/extension_load_status.dart';
import 'package:miru_alpha/ui/features/search/widget/pinned_extensions_strip.dart';
import 'package:miru_alpha/ui/features/search/widget/search_results_body.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// One per-source shelf: header (icon, name, live status, rail arrows,
/// Open source) + body by state — skeleton rail / result rail / nothing
/// (empty) / one-line error with Retry.
class SearchSourceSection extends HookConsumerWidget {
  const SearchSourceSection({
    super.key,
    required this.source,
    required this.query,
  });

  final SourceResults source;
  final String query;

  static const double _gap = 16;
  static const double _liftRoom = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = source.meta;
    final snap = source.snapshot;
    final colors = context.theme.colors;
    final typo = context.theme.typography.body;
    final scroll = useScrollController();
    final canBack = useState(false);
    final canForward = useState(false);

    void syncArrows() {
      if (!scroll.hasClients) {
        canBack.value = false;
        canForward.value = false;
        return;
      }
      final p = scroll.position;
      canBack.value = p.pixels > 1;
      canForward.value = p.pixels < p.maxScrollExtent - 1;
    }

    useEffect(() {
      scroll.addListener(syncArrows);
      return () => scroll.removeListener(syncArrows);
    }, [scroll]);
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) syncArrows();
      });
      return null;
    });

    void page(int dir) {
      if (!scroll.hasClients) return;
      final p = scroll.position;
      final target = (p.pixels + dir * p.viewportDimension * 0.85).clamp(
        0.0,
        p.maxScrollExtent,
      );
      scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }

    void openSource() {
      if (extensionLoadState(meta)?.failed ?? false) {
        showExtensionError(context, meta);
        return;
      }
      context.push(
        '/search/single',
        extra: SearchPageParam(meta: meta, query: query),
      );
    }

    void retry() => ref.invalidate(
      fetchExtensionSearchLatestProvider(meta.packageName, 1, query: query),
    );

    final kind = directorySourceTypeLabel(meta.type);
    final items = snap.value ?? const <ExtensionListItem>[];
    final muted = typo.sm.copyWith(color: colors.mutedForeground);

    // status phrase beside the name
    final Widget status = switch (snap) {
      AsyncLoading() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(dimension: 12, child: FCircularProgress()),
          const SizedBox(width: 6),
          Text('search.source_searching'.fill({'kind': kind}), style: muted),
        ],
      ),
      AsyncError() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(FLucideIcons.circleAlert, size: 14, color: colors.destructive),
          const SizedBox(width: 6),
          Text(
            'search.source_failed'.i18n,
            style: typo.sm.copyWith(color: colors.destructive),
          ),
        ],
      ),
      _ => Text(
        items.isEmpty
            ? '$kind · ${'search.no_results_short'.i18n}'
            : (items.length == 1
                      ? 'search.source_results_one'
                      : 'search.source_results')
                  .fill({'kind': kind, 'count': '${items.length}'}),
        style: muted,
      ),
    };

    final header = SizedBox(
      height: 36,
      child: Row(
        children: [
          RailSourceIcon(meta: meta, size: 20),
          const SizedBox(width: 10),
          // one flex group: name shrinks first, actions stay at the end
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    meta.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.md.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.foreground,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                status,
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (snap is AsyncError)
            FButton(
              variant: .outline,
              size: .sm,
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.rotateCw),
              onPress: retry,
              child: Text('search.retry'.i18n),
            ),
          if (items.isNotEmpty && (canBack.value || canForward.value)) ...[
            _ArrowButton(
              icon: FLucideIcons.chevronLeft,
              tip: 'search.scroll_back'.i18n,
              onPress: canBack.value ? () => page(-1) : null,
            ),
            _ArrowButton(
              icon: FLucideIcons.chevronRight,
              tip: 'search.scroll_forward'.i18n,
              onPress: canForward.value ? () => page(1) : null,
            ),
          ],
          const SizedBox(width: 4),
          FButton(
            variant: .ghost,
            size: .sm,
            mainAxisSize: .min,
            onPress: openSource,
            suffix: const Icon(FLucideIcons.arrowRight),
            child: Text('search.open_source'.i18n),
          ),
        ],
      ),
    );

    final railHeight = DesktopResultCard.heightForWidth(kSearchRailCardWidth);
    final Widget body = switch (snap) {
      AsyncLoading() => SizedBox(
        height: railHeight,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: Row(
              children: [
                for (var i = 0; i < 8; i++) ...[
                  const DesktopResultCardSkeleton(width: kSearchRailCardWidth),
                  const SizedBox(width: _gap),
                ],
              ],
            ),
          ),
        ),
      ),
      AsyncError(:final error) => Padding(
        padding: const EdgeInsets.only(left: 30),
        child: FTooltip(
          tipBuilder: (_, _) => ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text('$error'),
          ),
          child: Text(
            '$error',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typo.xs.copyWith(color: colors.mutedForeground),
          ),
        ),
      ),
      _ when items.isEmpty => const SizedBox.shrink(),
      _ => SizedBox(
        height: railHeight + _liftRoom + 4,
        child: _EdgeFade(
          start: canBack.value,
          end: canForward.value,
          child: ListView.separated(
            controller: scroll,
            scrollDirection: Axis.horizontal,
            // room for the hover lift + shadow inside the fade mask
            padding: const EdgeInsets.only(top: _liftRoom, bottom: 4),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: _gap),
            itemBuilder: (context, index) => DesktopResultCard(
              key: ValueKey(items[index].url),
              width: kSearchRailCardWidth,
              title: items[index].title,
              cover: items[index].cover,
              onTap: () => pushDetail(
                context,
                DetailParam(
                  meta: meta,
                  url: items[index].url,
                  items: items,
                  index: index,
                ),
              ),
            ),
          ),
        ),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topLeft,
              children: [...previous, ?current],
            ),
            child: KeyedSubtree(
              key: ValueKey(switch (snap) {
                AsyncLoading() => 'loading',
                AsyncError() => 'error',
                _ => items.isEmpty ? 'empty' : 'data',
              }),
              child: Padding(
                padding: EdgeInsets.only(
                  top: snap is AsyncLoading
                      ? 8
                      : snap is AsyncError
                      ? 2
                      : 0,
                ),
                child: body,
              ),
            ),
          ),
        ),
        SizedBox(height: items.isEmpty && snap is! AsyncLoading ? 16 : 24),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.tip, this.onPress});
  final IconData icon;
  final String tip;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => FTooltip(
    tipBuilder: (_, _) => Text(tip),
    child: FButton.icon(
      variant: .ghost,
      size: .sm,
      onPress: onPress,
      child: Icon(icon),
    ),
  );
}

/// Fades the rail's leading / trailing 40px when more tiles lie that way.
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({
    required this.start,
    required this.end,
    required this.child,
  });
  final bool start;
  final bool end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!start && !end) return child;
    return LayoutBuilder(
      builder: (context, c) {
        final f = (40 / c.maxWidth).clamp(0.0, 0.5);
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => LinearGradient(
            colors: [
              start ? const Color(0x00000000) : const Color(0xFF000000),
              const Color(0xFF000000),
              const Color(0xFF000000),
              end ? const Color(0x00000000) : const Color(0xFF000000),
            ],
            stops: [0, f, 1 - f, 1],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}
