import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/empty_state.dart';
import 'package:miru_alpha/ui/features/download/widget/download_tiles.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The desktop history page: every finished download row, flat.
///
/// Extracted from the old `download_page.dart` (deleted with its unrouted
/// mobile page) because the router's desktop `history` route still needs it.
class DesktopFinishedDownloadSection extends ConsumerWidget {
  const DesktopFinishedDownloadSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(downloadProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: context.theme.colors.border, width: 1),
            ),
          ),
          child: Text(
            "download.downloads_history".i18n,
            style: context.theme.typography.body.xl2,
          ),
        ),
        Expanded(
          child: state.when(
            loading: () => const Center(child: FCircularProgress()),
            error: (e, s) => Center(
              child: ErrorDisplay.grpc(
                err: e,
                stack: s,
                onRefresh: () => ref.invalidate(downloadProvider),
              ),
            ),
            data: (data) {
              final history = data.history;
              if (history.isEmpty) {
                return Center(
                  child: EmptyState(
                    icon: FLucideIcons.clock,
                    message: 'download.no_download_history'.i18n,
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(24),
                itemCount: history.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) =>
                    DownloadHistoryTile(download: history[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}
