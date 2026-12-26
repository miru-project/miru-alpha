import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/core/widget/miru_segmented_control.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/widget/history_shared.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart'
    show FilterToggleButton;
import 'package:miru_alpha/utils/core/i18n.dart';

/// Search, source, status, what they leave; list / covers on the right.
/// A filter that would narrow nothing is left out, as on the phone.
class DesktopHistoryToolbar extends ConsumerWidget {
  const DesktopHistoryToolbar({
    super.key,
    required this.data,
    required this.grid,
    required this.onGrid,
    required this.onClear,
  });

  final HistoryBrowseData data;
  final bool grid;
  final ValueChanged<bool> onGrid;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = data.filter;
    final notifier = ref.read(historyBrowseProvider.notifier);
    final result = data.result;
    final bothStatuses = result.statusCounts.values.every((n) => n > 0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          // Narrow window: controls break the line, nothing overflows.
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const SizedBox(width: 280, child: _SearchField()),
              if (result.packageCounts.length > 1 || filter.package != null)
                SizedBox(
                  width: 200,
                  child: _SourceSelect(
                    counts: result.packageCounts,
                    sources: data.sources,
                    selected: filter.package,
                    onChanged: notifier.setPackage,
                  ),
                ),
              for (final MapEntry(key: status, value: count)
                  in result.statusCounts.entries)
                if (bothStatuses || filter.status == status)
                  FilterToggleButton(
                    label: '${historyStatusLabel(status)} · $count',
                    selected: filter.status == status,
                    onPress: () => notifier.toggleStatus(status),
                  ),
              if (filter.active)
                DesktopFilterStatus(
                  shown: result.count,
                  total: titleCountLabel(data.rows.length),
                  onClear: onClear,
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        MiruSegmentedControl<bool>(
          segments: [
            MiruSegment(
              value: false,
              label: 'common.list'.i18n,
              icon: FLucideIcons.list,
            ),
            MiruSegment(
              value: true,
              label: 'common.grid'.i18n,
              icon: FLucideIcons.layoutGrid,
            ),
          ],
          selected: grid,
          onSelected: onGrid,
          selectedVariant: .secondary,
          intrinsicWidth: true,
          iconOnly: true,
        ),
      ],
    );
  }
}

class _SearchField extends HookConsumerWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(historyBrowseProvider.select((f) => f.query));
    final controller = useTextEditingController(text: query);
    // Clear filters empties the field too.
    useEffect(() {
      if (controller.text != query) controller.text = query;
      return null;
    }, [query]);
    return FTextField(
      size: .sm,
      clearable: (value) => value.text.isNotEmpty,
      control: .managed(
        controller: controller,
        // The sync above lands here too, mid-build: nothing to write then.
        onChange: (value) {
          if (value.text == ref.read(historyBrowseProvider).query) return;
          ref.read(historyBrowseProvider.notifier).setQuery(value.text);
        },
      ),
      hint: 'history_tools.search_hint'.i18n,
      prefixBuilder: (context, _, _) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 10),
        child: Icon(
          FLucideIcons.search,
          size: 14,
          color: context.theme.colors.mutedForeground,
        ),
      ),
    );
  }
}

/// Most used first; the popover's own field finds one among many.
class _SourceSelect extends StatelessWidget {
  const _SourceSelect({
    required this.counts,
    required this.sources,
    required this.selected,
    required this.onChanged,
  });

  final Map<String, int> counts;
  final Map<String, ExtensionMeta> sources;
  final String? selected;
  final ValueChanged<String?> onChanged;

  String _name(String package) => sources[package]?.name ?? package;

  @override
  Widget build(BuildContext context) => FSelect<String>.searchBuilder(
    format: _name,
    filter: (query) {
      final q = query.trim().toLowerCase();
      return counts.keys.where((p) => _name(p).toLowerCase().contains(q));
    },
    contentBuilder: (context, _, packages) => [
      for (final package in packages)
        .item(
          value: package,
          prefix: switch (sources[package]) {
            final meta? => ExtensionIcon(meta: meta, size: 16),
            null => const Icon(FLucideIcons.puzzle),
          },
          // The name gives way, never the count.
          title: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  _name(package),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${counts[package]}',
                style: TextStyle(color: context.theme.colors.mutedForeground),
              ),
            ],
          ),
        ),
    ],
    control: .lifted(value: selected, onChange: onChanged),
    size: .sm,
    hint: 'download.all_extensions'.i18n,
    clearable: true,
  );
}
