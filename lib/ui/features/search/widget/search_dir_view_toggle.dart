import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';

/// How the source directory presents itself: the card grid or the data table.
///
/// Declared beside the toggle that switches it; the directory and the page both
/// read it from here so neither has to reach into the other.
enum SearchDirViewMode { grid, list }

/// The directory's grid/list switch — icon-only, sized to close the "Search"
/// title row.
class SearchDirViewToggle extends StatelessWidget {
  const SearchDirViewToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SearchDirViewMode value;
  final ValueChanged<SearchDirViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    // Icon-only: the pictograms read faster than the words and keep the toggle
    // narrow enough to sit at the end of the title row. Each segment is an
    // FButton with the selected one on the secondary variant.
    return MiruSegmentedControl<SearchDirViewMode>(
      segments: const [
        MiruSegment(
          value: SearchDirViewMode.grid,
          label: 'Grid',
          icon: FLucideIcons.layoutGrid,
        ),
        MiruSegment(
          value: SearchDirViewMode.list,
          label: 'List',
          icon: FLucideIcons.list,
        ),
      ],
      selected: value,
      onSelected: onChanged,
      selectedVariant: .secondary,
      intrinsicWidth: true,
      iconOnly: true,
    );
  }
}
