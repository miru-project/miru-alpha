import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';

/// The top bar's media type, applied the same way by every home section.
ExtensionType watchHomeType(WidgetRef ref) =>
    ref.watch(homeDashboardProvider.select((s) => s.type));

/// One row per series of the selected type, hidden sources left out. Reads
/// the unfiltered history: the History page's own filters stay there.
List<History> watchHomeHistory(WidgetRef ref) {
  final type = watchHomeType(ref);
  final hidden = watchHiddenExtensions(ref);
  final rows = ref.watch(historyPageProvider.select((s) => s.history));
  return [
    for (final h in consolidateLatestBySeries(rows))
      if (!hidden.contains(h.package) &&
          (type == ExtensionType.all || h.extensionType == type))
        h,
  ];
}

/// Favorites of the selected type, hidden sources left out.
List<Favorite> watchHomeFavorites(WidgetRef ref) {
  final type = watchHomeType(ref);
  final hidden = watchHiddenExtensions(ref);
  return [
    for (final f in ref.watch(favoritePageProvider.select((s) => s.favorites)))
      if (!hidden.contains(f.package) &&
          (type == ExtensionType.all || stringToExtensionType(f.type) == type))
        f,
  ];
}
