import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/extension.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/ui/core/dialog/extension_import_dialog.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/features/extension/view_models/extension_view_model.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_desktop_table.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_store_card.dart';
import 'package:miru_alpha/ui/features/search/widget/extension_load_status.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/search_scope.dart';
import 'package:miru_alpha/ui/features/setting/settings_dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/version_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/store/storage_index.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Shared gutter with the desktop home dashboard.
const _kGutter = 28.0;

/// The extensions page's view mode (mock: compact grid / table layout).
enum _ExtViewMode { grid, table }

/// Desktop `/extension` page (mock "Miru Alpha Extensions" grid + table):
/// header with a repo-count badge and the repo actions behind a dropdown,
/// install-status tabs beside search/media/language selects and a grid/table
/// switch, a repo summary bar, then the store-card grid or the data table.
/// Desktop-layout exclusive — the mobile tab keeps its slivers.
class ExtensionDesktopView extends HookConsumerWidget {
  const ExtensionDesktopView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.watch(extensionViewModelProvider);
    final notifier = ref.read(extensionViewModelProvider.notifier);
    final searchController = useTextEditingController(text: viewModel.query);
    // Header search targets this field (find-in-page) and can clear the
    // query; keep the field in step with the view-model.
    final searchFocus = usePageSearchFocus(ref, SearchScopeKind.extensions);
    useEffect(() {
      if (searchController.text != viewModel.query) {
        searchController.text = viewModel.query;
      }
      return null;
    }, [viewModel.query]);
    // Language facet is page-local: the backend exposes per-source langs on
    // the entries themselves, and no other surface consumes the selection.
    final lang = useState<String?>(null);
    final viewMode = useState<_ExtViewMode>(_ExtViewMode.grid);
    // Feeds the collapsing title, driven by the store grid's own scroll —
    // the desktop counterpart of the mobile tab's collapsing title sliver.
    final titleFold = useValueNotifier(0.0);

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) notifier.loadRepos();
      });
      return null;
    }, const []);

    final counts = notifier.statusCounts;
    final total = counts.available + counts.installed;
    final repoCount = viewModel.repos.length;

    // Watched once for the whole page: every card/row derives its install
    // story from the same two sets, and the model-class twin feeds the
    // website / error-dialog actions.
    final installedPackages = ref.watch(
      extensionViewModelProvider.select((e) => e.installedPackages),
    );
    final installedMeta = ref.watch(
      extensionViewModelProvider.select((e) => e.metadata),
    );
    final modelMetas = ref.watch(
      extensionPageProvider.select((e) => e.metaData),
    );

    Future<void> install(DomainExtensionMeta data, String repoUrl) async {
      await notifier.installPackage(data.packageName, repoUrl);
      if (context.mounted) {
        iconsMessageToast(
          title: 'Installed ${data.name}',
          icon: FLucideIcons.blocks,
          duration: 1,
        );
      }
    }

    Future<void> uninstall(DomainExtensionMeta data) async {
      await notifier.uninstallPackage(data.packageName);
      if (context.mounted) {
        iconsMessageToast(
          title: 'Uninstalled ${data.name}',
          icon: FLucideIcons.blocks,
          duration: 1,
        );
      }
    }

    ExtensionStoreRowData buildRow(DomainExtensionMeta data, String repoUrl) {
      final installed = installedPackages.contains(data.packageName);
      final installedVersion = installed
          ? installedMeta
                    .where((e) => e.packageName == data.packageName)
                    .firstOrNull
                    ?.version ??
                ''
          : '';
      final needUpdate =
          installed &&
          VersionUtil.isVersionGreaterThan(
            data.version,
            installedVersion.isEmpty ? '0.0.0' : installedVersion,
          );
      // The model-class twin of this repo entry: the webview param and the
      // error dialog speak [ExtensionMeta], the repo list speaks the domain
      // one.
      final modelMeta = modelMetas
          .where((m) => m.packageName == data.packageName)
          .firstOrNull;
      return ExtensionStoreRowData(
        data: data,
        repoUrl: repoUrl,
        repoLabel: Uri.tryParse(repoUrl)?.host,
        installed: installed,
        installedVersion: installedVersion,
        needUpdate: needUpdate,
        onInstall: () => install(data, repoUrl),
        onUninstall: () => uninstall(data),
        onOpenWebsite: modelMeta == null || modelMeta.webSite.isEmpty
            ? null
            : () => context.push(
                '/mobileWebView',
                extra: WebviewParam(meta: modelMeta, url: modelMeta.webSite),
              ),
        onDetails: modelMeta == null
            ? null
            : () => showExtensionError(context, modelMeta),
        onSettings: () => context.push<ExtensionSettingParam>(
          '/extensionSettings',
          extra: ExtensionSettingParam(pkg: data.packageName, name: data.name),
        ),
      );
    }

    final rows = <ExtensionStoreRowData>[
      for (final repo in viewModel.extensions)
        for (final e in repo.extensions) buildRow(e, repo.url),
    ];
    final langs = {for (final r in rows) r.data.lang.toUpperCase()}.toList()
      ..sort();

    final allowNsfw = MiruSettings.getSettingSync<bool>(SettingKey.enableNSFW);
    final visibleRows = rows.where((r) {
      final data = r.data;
      if (!allowNsfw && data.nsfw) return false;
      final query = viewModel.query;
      if (query.isNotEmpty &&
          !data.name.toLowerCase().contains(query) &&
          !(data.description?.toLowerCase().contains(query) ?? false)) {
        return false;
      }
      if (viewModel.typeFilter != ExtensionType.all &&
          data.type != viewModel.typeFilter) {
        return false;
      }
      if (lang.value != null && data.lang.toUpperCase() != lang.value) {
        return false;
      }
      return switch (viewModel.installFilter) {
        ExtensionInstallStatus.installed => r.installed,
        ExtensionInstallStatus.notInstalled => !r.installed,
        ExtensionInstallStatus.updates => r.needUpdate,
        ExtensionInstallStatus.all => true,
      };
    }).toList();
    final pendingUpdates = rows.where((r) => r.needUpdate).toList();

    Future<void> updateAll() async {
      for (final row in pendingUpdates) {
        await install(row.data, row.repoUrl);
      }
    }

    return ColoredBox(
      color: context.theme.colors.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_kGutter, 22, _kGutter, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Page header: title + repo-count badge on the left; repo
            // actions, bulk update and the grid/table switch pinned to the
            // right end of the same row.
            //
            // The controls need ~1010px, so below that they wrap onto a
            // second line rather than overflowing the row.
            LayoutBuilder(
              builder: (context, constraints) {
                final heading = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Only the big word folds; the count badge and the
                    // action buttons below stay measurable while it shrinks.
                    CollapsingPageTitle(
                      offset: titleFold,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'extension.name'.i18n,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.theme.typography.body.xl3.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Centred, not baseline-aligned: this badge is the
                          // same 24px chip the search page's "N active
                          // sources" renders beside its title, and the two
                          // pages read as one header system only if the badge
                          // lands on the same y. Baseline alignment put it
                          // 6px lower here than there.
                          SmallBadge(
                            label: '$total in $repoCount repos',
                            // Outline, matching the search page's "N active
                            // sources": the two headers are the same element in
                            // two places, so they also share the chip variant.
                            variant: .outline,
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final actions = <Widget>[
                  FTooltip(
                    tipBuilder: (_, _) => Text('extension.refresh_list'.i18n),
                    child: FButton.icon(
                      variant: .outline,
                      size: .sm,
                      semanticsLabel: 'extension.refresh_list'.i18n,
                      onPress: viewModel.isLoading
                          ? null
                          : () {
                              notifier.loadRepos(force: true);
                              ref
                                  .read(extensionPageProvider.notifier)
                                  .loadRepos(force: true);
                            },
                      child: viewModel.isLoading
                          ? const FCircularProgress()
                          : const Icon(FLucideIcons.refreshCw),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // The repo-creation actions live behind one dropdown —
                  // four same-weight buttons on the header edge crowded the
                  // toolbar's search field (round-4 review).
                  FPopoverMenu.tiles(
                    menu: [
                      FTileGroup(
                        children: [
                          FTile(
                            prefix: const Icon(
                              FLucideIcons.folderGit2,
                              size: 15,
                            ),
                            title: Text('extension.repos'.i18n),
                            onPress: () => showSettingsDialog(
                              context,
                              section: .extension,
                            ),
                          ),
                          FTile(
                            prefix: const Icon(FLucideIcons.link, size: 15),
                            title: Text('extension.import.title'.i18n),
                            onPress: () => showExtensionImportDialog(context),
                          ),
                        ],
                      ),
                    ],
                    builder: (context, popoverController, _) => FButton(
                      variant: .outline,
                      size: .sm,
                      mainAxisSize: .min,
                      onPress: popoverController.show,
                      prefix: const Icon(FLucideIcons.folderGit2, size: 14),
                      suffix: const Icon(FLucideIcons.chevronDown, size: 14),
                      child: Text('extension.manage_repos'.i18n),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FButton(
                    variant: .primary,
                    size: .sm,
                    mainAxisSize: .min,
                    onPress: pendingUpdates.isEmpty ? null : updateAll,
                    prefix: const Icon(
                      FLucideIcons.circleFadingArrowUp,
                      size: 14,
                    ),
                    child: Text(
                      'extension.update_all'.i18n.fill({
                        'count': '${pendingUpdates.length}',
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MiruSegmentedControl<_ExtViewMode>(
                    segments: [
                      MiruSegment(
                        value: _ExtViewMode.grid,
                        label: 'common.grid'.i18n,
                        icon: FLucideIcons.layoutGrid,
                      ),
                      MiruSegment(
                        value: _ExtViewMode.table,
                        label: 'common.list'.i18n,
                        icon: FLucideIcons.list,
                      ),
                    ],
                    selected: viewMode.value,
                    onSelected: (v) => viewMode.value = v,
                    intrinsicWidth: true,
                    iconOnly: true,
                    trackColor: context.theme.colors.muted,
                  ),
                ];

                if (constraints.maxWidth >= 1100) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [heading, const Spacer(), ...actions],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    heading,
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: actions,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            // Toolbar: install-status tabs, media + language selects, then
            // the search field last and flexible so it reaches the page's
            // right edge instead of being a fixed 250px box in the middle.
            // A Wrap keeps the fixed filters from clipping their tail on
            // narrow windows; the search field sits outside it, expanded.
            LayoutBuilder(
              builder: (context, constraints) {
                final tabs = MiruSegmentedControl<String>(
                  segments: [
                    MiruSegment(
                      value: 'extension.all',
                      label: '${'common.all'.i18n} ($total)',
                    ),
                    MiruSegment(
                      value: 'extension.installed',
                      label:
                          '${'extension.installed'.i18n} (${counts.installed})',
                    ),
                    MiruSegment(
                      value: 'extension.not_installed',
                      label:
                          '${'extension.not_installed'.i18n} (${counts.available})',
                    ),
                    MiruSegment(
                      value: 'extension.updates',
                      label: '${'extension.updates'.i18n} (${counts.updates})',
                    ),
                  ],
                  selected: switch (viewModel.installFilter) {
                    ExtensionInstallStatus.installed => 'extension.installed',
                    ExtensionInstallStatus.notInstalled =>
                      'extension.not_installed',
                    ExtensionInstallStatus.updates => 'extension.updates',
                    ExtensionInstallStatus.all => 'extension.all',
                  },
                  onSelected: notifier.filterByInstallStatus,
                  intrinsicWidth: true,
                  trackColor: context.theme.colors.muted,
                );
                final selects = [
                  SizedBox(
                    width: 150,
                    child: FSelect<ExtensionType?>(
                      control: .managed(
                        initial: viewModel.typeFilter == ExtensionType.all
                            ? null
                            : viewModel.typeFilter,
                        onChange: (v) =>
                            notifier.filterByType(v ?? ExtensionType.all),
                      ),
                      hint: 'search.media_label'.i18n,
                      items: {
                        '${'search.media_label'.i18n}: ${'common.all'.i18n}':
                            ExtensionType.all,
                        for (final t in const [
                          ExtensionType.bangumi,
                          ExtensionType.manga,
                          ExtensionType.fikushon,
                        ])
                          '${'search.media_label'.i18n}: ${extensionTypeLabel(t)}':
                              t,
                      },
                    ),
                  ),
                  SizedBox(
                    width: 150,
                    child: FSelect<String?>(
                      control: .managed(
                        initial: lang.value,
                        onChange: (v) => lang.value = v,
                      ),
                      hint: 'extension.lang'.i18n,
                      items: {
                        'common.all'.i18n: null,
                        for (final l in langs) l: l,
                      },
                    ),
                  ),
                ];

                final search = searchField(
                  controller: searchController,
                  focusNode: searchFocus,
                  hint: 'extension.search_hint'.i18n,
                  onChange: notifier.filterByQuery,
                  onSubmit: (_) {},
                );

                // Wide: one row, the search field takes the remaining width
                // and ends at the page edge. Narrow: the filters wrap and the
                // field keeps a full-width line of its own.
                //
                // The threshold is generous (1200, not 900): the tabs plus two
                // 150px selects already consume ~850px, so a lower cutoff left
                // the Expanded search field with zero width.
                if (constraints.maxWidth >= 1200) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 6,
                    children: [
                      tabs,
                      ...selects,
                      Expanded(child: search),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [tabs, ...selects],
                    ),
                    search,
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            // Repo summary bar (mock): live filtered count + repo count.
            Text(
              'extension.store_summary'.i18n.fill({
                'count': '${visibleRows.length}',
                'repos': '$repoCount',
              }),
              style: context.theme.typography.body.sm.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            Container(height: 0.5, color: context.theme.colors.border),
            const SizedBox(height: 14),
            // The update-queue banner: a lone card floating in the 2-column
            // grid read as an empty page (round-4 review) — the pending set
            // gets its own summary row with the bulk action at hand.
            if (viewModel.installFilter == ExtensionInstallStatus.updates &&
                visibleRows.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.theme.colors.muted.withAlpha(51),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.theme.colors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      FLucideIcons.circleFadingArrowUp,
                      size: 15,
                      color: context.theme.colors.mutedForeground,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'extension.updates_banner'.i18n.fill({
                        'count': '${visibleRows.length}',
                      }),
                      style: context.theme.typography.body.md.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    FButton(
                      variant: .primary,
                      size: .sm,
                      mainAxisSize: .min,
                      onPress: updateAll,
                      prefix: const Icon(
                        FLucideIcons.circleFadingArrowUp,
                        size: 14,
                      ),
                      child: Text(
                        'extension.update_all'.i18n.fill({
                          'count': '${visibleRows.length}',
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Expanded(
              child: ScrollOffsetReporter(
                offset: titleFold,
                child: viewModel.isLoading && rows.isEmpty
                    ? const LoadingState()
                    : visibleRows.isEmpty
                    ? _emptyState(
                        context,
                        updatesOnly:
                            viewModel.installFilter ==
                            ExtensionInstallStatus.updates,
                      )
                    : viewMode.value == _ExtViewMode.grid
                    ? _grid(visibleRows)
                    : SingleChildScrollView(
                        child: ExtensionDesktopTable(rows: visibleRows),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The mock's filtered-to-nothing box: icon chip, title, hint — no CTA.
  /// The Updates tab gets its own up-to-date copy (round-5 review): the
  /// generic search copy reads as a dead end there.
  Widget _emptyState(BuildContext context, {required bool updatesOnly}) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Center(
      child: Container(
        width: 560,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: colors.muted.withAlpha(51),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.muted.withAlpha(153),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(
                updatesOnly ? FLucideIcons.circleCheck : FLucideIcons.puzzle,
                size: 20,
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              updatesOnly
                  ? 'extension.up_to_date_title'.i18n
                  : 'extension.no_match_title'.i18n,
              style: typography.body.md.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Text(
                updatesOnly
                    ? 'extension.up_to_date_hint'.i18n
                    : 'extension.no_match_hint'.i18n,
                textAlign: TextAlign.center,
                style: typography.body.sm.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The mock's grid: 2 columns of row cards. A GridView with a fixed row
  /// aspect — the IntrinsicHeight+Expanded stretch variant crashes the card's
  /// flex label under the intrinsic pass (unbounded width).
  Widget _grid(List<ExtensionStoreRowData> rows) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns = (constraints.maxWidth / 420).floor().clamp(1, 2);
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
          // 28 padding + a 40px icon beside three ~18px text lines ≈ 96px.
          childAspectRatio: cardWidth / 110,
          children: [for (final row in rows) _card(row)],
        );
      },
    );
  }

  Widget _card(ExtensionStoreRowData row) => ExtensionStoreCard(
    key: ValueKey(row.data.packageName),
    data: row.data,
    installed: row.installed,
    installedVersion: row.installedVersion,
    needUpdate: row.needUpdate,
    repoLabel: row.repoLabel,
    onInstall: row.onInstall,
    onUninstall: row.onUninstall,
    onOpenWebsite: row.onOpenWebsite,
    onDetails: row.onDetails,
    onSettings: row.onSettings,
  );
}
