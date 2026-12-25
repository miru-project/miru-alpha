// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'detail_page_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Per title: detail pages stack, each keeps its own group.

@ProviderFor(DetailPageProvider)
final detailPageProviderProvider = DetailPageProviderFamily._();

/// Per title: detail pages stack, each keeps its own group.
final class DetailPageProviderProvider
    extends $NotifierProvider<DetailPageProvider, DetailPageProviderState> {
  /// Per title: detail pages stack, each keeps its own group.
  DetailPageProviderProvider._({
    required DetailPageProviderFamily super.from,
    required DetailRef super.argument,
  }) : super(
         retry: null,
         name: r'detailPageProviderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$detailPageProviderHash();

  @override
  String toString() {
    return r'detailPageProviderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DetailPageProvider create() => DetailPageProvider();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DetailPageProviderState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DetailPageProviderState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DetailPageProviderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$detailPageProviderHash() =>
    r'fa3a5294e56f7700c82b1d8f91f30c83d979e520';

/// Per title: detail pages stack, each keeps its own group.

final class DetailPageProviderFamily extends $Family
    with
        $ClassFamilyOverride<
          DetailPageProvider,
          DetailPageProviderState,
          DetailPageProviderState,
          DetailPageProviderState,
          DetailRef
        > {
  DetailPageProviderFamily._()
    : super(
        retry: null,
        name: r'detailPageProviderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Per title: detail pages stack, each keeps its own group.

  DetailPageProviderProvider call(DetailRef title) =>
      DetailPageProviderProvider._(argument: title, from: this);

  @override
  String toString() => r'detailPageProviderProvider';
}

/// Per title: detail pages stack, each keeps its own group.

abstract class _$DetailPageProvider extends $Notifier<DetailPageProviderState> {
  late final _$args = ref.$arg as DetailRef;
  DetailRef get title => _$args;

  DetailPageProviderState build(DetailRef title);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<DetailPageProviderState, DetailPageProviderState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DetailPageProviderState, DetailPageProviderState>,
              DetailPageProviderState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
