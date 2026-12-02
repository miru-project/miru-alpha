// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'download_sheet_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
/// the ladder, and remember the quality the user keeps.
///
/// The phases stay explicit rather than one `AsyncValue` over the whole flow,
/// because each can fail alone: a failed probe must leave the resolved stream
/// downloadable at its own url, and a failed mirror resolve must leave the list
/// on screen so another mirror can be tried.

@ProviderFor(DownloadSheetController)
final downloadSheetControllerProvider = DownloadSheetControllerFamily._();

/// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
/// the ladder, and remember the quality the user keeps.
///
/// The phases stay explicit rather than one `AsyncValue` over the whole flow,
/// because each can fail alone: a failed probe must leave the resolved stream
/// downloadable at its own url, and a failed mirror resolve must leave the list
/// on screen so another mirror can be tried.
final class DownloadSheetControllerProvider
    extends $NotifierProvider<DownloadSheetController, DownloadSheetState> {
  /// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
  /// the ladder, and remember the quality the user keeps.
  ///
  /// The phases stay explicit rather than one `AsyncValue` over the whole flow,
  /// because each can fail alone: a failed probe must leave the resolved stream
  /// downloadable at its own url, and a failed mirror resolve must leave the list
  /// on screen so another mirror can be tried.
  DownloadSheetControllerProvider._({
    required DownloadSheetControllerFamily super.from,
    required DownloadTarget super.argument,
  }) : super(
         retry: null,
         name: r'downloadSheetControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$downloadSheetControllerHash();

  @override
  String toString() {
    return r'downloadSheetControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DownloadSheetController create() => DownloadSheetController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DownloadSheetState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DownloadSheetState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DownloadSheetControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$downloadSheetControllerHash() =>
    r'de9f14826f63136713dca39d2c681cd21e0aba65';

/// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
/// the ladder, and remember the quality the user keeps.
///
/// The phases stay explicit rather than one `AsyncValue` over the whole flow,
/// because each can fail alone: a failed probe must leave the resolved stream
/// downloadable at its own url, and a failed mirror resolve must leave the list
/// on screen so another mirror can be tried.

final class DownloadSheetControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          DownloadSheetController,
          DownloadSheetState,
          DownloadSheetState,
          DownloadSheetState,
          DownloadTarget
        > {
  DownloadSheetControllerFamily._()
    : super(
        retry: null,
        name: r'downloadSheetControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
  /// the ladder, and remember the quality the user keeps.
  ///
  /// The phases stay explicit rather than one `AsyncValue` over the whole flow,
  /// because each can fail alone: a failed probe must leave the resolved stream
  /// downloadable at its own url, and a failed mirror resolve must leave the list
  /// on screen so another mirror can be tried.

  DownloadSheetControllerProvider call(DownloadTarget target) =>
      DownloadSheetControllerProvider._(argument: target, from: this);

  @override
  String toString() => r'downloadSheetControllerProvider';
}

/// Drives one sheet: fetch the mirror list, resolve the chosen mirror, probe
/// the ladder, and remember the quality the user keeps.
///
/// The phases stay explicit rather than one `AsyncValue` over the whole flow,
/// because each can fail alone: a failed probe must leave the resolved stream
/// downloadable at its own url, and a failed mirror resolve must leave the list
/// on screen so another mirror can be tried.

abstract class _$DownloadSheetController extends $Notifier<DownloadSheetState> {
  late final _$args = ref.$arg as DownloadTarget;
  DownloadTarget get target => _$args;

  DownloadSheetState build(DownloadTarget target);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DownloadSheetState, DownloadSheetState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DownloadSheetState, DownloadSheetState>,
              DownloadSheetState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
