import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:forui/forui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/manga_reader.dart';
import 'package:miru_alpha/ui/features/watch/novel_reader/novel_reader.dart';
import 'package:miru_alpha/ui/features/watch/video_player/video_player.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_window.dart';
import 'package:miru_alpha/ui/features/watch/widget/title_link.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage.dart';
import 'package:miru_alpha/ui/features/watch/widget/watch_stage_canvas.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/ui/core/error.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/watch/watch_data.dart' as watch_data;
import 'package:wakelock_plus/wakelock_plus.dart';

class WatchLoadEntry extends StatefulHookConsumerWidget {
  const WatchLoadEntry({super.key, required this.param});
  final WatchParams param;
  @override
  createState() => _WatchLoadEntryState();
}

class _WatchLoadEntryState extends ConsumerState<WatchLoadEntry> {
  late double maxHeight;
  late double maxWidth;
  late EpisodeNotifierProvider _epProvider;
  bool _hasOriented = false;

  /// One loading view from the extension to the player: its line slides on.
  final _stageKey = GlobalKey();

  /// Captured while mounted so [dispose] can end the reader session without
  /// touching `ref` (a ref read in dispose throws). The notifier is kept
  /// alive, so this reference stays valid after the route is gone.
  MangaReader? _reader;

  /// The manga chapter shown last. The reader stays up while the next one
  /// loads, HUD and all.
  ({WatchResult result, String? url})? _manga;

