import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/ui/core/widget/miru_segmented_control.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart'
    show FilterToggleButton;
import 'package:miru_alpha/ui/features/tracking/view_models/tracking_view_model.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_labels.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Kind of title, the lists with their counts (press again to clear); search
/// at the right end. One list narrows nothing: no button, as on the phone.
class DesktopTrackingToolbar extends ConsumerWidget {
  const DesktopTrackingToolbar({
    super.key,
    required this.filter,
    required this.counts,
  });

  final TrackingFilter filter;
  final Map<TrackingList, int> counts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(trackingBrowseProvider.notifier);
    final media = filter.tracker.media;
    // Narrow window: filters break the line, search keeps its corner.
    final filters = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (media.length > 1)
          MiruSegmentedControl<TrackingMedia>(
            segments: [
              for (final m in media)
                MiruSegment(value: m, label: trackingMediaLabel(m)),
            ],
            selected: filter.media,
            onSelected: notifier.setMedia,
            // 32 with its track, like the field and the buttons beside it.
            dense: true,
            denseSegmentHeight: 26,
          ),
        if (counts.length > 1 || filter.list != null)
          for (final MapEntry(key: list, value: count) in counts.entries)
            FilterToggleButton(
              label: '${trackingListLabel(list, filter.media)} · $count',
              selected: list == filter.list,
              onPress: () => notifier.toggleList(list),
            ),
      ],
    );
    return Row(
      crossAxisAlignment: .start,
      spacing: 16,
      children: [
        Expanded(child: filters),
        if (counts.isNotEmpty)
          const SizedBox(width: 280, child: _SearchField()),
      ],
    );
  }
}

class _SearchField extends HookConsumerWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(trackingBrowseProvider.select((f) => f.query));
    final controller = useTextEditingController(text: query);
    // Clear filters and another tracker empty the field too.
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
          if (value.text == ref.read(trackingBrowseProvider).query) return;
          ref.read(trackingBrowseProvider.notifier).setQuery(value.text);
        },
      ),
      hint: 'tracking.search_hint'.i18n,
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
