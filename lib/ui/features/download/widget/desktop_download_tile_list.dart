import 'package:collection/collection.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/utils/core/miru_directory.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:path/path.dart' as p;
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;

/// The picked variant, or null when the dialog was dismissed.
typedef _VariantChoice = ({String url, String label});

/// Asks which quality to download, from a ladder already probed read-only.
Future<({String url, String label})?> showResolutionPickDialog(
  BuildContext context,
  List<({String label, String url, String codec, int bytes, bool estimated})>
  variants,
) {
  return showFDialog<_VariantChoice>(
    context: context,
    builder: (context, _, animation) => MiruDialog(
      animation: animation,
      title: Text('media.select_resolution'.i18n),
      body: SizedBox(
        width: 300,
        child: FSelectTileGroup<_VariantChoice>(
          control: FMultiValueControl.managedRadio(
            onChange: (picked) {
              if (picked.isEmpty) return;
              Navigator.of(context).pop(picked.first);
            },
          ),
          maxHeight: 300,
          children: [
            for (final v in variants)
              FSelectTile(
                value: (url: v.url, label: v.label),
                title: Text(v.label),
                subtitle: v.codec.isEmpty ? null : Text(v.codec),
              ),
          ],
        ),
      ),
      actions: [
        FButton(
          variant: .outline,
          onPress: () => Navigator.of(context).pop(),
          child: Text('common.cancel'.i18n),
        ),
      ],
    ),
  );
}

class DesktopTileList extends ConsumerWidget {
  final ExtensionEpisodeGroup group;
  final ExtensionMeta meta;
  final DownloadNotifierProvider downloadProvider;
  final String detailUrl;
  final Detail detail;
  const DesktopTileList({
    super.key,
    required this.group,
    required this.meta,
    required this.downloadProvider,
    required this.detailUrl,
    required this.detail,
  });

  /// Queues the download for the chosen variant. Called once — the ladder is
  /// read by [ProbeMedia] BEFORE this, so this is never the call that discovers
  /// the resolutions.
  Future<void> _enqueueDownload({
    required String url,
    required String title,
    required String key,
    required Map<String, String> headers,
    required ExtensionWatchBangumiType type,
    required String watchUrl,
  }) async {
    final tempDir = await MiruDirectory.getTempDownloadDirectory();
    await MiruGrpcClient.downloadClient.download(
      proto.DownloadRequest(
        url: url,
        downloadPath: p.join(tempDir, title),
        mediaType: type.downloadMedia,
        category: meta.type.category,
        package: meta.packageName,
        detailUrl: detailUrl,
        title: title,
        key: key,
        watchUrl: watchUrl,
      )..headers.addAll(headers),
    );
  }

