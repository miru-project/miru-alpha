// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracker_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every tracking service, in tab order. Add new ones here.

@ProviderFor(trackers)
final trackersProvider = TrackersProvider._();

/// Every tracking service, in tab order. Add new ones here.

final class TrackersProvider
    extends $FunctionalProvider<List<Tracker>, List<Tracker>, List<Tracker>>
    with $Provider<List<Tracker>> {
  /// Every tracking service, in tab order. Add new ones here.
  TrackersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackersHash();

  @$internal
  @override
  $ProviderElement<List<Tracker>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Tracker> create(Ref ref) {
    return trackers(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Tracker> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Tracker>>(value),
    );
  }
}

String _$trackersHash() => r'e7ecc9d19f0b35861e5aff924f4be0b8ae638458';

/// Opens a page in the browser; a seam for tests.

@ProviderFor(trackingBrowser)
final trackingBrowserProvider = TrackingBrowserProvider._();

/// Opens a page in the browser; a seam for tests.

final class TrackingBrowserProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(Uri),
          Future<bool> Function(Uri),
          Future<bool> Function(Uri)
        >
    with $Provider<Future<bool> Function(Uri)> {
  /// Opens a page in the browser; a seam for tests.
  TrackingBrowserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackingBrowserProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackingBrowserHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function(Uri)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function(Uri) create(Ref ref) {
    return trackingBrowser(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function(Uri) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function(Uri)>(value),
    );
  }
}

String _$trackingBrowserHash() => r'256148e4a291695aa7e2c8ed38aa2192ad610c39';

/// The user signed in to one tracker; null = signed out, an error = couldn't
/// ask.

@ProviderFor(TrackerAccount)
final trackerAccountProvider = TrackerAccountFamily._();

/// The user signed in to one tracker; null = signed out, an error = couldn't
/// ask.
final class TrackerAccountProvider
    extends $AsyncNotifierProvider<TrackerAccount, DomainTrackingAccount?> {
  /// The user signed in to one tracker; null = signed out, an error = couldn't
  /// ask.
  TrackerAccountProvider._({
    required TrackerAccountFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'trackerAccountProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackerAccountHash();

  @override
  String toString() {
    return r'trackerAccountProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TrackerAccount create() => TrackerAccount();

  @override
  bool operator ==(Object other) {
    return other is TrackerAccountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackerAccountHash() => r'35c51e7c244c332c24d51ccbd243fdd99e7b1814';

/// The user signed in to one tracker; null = signed out, an error = couldn't
/// ask.

final class TrackerAccountFamily extends $Family
    with
        $ClassFamilyOverride<
          TrackerAccount,
          AsyncValue<DomainTrackingAccount?>,
          DomainTrackingAccount?,
          FutureOr<DomainTrackingAccount?>,
          String
        > {
  TrackerAccountFamily._()
    : super(
        retry: null,
        name: r'trackerAccountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The user signed in to one tracker; null = signed out, an error = couldn't
  /// ask.

  TrackerAccountProvider call(String trackerId) =>
      TrackerAccountProvider._(argument: trackerId, from: this);

  @override
  String toString() => r'trackerAccountProvider';
}

/// The user signed in to one tracker; null = signed out, an error = couldn't
/// ask.

abstract class _$TrackerAccount extends $AsyncNotifier<DomainTrackingAccount?> {
  late final _$args = ref.$arg as String;
  String get trackerId => _$args;

  FutureOr<DomainTrackingAccount?> build(String trackerId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<DomainTrackingAccount?>, DomainTrackingAccount?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<DomainTrackingAccount?>,
                DomainTrackingAccount?
              >,
              AsyncValue<DomainTrackingAccount?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The user's lists for one kind of title; empty while signed out.

@ProviderFor(TrackerLibrary)
final trackerLibraryProvider = TrackerLibraryFamily._();

/// The user's lists for one kind of title; empty while signed out.
final class TrackerLibraryProvider
    extends $AsyncNotifierProvider<TrackerLibrary, TrackingLists> {
  /// The user's lists for one kind of title; empty while signed out.
  TrackerLibraryProvider._({
    required TrackerLibraryFamily super.from,
    required (String, TrackingMedia) super.argument,
  }) : super(
         retry: null,
         name: r'trackerLibraryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$trackerLibraryHash();

  @override
  String toString() {
    return r'trackerLibraryProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  TrackerLibrary create() => TrackerLibrary();

  @override
  bool operator ==(Object other) {
    return other is TrackerLibraryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$trackerLibraryHash() => r'6722b5f773da31b79f2c8cd93edcd562ed7e4c92';

/// The user's lists for one kind of title; empty while signed out.

final class TrackerLibraryFamily extends $Family
    with
        $ClassFamilyOverride<
          TrackerLibrary,
          AsyncValue<TrackingLists>,
          TrackingLists,
          FutureOr<TrackingLists>,
          (String, TrackingMedia)
        > {
  TrackerLibraryFamily._()
    : super(
        retry: null,
        name: r'trackerLibraryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The user's lists for one kind of title; empty while signed out.

  TrackerLibraryProvider call(String trackerId, TrackingMedia media) =>
      TrackerLibraryProvider._(argument: (trackerId, media), from: this);

  @override
  String toString() => r'trackerLibraryProvider';
}

/// The user's lists for one kind of title; empty while signed out.

abstract class _$TrackerLibrary extends $AsyncNotifier<TrackingLists> {
  late final _$args = ref.$arg as (String, TrackingMedia);
  String get trackerId => _$args.$1;
  TrackingMedia get media => _$args.$2;

  FutureOr<TrackingLists> build(String trackerId, TrackingMedia media);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TrackingLists>, TrackingLists>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TrackingLists>, TrackingLists>,
              AsyncValue<TrackingLists>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// Id of the tracker whose sign-in waits for approval in the browser, if any.
/// The browser ends at the core, which can't call back: ask for the account
/// until it is there.

@ProviderFor(TrackingLogin)
final trackingLoginProvider = TrackingLoginProvider._();

/// Id of the tracker whose sign-in waits for approval in the browser, if any.
/// The browser ends at the core, which can't call back: ask for the account
/// until it is there.
final class TrackingLoginProvider
    extends $NotifierProvider<TrackingLogin, String?> {
  /// Id of the tracker whose sign-in waits for approval in the browser, if any.
  /// The browser ends at the core, which can't call back: ask for the account
  /// until it is there.
  TrackingLoginProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackingLoginProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackingLoginHash();

  @$internal
  @override
  TrackingLogin create() => TrackingLogin();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$trackingLoginHash() => r'0f37625d44375fc36107778cc0f4969b4798d07c';

/// Id of the tracker whose sign-in waits for approval in the browser, if any.
/// The browser ends at the core, which can't call back: ask for the account
/// until it is there.

abstract class _$TrackingLogin extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
