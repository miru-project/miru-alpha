// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'download_sizes_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(DownloadSizesNotifier)
final downloadSizesProvider = DownloadSizesNotifierProvider._();

final class DownloadSizesNotifierProvider
    extends $AsyncNotifierProvider<DownloadSizesNotifier, DownloadSizeIndex> {
  DownloadSizesNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'downloadSizesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$downloadSizesNotifierHash();

  @$internal
  @override
  DownloadSizesNotifier create() => DownloadSizesNotifier();
}

String _$downloadSizesNotifierHash() =>
    r'519dd34151ba924128ba5b2c041e5d9fe2c1e4f2';

abstract class _$DownloadSizesNotifier
    extends $AsyncNotifier<DownloadSizeIndex> {
  FutureOr<DownloadSizeIndex> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DownloadSizeIndex>, DownloadSizeIndex>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DownloadSizeIndex>, DownloadSizeIndex>,
              AsyncValue<DownloadSizeIndex>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
