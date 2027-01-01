import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/setting_page_provider.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';

/// Same as the core's first-run repository (`SetDefaultRepository`,
/// pkg/db/app_setting.go).
const kDefaultRepoName = 'Miru AlphaExtension';
const kDefaultRepoLink =
    'https://raw.githubusercontent.com/appdevelpo/repo/master/index.json';

bool isDefaultRepos(List<RepoConfig> repos) =>
    repos.length == 1 &&
    repos.single.link == kDefaultRepoLink &&
    repos.single.name == kDefaultRepoName;

/// Default first, so a failure halfway never leaves the list empty.
Future<void> resetRepos(
  List<RepoConfig> repos, {
  Future<void> Function(String link, String name) set =
      MiruCoreEndpoint.setRepo,
  Future<void> Function(String link) delete = MiruCoreEndpoint.deleteRepo,
}) async {
  await set(kDefaultRepoLink, kDefaultRepoName);
  for (final repo in repos) {
    if (repo.link != kDefaultRepoLink) await delete(repo.link);
  }
}

/// Back to the default repository alone; off when it already is.
class RepoResetTile extends ConsumerWidget with FTileMixin {
  const RepoResetTile({super.key, required this.repos});

  final List<RepoConfig> repos;

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    try {
      await resetRepos(repos);
    } catch (e) {
      logger.warning('failed to reset repos: $e');
      showSimpleToast('extension.repo.reset.failed'.i18n);
    }
    if (!context.mounted) return;
    ref.invalidate(extensionRepoProvider);
    // the Extension page keeps its own list
    ref.read(extensionViewModelProvider.notifier).loadRepos(force: true);
  }

  void _confirm(BuildContext context, WidgetRef ref) {
    final removed = [
      for (final repo in repos)
        if (repo.link != kDefaultRepoLink) repo.name,
    ];
    showMiruDialog(
      context: context,
      builder: (dialogContext, style, animation) => MiruDialog(
        style: style,
        animation: animation,
        title: Text('extension.repo.reset.title'.i18n),
        body: Text(
          removed.isEmpty
              ? 'extension.repo.reset.restore'.i18n
              : 'extension.repo.reset.remove'.fill({
                  'names': removed.join(', '),
                }),
        ),
        actions: [
          FButton(
            variant: removed.isEmpty ? .primary : .destructive,
            onPress: () {
              Navigator.of(dialogContext).pop();
              _reset(context, ref);
            },
            child: Text('common.reset'.i18n),
          ),
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(dialogContext).pop(),
            child: Text('common.cancel'.i18n),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => FTile(
    enabled: !isDefaultRepos(repos),
    prefix: const Icon(FLucideIcons.rotateCcw),
    title: Text('extension.repo.reset.name'.i18n),
    onPress: () => _confirm(context, ref),
  );
}