  /// Resolves, PROBES the ladder read-only, and only then asks the user which
  /// quality to download — one task queued, ever.
  ///
  /// The old shape queued the master playlist first and read its
  /// `variantSummary` off the download response: on HLS that started a real
  /// task (visible in the download list), showed the picker AFTER the download
  /// had begun, and Cancel left the master task running. ProbeMedia answers
  /// the same question without queueing anything.
  Future<void> _startDownload({
    required String url,
    required String title,
    required String key,
    required Map<String, String> headers,
    required ExtensionWatchBangumiType type,
    required String watchUrl,
    required BuildContext context,
    required WidgetRef ref,
  }) async {
    try {
      final notifier = ref.read(downloadProvider.notifier);
      notifier.startPreparing(key);
      proto.ProbeMediaResponse probe;
      try {
        probe = await MiruCoreEndpoint.probeMedia(
          url: url,
          mediaType: type.name,
          headers: headers,
        );
      } finally {
        notifier.finishPreparing(key);
      }

      final variants = [
        for (final v in probe.variants)
          if (v.url.isNotEmpty)
            (
              label: v.resolution.isEmpty ? 'auto' : v.resolution,
              url: v.url,
              codec: v.codec,
              bytes: v.estimatedBytes.toInt(),
              estimated: probe.estimated,
            ),
      ];

      if (!context.mounted) return;
      final picked = await showResolutionPickDialog(context, variants);
      if (picked == null) return; // cancelled: nothing queued

      await _enqueueDownload(
        url: picked.url,
        title: title,
        key: key,
        headers: headers,
        type: type,
        watchUrl: watchUrl,
      );
      showSimpleToast('media.download_started'.i18n);
    } catch (e) {
      logger.severe('Failed to start download: $e');
      showSimpleToast('${'media.failed_to_start_download'.i18n}: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: FTileGroup.builder(
        physics: const NeverScrollableScrollPhysics(),
        count: group.urls.length,
        tileBuilder: (context, index) {
          final url = group.urls[index];
          final key = "${meta.packageName}_${group.title}_${url.name}";

          final progress = ref.watch(
            downloadProvider.select((s) {
              final active = s.value?.active ?? [];
              return active.firstWhereOrNull((element) => element.key == key);
            }),
          );

          final history = ref.watch(
            downloadProvider.select((s) {
              final history = s.value?.history ?? [];
              return history.firstWhereOrNull((element) => element.key == key);
            }),
          );

          final isLoading = ref.watch(
            downloadProvider.select(
              (s) => s.value?.preparingKeys.contains(key) ?? false,
            ),
          );

          final isDownloaded = history != null;

          return FTile(
            title: Text(url.name),
            subtitle: progress != null
                ? Text(
                    "${progress.status.name} - ${(progress.progress / (progress.total == 0 ? 1 : progress.total) * 100).toStringAsFixed(1)}%",
                  )
                : (isDownloaded ? Text("media.downloaded".i18n) : null),
            suffix: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: FCircularProgress(),
                  )
                : (progress != null || isDownloaded
                      ? Icon(
                          FLucideIcons.check,
                          color: context.theme.colors.primary,
                        )
                      : null),
            onPress: isLoading
                ? null
                : () async {
                    final notifier = ref.read(downloadProvider.notifier);
                    notifier.startPreparing(key);
                    try {
                      var watchResult = await MiruCoreEndpoint.watch(
                        url.url,
                        meta.packageName,
                        meta,
                      );

                      // Handle mirrors for V2 flow
                      if (meta.api == "2" &&
                          watchResult is pb_extension.ExtensionWatch) {
                        if (watchResult.groups.isNotEmpty) {
                          final group = watchResult.groups.firstWhere(
                            (e) =>
                                watchResult.hasDefaultGroup() &&
                                e.title == watchResult.defaultGroup,
                            orElse: () => watchResult.groups.first,
                          );
                          if (group.mirrors.isNotEmpty) {
                            final index = watchResult.hasDefaultIndex()
                                ? watchResult.defaultIndex
                                : 0;
                            final mirror =
                                (index >= 0 && index < group.mirrors.length)
                                ? group.mirrors[index]
                                : group.mirrors.first;

                            watchResult = await MiruCoreEndpoint.mirror(
                              meta.packageName,
                              mirror.url,
                            );
                          }
                        }
                      }

                      String videoUrl = "";
                      Map<String, String> videoHeaders = {};
                      String videoType = "";
                      // Manga/novel chapters: the page url list IS the
                      // download (the backend fetches and packages it).
                      var pageUrls = <String>[];

                      if (watchResult is pb_extension.ExtensionBangumiWatch) {
                        videoUrl = watchResult.url;
                        videoHeaders = watchResult.headers;
                        videoType = watchResult.type;
                      } else if (watchResult
                          is pb_extension.ExtensionMangaWatch) {
                        pageUrls = watchResult.urls;
                      } else if (watchResult
                          is pb_extension.ExtensionFikushonWatch) {
                        pageUrls = [for (final c in watchResult.content) c];
                      } else if (watchResult
                          is pb_extension.ExtensionAllWatch) {
                        if (watchResult.hasManga()) {
                          pageUrls = watchResult.manga.urls;
                        } else if (watchResult.hasFikushon()) {
                          pageUrls = [
                            for (final c in watchResult.fikushon.content) c,
                          ];
                        }
                      }
                      if (!context.mounted) return;
                      if (pageUrls.isNotEmpty) {
                        final isManga =
                            meta.type.category == proto.DownloadCategory.manga;
                        final tempDir =
                            await MiruDirectory.getTempDownloadDirectory();
                        await MiruGrpcClient.downloadClient.download(
                          proto.DownloadRequest(
                            url: pageUrls.join('|'),
                            downloadPath: p.join(
                              tempDir,
                              "${detail.title}-${group.title}-${url.name}",
                            ),
                            mediaType: isManga
                                ? proto.DownloadMediaType.media_type_manga
                                : proto.DownloadMediaType.media_type_novel,
                            category: meta.type.category,
                            package: meta.packageName,
                            detailUrl: detailUrl,
                            title: "${detail.title}-${group.title}-${url.name}",
                            key: key,
                            watchUrl: url.url,
                          ),
                        );
                        showSimpleToast('media.download_started'.i18n);
                        return;
                      }
                      if (videoUrl.isEmpty) {
                        showSimpleToast('media.failed_to_fetch_video_url'.i18n);
                        return;
                      }

                      await _startDownload(
                        context: context,
                        type: ExtensionWatchBangumiType.values.firstWhere(
                          (e) => e.name == videoType,
                          orElse: () => ExtensionWatchBangumiType.hls,
                        ),
                        watchUrl: url.url,
                        url: videoUrl,
                        title: "${detail.title}-${group.title}-${url.name}",
                        key: key,
                        headers: videoHeaders,
                        ref: ref,
                      );
                    } finally {
                      notifier.finishPreparing(key);
                    }
                  },
          );
        },
      ),
    );
  }
}
