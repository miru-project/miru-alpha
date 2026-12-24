import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_shortcuts_provider.g.dart';

/// Built-in shortcuts; a pinned source is [HomeShortcut.source].
enum HomeShortcutKind { recentSource, extensions, downloads, trackers, history }

/// One Quick Access tile: a built-in kind, or one specific source
/// (extension package). Value-equal by [id], which is also the stored form.
class HomeShortcut {
  const HomeShortcut(this.kind) : package = null;
  const HomeShortcut.source(String this.package) : kind = null;

  final HomeShortcutKind? kind;
  final String? package;

  static const recentSource = HomeShortcut(HomeShortcutKind.recentSource);
  static const extensions = HomeShortcut(HomeShortcutKind.extensions);
  static const downloads = HomeShortcut(HomeShortcutKind.downloads);
  static const trackers = HomeShortcut(HomeShortcutKind.trackers);
  static const history = HomeShortcut(HomeShortcutKind.history);

  static const builtIns = [
    recentSource,
    extensions,
    downloads,
    trackers,
    history,
  ];

  static const _sourcePrefix = 'source:';

  /// Stored id: the kind name, or `source:<package>`.
  String get id => package != null ? '$_sourcePrefix$package' : kind!.name;

  /// Stored id → shortcut; null for ids this build doesn't know.
  static HomeShortcut? fromId(String id) {
    if (id.startsWith(_sourcePrefix)) {
      final pkg = id.substring(_sourcePrefix.length);
      return pkg.isEmpty ? null : HomeShortcut.source(pkg);
    }
    final kind = HomeShortcutKind.values.where((k) => k.name == id);
    return kind.isEmpty ? null : HomeShortcut(kind.first);
  }

  @override
  bool operator ==(Object other) => other is HomeShortcut && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'HomeShortcut($id)';
}

/// Grid bounds: at least one tile, at most three rows of three.
const kHomeShortcutMin = 1;
const kHomeShortcutMax = 9;

/// Layout before the user edits anything (the original fixed row).
const kDefaultHomeShortcuts = [
  HomeShortcut.recentSource,
  HomeShortcut.downloads,
  HomeShortcut.trackers,
];

/// The user's Quick Access tiles in order, persisted in settings. Distinct,
/// [kHomeShortcutMin]..[kHomeShortcutMax] long.
@Riverpod(keepAlive: true)
class HomeShortcuts extends _$HomeShortcuts {
  @override
  List<HomeShortcut> build() =>
      sanitizeHomeShortcuts(MiruSettings.getHomeShortcuts());

  bool get canAdd => state.length < kHomeShortcutMax;
  bool get canRemove => state.length > kHomeShortcutMin;

  /// Drag-drop: [shortcut] lands at [slot], later tiles shift one along
  /// (one already shown moves there). No-op for a new one on a full grid.
  void insert(int slot, HomeShortcut shortcut) {
    if (!state.contains(shortcut) && !canAdd) return;
    final next = [...state]..remove(shortcut);
    next.insert(slot.clamp(0, next.length), shortcut);
    _save(next);
  }

  /// The two tiles trade places.
  void swap(int a, int b) {
    if (a == b) return;
    final next = [...state];
    final tmp = next[a];
    next[a] = next[b];
    next[b] = tmp;
    _save(next);
  }

  /// Put [shortcut] at [slot]. One already shown elsewhere swaps in;
  /// `slot == length` appends a new tile (moves it to the end if shown).
  void assign(int slot, HomeShortcut shortcut) {
    final from = state.indexOf(shortcut);
    if (slot >= state.length) {
      if (from >= 0) {
        _save(
          [...state]
            ..removeAt(from)
            ..add(shortcut),
        );
      } else if (canAdd) {
        _save([...state, shortcut]);
      }
      return;
    }
    if (from >= 0) return swap(from, slot);
    _save([...state]..[slot] = shortcut);
  }

  void remove(int slot) {
    if (!canRemove || slot >= state.length) return;
    _save([...state]..removeAt(slot));
  }

  void reset() => _save(kDefaultHomeShortcuts);

  void _save(List<HomeShortcut> next) {
    state = List.unmodifiable(next);
    MiruSettings.setHomeShortcuts([for (final s in next) s.id]);
  }
}

/// Stored ids → a valid layout: unknown ids (e.g. the retired `settings`)
/// and duplicates dropped, capped at [kHomeShortcutMax]; nothing left →
/// defaults.
List<HomeShortcut> sanitizeHomeShortcuts(List<String> ids) {
  final out = <HomeShortcut>[];
  for (final id in ids) {
    final s = HomeShortcut.fromId(id);
    if (s != null && !out.contains(s)) out.add(s);
  }
  if (out.isEmpty) return kDefaultHomeShortcuts;
  return List.unmodifiable(out.take(kHomeShortcutMax));
}
