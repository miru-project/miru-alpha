// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_shortcuts_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The user's Quick Access layout, slot order, persisted in settings.
/// Always exactly [kHomeShortcutSlots] distinct shortcuts.

@ProviderFor(HomeShortcuts)
final homeShortcutsProvider = HomeShortcutsProvider._();

/// The user's Quick Access layout, slot order, persisted in settings.
/// Always exactly [kHomeShortcutSlots] distinct shortcuts.
final class HomeShortcutsProvider
    extends $NotifierProvider<HomeShortcuts, List<HomeShortcut>> {
  /// The user's Quick Access layout, slot order, persisted in settings.
  /// Always exactly [kHomeShortcutSlots] distinct shortcuts.
  HomeShortcutsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeShortcutsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeShortcutsHash();

  @$internal
  @override
  HomeShortcuts create() => HomeShortcuts();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<HomeShortcut> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<HomeShortcut>>(value),
    );
  }
}

String _$homeShortcutsHash() => r'7e54d524fd72280f7c81726e63ef40a7355b023e';

/// The user's Quick Access layout, slot order, persisted in settings.
/// Always exactly [kHomeShortcutSlots] distinct shortcuts.

abstract class _$HomeShortcuts extends $Notifier<List<HomeShortcut>> {
  List<HomeShortcut> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<HomeShortcut>, List<HomeShortcut>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<HomeShortcut>, List<HomeShortcut>>,
              List<HomeShortcut>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