  @override
  void initState() {
    super.initState();
    _epProvider = episodeProvider(widget.param);
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    PlayerWindow.leave();
    // Leaving the watch route ends the reader session: the keepAlive window,
    // anchors and flags must not leak into the next entry. A microtask keeps
    // the provider mutation out of the dispose lifecycle; chapter transitions
    // never reach here — only this route's own teardown does.
    final reader = _reader;
    if (reader != null) {
      Future.microtask(reader.endSession);
    }
    if (_hasOriented) {
      Future.microtask(() async {
        await Future.delayed(const Duration(microseconds: 100));
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    maxWidth = DeviceUtil.getWidth(context);
    maxHeight = DeviceUtil.getHeight(context);

    if (maxWidth < maxHeight && widget.param.type == ExtensionType.bangumi) {
      _hasOriented = true;
      Future.microtask(() async {
        await Future.delayed(const Duration(microseconds: 100));
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
        ]);
      });
    }
    _reader = ref.read(mangaReaderProvider.notifier);
    final epNotifier = ref.watch(_epProvider);
    if (epNotifier.epGroup.isEmpty) {
      return Center(
        child: Column(
          children: [
            Text('media.no_episodes_found'.i18n),
            FButton.icon(
              child: Text('common.back'.i18n),
              onPress: () {
                context.pop();
              },
            ),
          ],
        ),
      );
    }
    final url = epNotifier
        .epGroup[epNotifier.selectedGroupIndex]
        .urls[epNotifier.selectedEpisodeIndex]
        .url;
    final meta = widget.param.meta;
    // Another server than the extension's first, for this episode only.
    final mirror = useState<({String url, String mirror})?>(null);
    final mirrorUrl = mirror.value?.url == url ? mirror.value?.mirror : null;
    final WatchActions actions = (
      onRetry: ref.read(watchSessionProvider.notifier).retry,
      onMirror: (to) => mirror.value = (url: url, mirror: to),
    );
    // Session injection: the single watch session loads on entry and on
    // every episode change — the family re-key it replaces.
    useEffect(() {
      final session = ref.read(watchSessionProvider.notifier);
      Future.microtask(
        () => session.load(
          watchUrl: url,
          detailUrl: widget.param.detailUrl,
          meta: meta,
          mirrorUrl: mirrorUrl,
        ),
      );
      return null;
    }, [url, mirrorUrl]);
    return Consumer(
      builder: (context, ref, child) {
        final snapshot = ref.watch(watchSessionProvider);
        if (snapshot.value case final result?
            when widget.param.type == ExtensionType.manga) {
          final session = ref.read(watchSessionProvider.notifier);
          _manga = (result: result, url: session.loadedUrl);
        }
        final video = widget.param.type == ExtensionType.bangumi;
        Widget stage({WatchFailure? failure}) => WatchStageWindow(
          epProvider: _epProvider,
          onClose: () => context.pop(),
          stage: WatchStage(
            key: _stageKey,
            meta: meta,
            episode: episodeLineAt(
              epNotifier.epGroup[epNotifier.selectedGroupIndex].urls,
              epNotifier.selectedEpisodeIndex,
            ),
            step: .extension,
            failure: failure,
            actions: actions,
          ),
        );
        return FTheme(
          data: ref.watch(applicationControllerProvider).themeData,
          child: snapshot.when(
            data: (value) {
              final extra = widget.param;
              if (_manga case final manga?) return _mangaReader(manga, url);
              if (value.data is proto.Download) {
                final downloadData = value.data as proto.Download;
                switch (extra.type) {
                  case ExtensionType.bangumi:
                    return MiruVideoPlayer.local(
                      name: extra.name,
                      meta: meta,
                      epProvider: _epProvider,
                      hasOriented: _hasOriented,
                      localPath: downloadData.savePath,
                      stageKey: _stageKey,
                      actions: actions,
                    );
                  default:
                    return MiruNovelReader.local(
                      localPath: downloadData.savePath,
                      name: extra.name,
                      meta: meta,
                      epProvider: _epProvider,
                      detailImageUrl: extra.detailImageUrl,
                      detailUrl: extra.detailUrl,
                    );
                }
              }
              switch (extra.type) {
                case ExtensionType.bangumi:
                  final data = watch_data.toBangumiWatch(
                    watch_data.unwrapAll(value.data, extra.type),
                  );
                  return MiruVideoPlayer(
                    name: extra.name,
                    value: data,
                    mediaUrl: url,
                    meta: meta,
                    hasOriented: _hasOriented,
                    epProvider: _epProvider,
                    torrent: watch_data.torrentOf(data),
                    v2watch: value.v2watch,
                    mirrorUrl: value.mirrorUrl,
                    stageKey: _stageKey,
                    actions: actions,
                  );
                default:
                  final data = watch_data.toNovelWatch(
                    watch_data.unwrapAll(value.data, extra.type),
                  );
                  return MiruNovelReader(
                    meta: meta,
                    name: extra.name,
                    detailImageUrl: extra.detailImageUrl,
                    value: data,
                    epProvider: _epProvider,
                    detailUrl: extra.detailUrl,
                  );
              }
            },
            error: (error, trace) => video
                ? stage(failure: WatchFailure.of(error))
                : FScaffold(
                    header: FHeader.nested(
                      // opened from history: other chapters are found there
                      title: TitleLink(
                        onPress: widget.param.detailUrl.isEmpty
                            ? null
                            : () => openTitleDetail(
                                context,
                                meta: meta,
                                url: widget.param.detailUrl,
                              ),
                        child: Text(
                          widget.param.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      prefixes: [
                        FHeaderAction.back(onPress: () => context.pop()),
                      ],
                    ),
                    child: Center(
                      child: ErrorDisplay.grpc(err: error, stack: trace),
                    ),
                  ),
            loading: () => video
                ? stage()
                : switch (_manga) {
                    final manga? => _mangaReader(manga, url),
                    null => const Center(child: FCircularProgress()),
                  },
          ),
        );
      },
    );
  }

  Widget _mangaReader(({WatchResult result, String? url}) manga, String url) {
    final WatchParams(:name, :meta, :detailUrl, :type) = widget.param;
    final data = manga.result.data;
    if (data is proto.Download) {
      // the chapter's pages, packed into a .cbz: the network is never touched
      return MiruMangaReader.local(
        name: name,
        meta: meta,
        epProvider: _epProvider,
        localPath: data.savePath,
        detailUrl: detailUrl,
        loadedUrl: manga.url,
      );
    }
    return MiruMangaReader(
      name: name,
      value: watch_data.toMangaWatch(watch_data.unwrapAll(data, type)),
      url: url,
      meta: meta,
      detailUrl: detailUrl,
      epProvider: _epProvider,
      loadedUrl: manga.url,
    );
  }
}
