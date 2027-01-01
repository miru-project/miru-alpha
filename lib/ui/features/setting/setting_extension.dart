import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/setting_page_provider.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/features/setting/widget/removable_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/repo_reset_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_group.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_list.dart';

class MobileRepoDialog extends HookConsumerWidget {
  const MobileRepoDialog({
    super.key,
    required this.style,
    required this.animation,
  });
  final FDialogStyle Function(FDialogStyle)? style;
  final Animation<double> animation;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = useState('');
    final url = useState('');
    return MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: MiruDialog(
        style: .delta(),
        animation: animation,
        direction: Axis.horizontal,
        title: Text(
          'extension.repo.add_repo'.i18n,
          style: TextStyle(fontSize: 25),
        ),
        body: Padding(
          padding: EdgeInsetsGeometry.only(top: 20, bottom: 10),
          child: Form(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FTextFormField(
                  label: Text('common.name'.i18n),
                  control: FTextFieldControl.managed(
                    initial: TextEditingValue(text: name.value),
                    onChange: (value) => name.value = value.text,
                  ),
                  autovalidateMode: AutovalidateMode.always,
                  hint: 'extension.repo.official_repo'.i18n,
                  validator: (val) => (val?.isEmpty ?? false)
                      ? 'extension.repo.name_cannot_be_empty'.i18n
                      : null,
                ),
                SizedBox(height: 10),
                FTextFormField(
                  control: FTextFieldControl.managed(
                    initial: TextEditingValue(text: url.value),
                    onChange: (value) => url.value = value.text,
                  ),
                  label: Text('extension.repo.url'.i18n),
                  hint: 'https://miru-repo.0n0.dev/index.json',
                  autovalidateMode: AutovalidateMode.always,
                  validator: (value) => (value?.contains('.json') ?? false)
                      ? null
                      : 'extension.repo.url_validation_error'.i18n,
                ),
              ],
            ),
          ),
        ),
        actions: [
          FButton(
            onPress: (name.value.isEmpty || !url.value.contains('.json'))
                ? null
                : () async {
                    await MiruCoreEndpoint.setRepo(url.value, name.value);
                    ref.invalidate(extensionRepoProvider);
                    ref.read(extensionRepoProvider.future);
                    // The Extensions page keeps its own repo list, so refresh
                    // it here: otherwise the new repo appears only after a
                    // pull-to-refresh of the store.
                    ref
                        .read(extensionViewModelProvider.notifier)
                        .loadRepos(force: true);
                    if (!context.mounted) {
                      return;
                    }
                    Navigator.of(context).pop();
                  },
            child: Text('common.save'.i18n),
          ),
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.i18n),
          ),
        ],
      ),
    );
  }
}

class RepoDialog extends HookConsumerWidget {
  const RepoDialog({super.key, required this.style, required this.animation});
  final FDialogStyleDelta style;
  final Animation<double> animation;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = useState('');
    final url = useState('');
    return MiruDialog(
      style: style,
      animation: animation,
      direction: Axis.horizontal,
      title: Text('extension.repo.add_repo'.i18n),
      body: Form(
        child: Padding(
          padding: EdgeInsetsGeometry.all(10),
          child: Column(
            children: [
              FTextFormField(
                control: FTextFieldControl.managed(
                  initial: TextEditingValue(text: name.value),
                  onChange: (value) => name.value = value.text,
                ),
                label: Text('common.name'.i18n),
                autovalidateMode: AutovalidateMode.always,
                hint: 'extension.repo.official_repo'.i18n,
                validator: (val) => (val?.isEmpty ?? false)
                    ? 'extension.repo.name_cannot_be_empty'.i18n
                    : null,
              ),
              const SizedBox(height: 10),
              FTextFormField(
                control: FTextFieldControl.managed(
                  initial: TextEditingValue(text: url.value),
                  onChange: (value) => url.value = value.text,
                ),
                label: Text('extension.repo.url'.i18n),
                hint: 'https://miru-repo.0n0.dev/index.json',
                autovalidateMode: AutovalidateMode.always,
                validator: (value) => (value?.contains('.json') ?? false)
                    ? null
                    : 'extension.repo.url_validation_error'.i18n,
              ),
            ],
          ),
        ),
      ),
      actions: [
        FButton(
          onPress: (name.value.isEmpty || !url.value.contains('.json'))
              ? null
              : () async {
                  await MiruCoreEndpoint.setRepo(url.value, name.value);
                  ref.invalidate(extensionRepoProvider);
                  ref.read(extensionRepoProvider.future);
                  // The Extensions page keeps its own repo list, so refresh
                  // it here: otherwise the new repo appears only after a
                  // pull-to-refresh of the store.
                  ref
                      .read(extensionViewModelProvider.notifier)
                      .loadRepos(force: true);
                  if (!context.mounted) {
                    return;
                  }
                  Navigator.of(context).pop();
                },
          child: Text('common.save'.i18n),
        ),
        FButton(
          variant: .outline,
          onPress: () => Navigator.of(context).pop(),
          child: Text('common.cancel'.i18n),
        ),
      ],
    );
  }
}

