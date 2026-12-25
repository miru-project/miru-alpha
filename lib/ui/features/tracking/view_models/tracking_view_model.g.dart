// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_view_model.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TrackingBrowse)
final trackingBrowseProvider = TrackingBrowseProvider._();

final class TrackingBrowseProvider
    extends $NotifierProvider<TrackingBrowse, TrackingFilter> {
  TrackingBrowseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackingBrowseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackingBrowseHash();

  @$internal
  @override
  TrackingBrowse create() => TrackingBrowse();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackingFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackingFilter>(value),
    );
  }
}

String _$trackingBrowseHash() => r'67253cff55c470a0384426d4b8c1f72c067f750b';

abstract class _$TrackingBrowse extends $Notifier<TrackingFilter> {
  TrackingFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TrackingFilter, TrackingFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TrackingFilter, TrackingFilter>,
              TrackingFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
