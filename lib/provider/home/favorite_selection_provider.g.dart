// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'favorite_selection_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Batch editing on the mobile Favorites page: the ticked titles, null while
/// not selecting. Shared, because the shell swaps its nav bar for the actions.
///
/// Ticks survive a filter change; titles that stop being favorites drop out.

@ProviderFor(FavoriteSelection)
final favoriteSelectionProvider = FavoriteSelectionProvider._();

/// Batch editing on the mobile Favorites page: the ticked titles, null while
/// not selecting. Shared, because the shell swaps its nav bar for the actions.
///
/// Ticks survive a filter change; titles that stop being favorites drop out.
final class FavoriteSelectionProvider
    extends $NotifierProvider<FavoriteSelection, Set<Favorite>?> {
  /// Batch editing on the mobile Favorites page: the ticked titles, null while
  /// not selecting. Shared, because the shell swaps its nav bar for the actions.
  ///
  /// Ticks survive a filter change; titles that stop being favorites drop out.
  FavoriteSelectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'favoriteSelectionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$favoriteSelectionHash();

  @$internal
  @override
  FavoriteSelection create() => FavoriteSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<Favorite>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<Favorite>?>(value),
    );
  }
}

String _$favoriteSelectionHash() => r'2426e8d44502b3b77408d13580336870a1dfb7f1';

/// Batch editing on the mobile Favorites page: the ticked titles, null while
/// not selecting. Shared, because the shell swaps its nav bar for the actions.
///
/// Ticks survive a filter change; titles that stop being favorites drop out.

abstract class _$FavoriteSelection extends $Notifier<Set<Favorite>?> {
  Set<Favorite>? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<Favorite>?, Set<Favorite>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<Favorite>?, Set<Favorite>?>,
              Set<Favorite>?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
