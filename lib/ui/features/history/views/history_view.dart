import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/empty_state.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/views/history_mobile_view.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key, this.type});

  /// Optional type filter applied on load (e.g. `/home/history?type=media.manga`).
  final ExtensionType? type;

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  @override
  void initState() {
    super.initState();
    _applyTypeFilter();
  }

  @override
  void didUpdateWidget(covariant HistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-pushes of `/home/history?type=...` reuse this element because the
    // page key is unchanged, so `initState` will not run again.
    if (oldWidget.type != widget.type) _applyTypeFilter();
  }

  void _applyTypeFilter() {
    final type = widget.type;
    if (type != null) {
      Future.microtask(() {
        if (mounted) ref.read(historyBrowseProvider.notifier).setType(type);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DeviceUtil.deviceWidget(
      context: context,
      desktop: const _HistoryDesktopView(),
      mobile: const HistoryMobileView(),
    );
  }
}

class _HistoryDesktopView extends ConsumerWidget {
  const _HistoryDesktopView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(historyBrowseProvider.select((f) => f.type));
    // One entry per series, at its latest episode.
    final histories = [
      for (final h in consolidateLatestBySeries(
        ref.watch(historyPageProvider.select((s) => s.history)),
      ))
        if (type == null || h.extensionType == type) h,
    ];
    return MiruScaffold.desktop(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            sliver: SliverToBoxAdapter(
              child: Text(
                'common.history'.i18n,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
            ),
          ),
          if (histories.isEmpty)
            SliverFillRemaining(
              child: EmptyState(
                icon: FLucideIcons.clock,
                message: 'common.history_empty'.i18n,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(15.0),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: DeviceUtil.getWidth(context) * .875 ~/ 220,
                  childAspectRatio: 0.6,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final history = histories[index];
                  return MiruDesktopGridTile(
                    title: history.title,
                    titleMaxline: 2,
                    subtitle:
                        ref
                            .watch(
                              extensionPageProvider.select((s) => s.metaData),
                            )
                            .where((e) => e.packageName == history.package)
                            .firstOrNull
                            ?.name ??
                        'common.package_not_found'.i18n,
                    imageUrl: history.cover,
                    onTap: () => openHistoryDetail(context, ref, history),
                  );
                }, childCount: histories.length),
              ),
            ),
        ],
      ),
    );
  }
}
