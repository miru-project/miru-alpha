// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_trending_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Catalogue the home trending rail shows. In-memory like the banner's
/// selection; AniList is the default because it needs no credential.

@ProviderFor(HomeTrendingSource)
final homeTrendingSourceProvider = HomeTrendingSourceProvider._();

/// Catalogue the home trending rail shows. In-memory like the banner's
/// selection; AniList is the default because it needs no credential.
final class HomeTrendingSourceProvider
    extends $NotifierProvider<HomeTrendingSource, HomeBannerSource> {
  /// Catalogue the home trending rail shows. In-memory like the banner's
  /// selection; AniList is the default because it needs no credential.
  HomeTrendingSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeTrendingSourceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeTrendingSourceHash();

  @$internal
  @override
  HomeTrendingSource create() => HomeTrendingSource();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeBannerSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeBannerSource>(value),
    );
  }
}

String _$homeTrendingSourceHash() =>
    r'c41e57a4d441ff65753539bf1fc5864445f32ea9';

/// Catalogue the home trending rail shows. In-memory like the banner's
/// selection; AniList is the default because it needs no credential.

abstract class _$HomeTrendingSource extends $Notifier<HomeBannerSource> {
  HomeBannerSource build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HomeBannerSource, HomeBannerSource>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HomeBannerSource, HomeBannerSource>,
              HomeBannerSource,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Trending catalogue for the home rail, from the selected
/// [HomeTrendingSource]: AniList's public trending list (anime and manga
/// mixed) or TMDB's weekly trending (movies and TV mixed).
///
/// keepAlive so revisiting the home tab never re-queries the API; the fetch
/// re-runs only when the source changes or through [refresh]. The fetch
/// rides the backend proxy, so it holds on the global connection gate until
/// the core is online.

@ProviderFor(HomeTrending)
final homeTrendingProvider = HomeTrendingProvider._();

/// Trending catalogue for the home rail, from the selected
/// [HomeTrendingSource]: AniList's public trending list (anime and manga
/// mixed) or TMDB's weekly trending (movies and TV mixed).
///
/// keepAlive so revisiting the home tab never re-queries the API; the fetch
/// re-runs only when the source changes or through [refresh]. The fetch
/// rides the backend proxy, so it holds on the global connection gate until
/// the core is online.
final class HomeTrendingProvider
    extends $AsyncNotifierProvider<HomeTrending, List<HomeTrendingItem>> {
  /// Trending catalogue for the home rail, from the selected
  /// [HomeTrendingSource]: AniList's public trending list (anime and manga
  /// mixed) or TMDB's weekly trending (movies and TV mixed).
  ///
  /// keepAlive so revisiting the home tab never re-queries the API; the fetch
  /// re-runs only when the source changes or through [refresh]. The fetch
  /// rides the backend proxy, so it holds on the global connection gate until
  /// the core is online.
  HomeTrendingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeTrendingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeTrendingHash();

  @$internal
  @override
  HomeTrending create() => HomeTrending();
}

String _$homeTrendingHash() => r'40980f2a54b256863fa4ca54bf860b14a2a01b72';

/// Trending catalogue for the home rail, from the selected
/// [HomeTrendingSource]: AniList's public trending list (anime and manga
/// mixed) or TMDB's weekly trending (movies and TV mixed).
///
/// keepAlive so revisiting the home tab never re-queries the API; the fetch
/// re-runs only when the source changes or through [refresh]. The fetch
/// rides the backend proxy, so it holds on the global connection gate until
/// the core is online.

abstract class _$HomeTrending extends $AsyncNotifier<List<HomeTrendingItem>> {
  FutureOr<List<HomeTrendingItem>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<HomeTrendingItem>>, List<HomeTrendingItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<HomeTrendingItem>>,
                List<HomeTrendingItem>
              >,
              AsyncValue<List<HomeTrendingItem>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
