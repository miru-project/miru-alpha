import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';

/// Stored detail (synopsis, tags, episode list) behind a history row, for the
/// home stage. Local DB only; null when nothing is stored.
final homeStageDetailProvider =
    FutureProvider.family<Detail?, HistorySeriesKey>(
      (ref, key) => fetchDetailFromDb(key.package, key.detailUrl),
    );
