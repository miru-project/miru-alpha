import 'dart:io';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/event_service.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'download_sizes_provider.g.dart';

/// The poster of one cached series, or null when the DB has no row for it.
Future<Detail?> _dbDetail(String package, String detailUrl) =>
    MiruCoreEndpoint.getDbDetail(package, detailUrl);

/// Per-series metadata for the download screens, indexed by the same
/// `package|detailUrl` group key the adapters use:
///
/// - **byRow / byGroup** — on-disk sizes. The history rows carry no byte
///   count, so the library's "12 episodes · 4.20 GB" lines stat the saved
///   files.
/// - **covers** — the series poster from the DB detail row, so the library
///   shows the real cover instead of a placeholder tile.
/// - **extensionNames** — the installed extension's display name by package
///   id, so a row reads "Rawkuma" and not "rawkuma.com".
///
/// Recomputed whenever the download history changes.
class DownloadSizeIndex {
  const DownloadSizeIndex({
    required this.byRow,
    required this.byGroup,
    this.covers = const {},
    this.extensionNames = const {},
  });

  final Map<String, int> byRow;
  final Map<String, int> byGroup;
  final Map<String, String> covers;
  final Map<String, String> extensionNames;
}

@Riverpod(keepAlive: true)
class DownloadSizesNotifier extends _$DownloadSizesNotifier {
  /// Found covers, kept across builds.
  final _covers = <String, String>{};

  @override
  Future<DownloadSizeIndex> build() async {
    // Rows and titles only: a progress tick changes neither, and each build
    // stats files and asks the DB for covers.
    final (history, live) = ref.watch(
      downloadProvider.select((s) {
        final state = s.value;
        return (
          state?.history ?? const <proto.Download>[],
          {
            for (final t in state?.active ?? const <proto.DownloadProgress>[])
              if (t.detailUrl.isNotEmpty) '${t.package}|${t.detailUrl}',
          }.join('\n'),
        );
      }),
    );

    // The installed-extension snapshot the core pushes: the display name of
    // a download's source is the extension's NAME, not its package id.
    final extensionNames = <String, String>{
      for (final meta in MiruEventService().latestExtensionMeta)
        meta.package: meta.name,
    };

    final byRow = <String, int>{};
    final byGroup = <String, int>{};
    final covers = <String, String>{};
    final missingDetailRows = <(String, String)>[];

    // Every row with a detail url seeds its series' cover lookup —
    // COMPLETED history rows AND the live tasks. A DOWNLOADING task's
    // poster must resolve as soon as the card appears, not only after the
    // first episode finishes (the Downloading section showed placeholder
    // tiles for the whole transfer otherwise).
    final detailUrlRows = <(String, String)>[
      for (final d in history)
        if (d.detailUrl.isNotEmpty) (d.package, d.detailUrl),
      for (final key in live.split('\n'))
        if (key.indexOf('|') case final cut when cut > 0)
          (key.substring(0, cut), key.substring(cut + 1)),
    ];
    final seenGroups = <String>{};
    for (final (package, url) in detailUrlRows) {
      final groupKey = '$package|$url';
      // One detail lookup per series group, not per episode row.
      if (seenGroups.add(groupKey)) {
        missingDetailRows.add((package, url));
      }
    }

    // Cover lookups hit the DB (one gRPC call per series); fail soft — a
    // missing detail row just means the placeholder tile stays.
    final detailResults = await Future.wait(
      missingDetailRows.map(((String, String) key) async {
        final known = _covers['${key.$1}|${key.$2}'];
        if (known != null) return MapEntry('${key.$1}|${key.$2}', known);
        try {
          final detail = await _dbDetail(key.$1, key.$2);
          return MapEntry('${key.$1}|${key.$2}', detail?.cover ?? '');
        } catch (_) {
          return MapEntry('${key.$1}|${key.$2}', '');
        }
      }),
    );
    for (final entry in detailResults) {
      if (entry.value.isNotEmpty) {
        covers[entry.key] = _covers[entry.key] = entry.value;
      }
    }

    await Future.wait(
      history.map((d) async {
        if (d.status != proto.DownloadStatus.COMPLETED) return;
        var size = 0;
        if (d.savePath.isNotEmpty) {
          try {
            size = await File(d.savePath).length();
          } on FileSystemException {
            size = 0;
          }
        }
        final groupKey = '${d.package}|${d.detailUrl}';
        byRow['${d.id}'] = size;
        byGroup[groupKey] = (byGroup[groupKey] ?? 0) + size;
      }),
    );
    return DownloadSizeIndex(
      byRow: byRow,
      byGroup: byGroup,
      covers: covers,
      extensionNames: extensionNames,
    );
  }
}
