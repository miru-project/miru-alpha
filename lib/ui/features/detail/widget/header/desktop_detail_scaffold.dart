import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/header/desktop_detail_header.dart';

/// Desktop detail shell for every phase (loading / error / loaded): header +
/// body, with page shortcuts (Alt+← back, [ / ] prev / next, F5 / Ctrl+R
/// refresh).
class DesktopDetailScaffold extends ConsumerWidget {
  const DesktopDetailScaffold({
    super.key,
    required this.meta,
    required this.items,
    required this.index,
    required this.detailUrl,
    required this.title,
    required this.child,
  });

  final ExtensionMeta meta;
  final List<ExtensionListItem>? items;
  final int index;
  final String detailUrl;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nav = DetailPager(
      meta: meta,
      items: items,
      index: index,
      detailUrl: detailUrl,
    );
    final prev = nav.neighbor(false);
    final next = nav.neighbor(true);
    return MiruScaffold.desktop(
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () {
            if (context.canPop()) context.pop();
          },
          const SingleActivator(LogicalKeyboardKey.bracketLeft): () {
            if (prev != null) nav.goTo(context, prev);
          },
          const SingleActivator(LogicalKeyboardKey.bracketRight): () {
            if (next != null) nav.goTo(context, next);
          },
          const SingleActivator(LogicalKeyboardKey.f5): () => nav.refresh(ref),
          const SingleActivator(LogicalKeyboardKey.keyR, control: true): () =>
              nav.refresh(ref),
        },
        child: Focus(
          autofocus: true,
          child: Column(
            children: [
              DesktopDetailHeader(nav: nav, title: title),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Result-list walking + refresh for the desktop header and shortcuts.
class DetailPager {
  const DetailPager({
    required this.meta,
    required this.items,
    required this.index,
    required this.detailUrl,
  });

  final ExtensionMeta meta;
  final List<ExtensionListItem>? items;
  final int index;
  final String detailUrl;

  bool get hasList => (items?.length ?? 0) > 1;

  ExtensionListItem? neighbor(bool next) {
    final list = items;
    if (list == null) return null;
    final i = index + (next ? 1 : -1);
    if (i < 0 || i >= list.length) return null;
    return list[i];
  }

  void goTo(BuildContext context, ExtensionListItem item) {
    context.pushReplacement(
      '/search/single/detail',
      extra: DetailParam(
        meta: meta,
        url: item.url,
        items: items,
        index: items!.indexOf(item),
      ),
    );
  }

  /// Route phase still loading/failed → re-run the fetch; loaded → refresh
  /// from the extension.
  Future<void> refresh(WidgetRef ref) async {
    final fetch = fetchDetailProvider(meta.packageName, detailUrl);
    final s = ref.read(fetch);
    if (s.isLoading) return;
    if (s.hasError) {
      ref.invalidate(fetch);
      return;
    }
    final detail = detialProvider(detailUrl, meta: meta);
    if (ref.read(detail).refreshing) return;
    // failure: toasted by the notifier
    final ok = await ref.read(detail.notifier).refreshFromExtension();
    if (ok) showSimpleToast('detail.refreshed'.i18n, 2);
  }
}
