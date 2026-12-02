/// Prototype of the mobile DOWNLOAD sheet in the shapes the V2 API produces,
/// and the state each decision belongs to.
///
/// * **Multi-resolution** — `watch()` gave one source, so the mirror page is
///   not a decision; the ladder is. The sheet resolves that single mirror, asks
///   miru-core for the HLS `variant_summary`, and shows the rungs.
/// * **Mirror → resolution** — `watch()` gave several mirrors. Two decisions,
///   two pages, and the resolution page only exists AFTER a mirror resolves.
/// * **Single file** — the probe found no ladder (a media playlist rather than
///   a master). Nothing to choose; the CTA queues the stream url.
///
/// Each story mounts the SHIPPING `DownloadSheet` over the app's own
/// `showFSheet` surface. Only the notifier's three backend entry points are
/// faked, so `select`, `back` and `rememberQuality` are the real transitions.
library;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/download_sheet.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:widgetbook/widgetbook.dart';

import '../use_case_harness.dart';

/// The extension the sheet thinks it is talking to.
final ExtensionMeta _meta = ExtensionMeta(
  name: 'Miruro',
  version: '2.0.0',
  author: 'catalog',
  license: 'MIT',
  lang: 'en',
  packageName: 'catalog.bangumi',
  webSite: 'https://example.com',
  description: 'Bangumi fixture for the download sheet.',
  tags: const ['anime'],
  api: '2',
  type: ExtensionType.bangumi,
);

DownloadTarget _target() => DownloadTarget(
  meta: _meta,
  title: 'Shangri-La Frontier · Episode 02',
  detailUrl: 'https://example.com/show',
  watchUrl: 'https://example.com/show/2',
  rowKey: 'catalog.bangumi_Episode 2_Episode 2',
);

List<DownloadSource> _sources(List<String> names) => [
  for (final n in names)
    DownloadSource(
      mirrorUrl: 'https://example.com/m/$n',
      name: n,
      groupTitle: 'Server',
    ),
];

/// Sizes are what a real HLS master reports: a declared bitrate over the
/// measured duration, so they are approximations and the UI prefixes "~".
const _ladder = [
  ResolutionOption(
    label: '1080p',
    url: 'v/1080',
    codec: 'H.264',
    bytes: 412000000,
    bandwidth: 4200000,
  ),
  ResolutionOption(
    label: '720p',
    url: 'v/720',
    codec: 'H.264',
    bytes: 235000000,
    bandwidth: 2400000,
  ),
  ResolutionOption(
    label: '480p',
    url: 'v/480',
    codec: 'H.264',
    bytes: 108000000,
    bandwidth: 1100000,
  ),
  ResolutionOption(
    label: '360p',
    url: 'v/360',
    codec: 'H.264',
    bytes: 56000000,
    bandwidth: 580000,
  ),
];

pb_extension.ExtensionBangumiWatch _stream(String url) =>
    pb_extension.ExtensionBangumiWatch(type: 'hls', url: url);

/// The controller with the backend replaced by the story's fixtures.
class _FixtureSheet extends DownloadSheetController {
  _FixtureSheet({
    required this.mirrorNames,
    required this.ladder,
    required this.opensOn,
  });

  final List<String> mirrorNames;

  /// Null = the probe found no rungs (a single file).
  final List<ResolutionOption>? ladder;

  /// Which mirror the story already resolved, if any.
  final String? opensOn;

  @override
  DownloadSheetState build(DownloadTarget target) {
    final sources = _sources(mirrorNames);
    final active = opensOn == null
        ? null
        : sources.where((s) => s.name == opensOn).firstOrNull;
    return DownloadSheetState(
      target: target,
      groups: 1,
      probeEstimated: ladder != null,
      streamBytes: ladder == null ? 245000000 : 0,
      sources: sources,
      active: active,
      stream: active == null ? null : _stream(active.mirrorUrl),
      ladder: active == null ? null : ladder,
      choice: active == null || ladder == null
          ? null
          : DownloadSheetController.nearest(ladder!, _remembered),
    );
  }

  String? get _remembered {
    final value = MiruSettings.getSetting<String>(SettingKey.downloadQuality);
    return value == null || value.isEmpty ? null : value;
  }

  @override
  Future<void> start() async {}

  @override
  Future<void> resolve(String mirrorUrl) async {
    final source = state.sources
        .where((s) => s.mirrorUrl == mirrorUrl)
        .firstOrNull;
    if (source == null) return;
    state = state.copyWith(
      active: source,
      stream: _stream(mirrorUrl),
      ladder: ladder,
      choice: ladder == null
          ? null
          : DownloadSheetController.nearest(ladder!, _remembered),
    );
  }

  @override
  Future<int> download() async => 42;
}

WidgetbookComponent buildDownloadSheetComponent() {
  return WidgetbookComponent(
    name: 'Download sheet',
    useCases: [
      _story(
        name: 'Multi-res · one source, ladder of four',
        mirrors: ['Miruro'],
        ladder: _ladder,
        opensOn: 'Miruro',
      ),
      _story(
        name: 'Mirror → resolution · step 1 picks the mirror',
        mirrors: ['Vidstreaming', 'Filemoon', 'StreamSB', 'MP4Upload'],
        ladder: _ladder,
      ),
      _story(
        name: 'Mirror → resolution · step 2 picks the quality',
        mirrors: ['Vidstreaming', 'Filemoon', 'StreamSB', 'MP4Upload'],
        ladder: _ladder,
        opensOn: 'Filemoon',
      ),
      _story(
        name: 'Single file · the probe found no ladder',
        mirrors: ['Vidstreaming', 'Filemoon'],
        ladder: null,
        opensOn: 'Vidstreaming',
      ),
    ],
  );
}

WidgetbookUseCase _story({
  required String name,
  required List<String> mirrors,
  required List<ResolutionOption>? ladder,
  String? opensOn,
}) => WidgetbookUseCase(
  name: name,
  builder: (context) {
    final quality = context.knobs.object.dropdown<String>(
      label: 'Remembered quality',
      initialOption: '1080p',
      options: const ['', '1080p', '720p', '480p', '360p'],
    );
    MiruSettings.seedDefaults();
    MiruSettings.setSettingSync(SettingKey.downloadQuality, quality);
    // The scope must sit OUTSIDE PhoneFrame: the frame supplies its own
    // Navigator, and showDownloadSheet pushes onto that navigator — a scope
    // inside the frame's page is BELOW the sheet's route, so every ref.watch
    // there throws "No ProviderScope found".
    return ProviderScope(
      overrides: [
        // Same target object the stage opens, so the fake is the element the
        // sheet watches (the family keys on DownloadTarget value equality).
        downloadSheetControllerProvider(_target()).overrideWith(
          () => _FixtureSheet(
            mirrorNames: mirrors,
            ladder: ladder,
            opensOn: opensOn,
          ),
        ),
      ],
      child: PhoneFrame(child: _SheetStage(target: _target())),
    );
  },
);

/// Opens the shipping sheet over a stand-in detail page.
class _SheetStage extends HookWidget {
  const _SheetStage({required this.target});

  final DownloadTarget target;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        showDownloadSheet(context: context, target: target);
      });
      return null;
    }, const []);
    return ColoredBox(
      color: theme.colors.background,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Shangri-La Frontier · Episode 02',
          style: theme.typography.body.lg.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
