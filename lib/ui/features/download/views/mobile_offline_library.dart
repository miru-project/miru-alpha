import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/views/offline_library_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The mobile Offline Library, wired to the finished-download history.
///
/// Rows are grouped by (package, detail url) — the same key the backend's
/// `GetDownloadsByPackageAndDetailUrl` takes, so opening a row lands on the
/// series screen the backend can serve.
class MobileOfflineLibrary extends ConsumerWidget {
  const MobileOfflineLibrary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloadAsync = ref.watch(downloadProvider);
    final sizes = ref.watch(downloadSizesProvider).value;

    return downloadAsync.when(
      loading: () => const Center(child: FCircularProgress()),
      error: (error, _) => Center(
        child: Text(
          'download.error_loading_downloads'.i18n,
          style: context.theme.typography.body.sm,
        ),
      ),
      data: (state) {
        final entries = libraryFromCompleted(
          state.history,
          entrySizes: sizes?.byGroup ?? const {},
          covers: sizes?.covers ?? const {},
          extensionNames: sizes?.extensionNames ?? const {},
        );
        return OfflineLibraryView(
          entries: entries,
          onOpenEntry: (entry) {
            final parts = entry.id.split('|');
            if (parts.length != 2) return;
            context.push(
              Uri(
                path: '/home/download/library/series',
                queryParameters: {
                  'package': parts.first,
                  'detailUrl': parts.last,
                  'title': entry.title,
                },
              ).toString(),
            );
          },
        );
      },
    );
  }
}
