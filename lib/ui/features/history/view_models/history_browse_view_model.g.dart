// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_browse_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(HistoryBrowse)
final historyBrowseProvider = HistoryBrowseProvider._();

final class HistoryBrowseProvider
    extends $NotifierProvider<HistoryBrowse, HistoryFilter> {
  HistoryBrowseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyBrowseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyBrowseHash();

  @$internal
  @override
  HistoryBrowse create() => HistoryBrowse();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HistoryFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HistoryFilter>(value),
    );
  }
}

String _$historyBrowseHash() => r'39bec72fddbacd4b5262cc6c5346ffcdd1bab030';

abstract class _$HistoryBrowse extends $Notifier<HistoryFilter> {
  HistoryFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HistoryFilter, HistoryFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HistoryFilter, HistoryFilter>,
              HistoryFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
