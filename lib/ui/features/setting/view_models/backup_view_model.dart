import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/data/services/backup_service.dart';
import 'package:miru_alpha/miru_core/event_service.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_shortcuts_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/provider/setting_page_provider.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// [undoTime]: moment "Undo last restore" goes back to, null = no restore yet.
typedef BackupState = ({bool busy, DateTime? undoTime});

final backupViewModelProvider = NotifierProvider<BackupViewModel, BackupState>(
  BackupViewModel.new,
);

class BackupViewModel extends Notifier<BackupState> {
  @override
  BackupState build() {
    Future.microtask(_loadUndo);
    return (busy: false, undoTime: null);
  }

  Future<void> _loadUndo() async {
    DateTime? time;
    try {
      time = (await BackupService.inspect('')).madeAt;
    } catch (_) {
      // nothing to undo
    }
    if (ref.mounted) state = (busy: state.busy, undoTime: time);
  }

  Future<T> _busy<T>(Future<T> Function() work) async {
    state = (busy: true, undoTime: state.undoTime);
    try {
      return await work();
    } finally {
      state = (busy: false, undoTime: state.undoTime);
    }
  }

  /// False when the user closed the save dialog.
  Future<bool> create({required bool logins, required String dialogTitle}) =>
      _busy(() async {
        final saved = await BackupService.create(
          logins: logins,
          dialogTitle: dialogTitle,
        );
        if (saved) {
          MiruSettings.setSettingSync(
            SettingKey.lastBackup,
            DateTime.now().toIso8601String(),
          );
        }
        return saved;
      });

  /// Null when the user closed the file dialog.
  Future<({String path, proto.BackupInfo info})?> pick() => _busy(() async {
    final path = await BackupService.pick();
    if (path == null) return null;
    return (path: path, info: await BackupService.inspect(path));
  });

  Future<void> restore(
    String path, {
    required RestoreParts parts,
    required bool replace,
  }) => _busy(() async {
    await BackupService.restore(path, parts: parts, replace: replace);
    await _reload();
  });

  Future<void> undo() => restore(
    '',
    parts: (library: true, history: true, sources: true, settings: true),
    replace: true,
  );

  /// The tables changed under every page that keeps its own copy. The restore
  /// stands by now, so a page that fails to reload is only logged.
  Future<void> _reload() async {
    try {
      await MiruSettings.ensureInitialized();
      MiruSettings.revision.value++;
      ref.read(backendConnectionProvider.notifier).applyPersistedAppearance();
      ref.invalidate(historyPageProvider);
      ref.invalidate(homeShortcutsProvider);
      ref.invalidate(extensionRepoProvider);
      ref.read(extensionPageProvider.notifier).filter();
      final extensions = ref.read(extensionViewModelProvider.notifier);
      extensions.refilter();
      ref.invalidate(searchPageProvider);
      await Future.wait([
        ref.read(favoritePageProvider.notifier).refreshFavoritesAndGroup(),
        extensions.loadRepos(force: true),
        _loadUndo(),
      ]);
    } catch (error, stack) {
      logger.severe('Reload after restore failed', error, stack);
    }
  }
}

extension BackupInfoView on proto.BackupInfo {
  DateTime get madeAt =>
      DateTime.fromMillisecondsSinceEpoch(createdAt.toInt() * 1000);

  /// Sources its titles need that are not installed here.
  int get missingSources => packages.toSet().difference({
    for (final meta in MiruEventService().latestExtensionMeta) meta.package,
  }).length;
}

/// i18n key for a failed read or restore, by the core's status codes.
String backupErrorKey(Object error, {required String fallback}) =>
    switch (error) {
      GrpcError(code: StatusCode.failedPrecondition) => 'settings.backup.newer',
      GrpcError(code: StatusCode.invalidArgument) =>
        'settings.backup.not_backup',
      _ => fallback,
    };