class SettingExtension extends HookConsumerWidget {
  const SettingExtension({super.key, this.isMobile = false});
  final bool isMobile;

  void showRepoRemoveDialog(
    BuildContext context,
    WidgetRef ref,
    List<RepoConfig> repos,
  ) {
    showMiruDialog(
      context: context,
      builder: (context, style, animation) {
        return MiruDialog(
          direction: Axis.horizontal,
          style: style,
          animation: animation,
          body: Text(
            'extension.repo.remove_confirm_with_name'.fill({
              'name': repos.map((r) => r.name).join(', '),
            }),
          ),
          actions: [
            FButton(
              variant: .destructive,
              onPress: () async {
                for (final repo in repos) {
                  final res = await MiruCoreEndpoint.deleteRepo(repo.link);
                  logger.info('Deleted repo ${repo.link}: $res');
                }
                if (!context.mounted) {
                  return;
                }
                ref.invalidate(extensionRepoProvider);
                ref.read(extensionRepoProvider);
                // The Extensions page keeps its own repo list, so drop the
                // removed repo there too (it also clears a selection that no
                // longer matches any repo).
                ref
                    .read(extensionViewModelProvider.notifier)
                    .loadRepos(force: true);
                Navigator.of(context).pop();
              },
              child: Text('common.remove'.i18n),
            ),
            FButton(
              variant: .outline,
              onPress: () => Navigator.of(context).pop(),
              child: Text('common.cancel'.i18n),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = useState(<String>{});
    final reposAsync = ref.watch(extensionRepoProvider);
    return SettingsList(
      isMobileLayout: isMobile,
      children: [
        reposAsync.when(
          loading: () => const Center(child: FCircularProgress()),
          error: (err, st) =>
              Text('extension.repo.load_error'.fill({'error': err.toString()})),
          data: (repos) => isMobile
              ? _mobile(
                  context,
                  ref,
                  repos,
                  selected,
                  // a ticked repo may be gone by now
                  selected.value.intersection({for (final r in repos) r.link}),
                )
              : _desktop(context, ref, repos),
        ),
        if (reposAsync.value case final repos?)
          SettingGroup(children: [RepoResetTile(repos: repos)]),
      ],
    );
  }

  /// A remove button per row, adding last.
  Widget _desktop(
    BuildContext context,
    WidgetRef ref,
    List<RepoConfig> repos,
  ) => SettingGroup(
    children: [
      for (final repo in repos)
        RemovableTile(
          key: ValueKey(repo.link),
          title: repo.name,
          subtitle: repo.link,
          onRemove: () => showRepoRemoveDialog(context, ref, [repo]),
        ),
      FTile(
        prefix: const Icon(FLucideIcons.plus),
        title: Text('settings.landing.add_repo'.i18n),
        onPress: () => showMiruDialog(
          context: context,
          builder: (context, style, animation) =>
              RepoDialog(animation: animation, style: style),
        ),
      ),
    ],
  );

  /// Taps tick rows; the last row adds, or removes the ticked ones.
  Widget _mobile(
    BuildContext context,
    WidgetRef ref,
    List<RepoConfig> repos,
    ValueNotifier<Set<String>> selected,
    Set<String> ticked,
  ) => SettingGroup(
    title: 'extension.repo.management',
    children: [
      for (final repo in repos)
        FTile(
          prefix: ticked.contains(repo.link)
              ? const Icon(FLucideIcons.check)
              : const SizedBox(width: 18),
          title: Text(
            repo.name,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(repo.link),
          onPress: () => selected.value = ticked.contains(repo.link)
              ? ticked.difference({repo.link})
              : {...ticked, repo.link},
        ),
      if (ticked.isEmpty)
        FTile(
          title: Text('common.add'.i18n),
          prefix: const Icon(FLucideIcons.plus),
          onPress: () => showFDialog(
            context: context,
            builder: (context, style, animation) =>
                MobileRepoDialog(style: style.call, animation: animation),
          ),
        )
      else
        FTile(
          title: Text('common.remove'.i18n),
          prefix: const Icon(FLucideIcons.trash),
          onPress: () => showRepoRemoveDialog(context, ref, [
            for (final repo in repos)
              if (ticked.contains(repo.link)) repo,
          ]),
        ),
    ],
  );
}
