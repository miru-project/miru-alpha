import 'package:miru_alpha/data/services/trackers/anilist_tracker.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'anilist_provider.g.dart';

/// The signed-in AniList user; null = signed out, an error = couldn't ask.
@riverpod
class AnilistAccount extends _$AnilistAccount {
  @override
  Future<AnilistUser?> build() async {
    // Home asks at launch, before the core listens.
    await ref.watch(backendConnectionProvider.future);
    return AniListProvider.viewer();
  }

  Future<void> login() =>
      ref.read(trackingLoginProvider.notifier).start(const AnilistTracker());

  Future<void> logout() async {
    await AniListProvider.logout();
    if (ref.mounted) state = const AsyncData(null);
  }
}

@riverpod
class AnilistCollectionNotifier extends _$AnilistCollectionNotifier {
  @override
  FutureOr<List<AnilistList>> build(AnilistType type) async {
    final user = await ref.watch(anilistAccountProvider.future);
    if (user == null) return [];
    return await AniListProvider.getCollection(type, user.id);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final user = ref.read(anilistAccountProvider).value;
      if (user == null) return [];
      return await AniListProvider.getCollection(type, user.id);
    });
  }
}
