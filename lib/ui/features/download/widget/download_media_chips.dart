import 'package:flutter/widgets.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The media-type facet row every downloads screen leads with.
///
/// The pills are the search page's own [SearchPill] — one filter chip class
/// across features, so the downloads screens read as the same app as the
/// search tab instead of a second chip vocabulary.
///
/// The height matches the Favorite tab's tag row exactly: a 28px pill inside
/// a 44px touch target. These screens used to draw a 36px pill, which made
/// the same component read as a different, heavier control here than on the
/// Favorite tab beside it.
class DownloadMediaChips extends StatelessWidget {
  const DownloadMediaChips({
    super.key,
    required this.value,
    required this.onChanged,
    this.counts,
  });

  final DownloadMediaFilter value;
  final ValueChanged<DownloadMediaFilter> onChanged;

  /// How many items sit behind each facet, keyed by the filter.
  ///
  /// The counts are information scent: without them a user has to tap every
  /// facet to discover which media the screen actually holds, and a facet
  /// that happens to be empty reads as broken rather than as empty.
  final Map<DownloadMediaFilter, int>? counts;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          for (final filter in DownloadMediaFilter.values)
            SizedBox(
              height: 44,
              child: Center(
                child: SearchPill(
                  label: labelFor(filter),
                  selected: filter == value,
                  onTap: () => onChanged(filter),
                  count: counts?[filter],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The facet's label. Public so the shared chip rail can build the same
  /// pills without duplicating the mapping.
  static String labelFor(DownloadMediaFilter filter) => switch (filter) {
    DownloadMediaFilter.all => 'common.all'.i18n,
    DownloadMediaFilter.video => 'media.video'.i18n,
    DownloadMediaFilter.manga => 'media.manga'.i18n,
    // The facet row is plural ('All / Video / Manga / Novels'); the rest of
    // the app says 'Novel' for the single medium, so this screen owns its key.
    DownloadMediaFilter.novel => 'download.media_novels'.i18n,
  };
}
