import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForOverriding;
import 'package:logging/logging.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/utils/store/database_service.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'favorite_page_provider.g.dart';

final _log = Logger('Miru_alpha.favorite');

/// Per-favorite AniList summary, derived by matching a [Favorite] to an
/// AniList entry by title. `null` when the account is unlinked, the collection
/// hasn't loaded, or no entry matches.
class FavoriteAnilist {
  const FavoriteAnilist({
    required this.status,
    required this.progress,
    required this.total,
    required this.score,
    required this.unit,
  });

  /// AniList list status (WATCHING / COMPLETED / PAUSED / DROPPED / PLANNING).
  final String status;

  /// Episodes watched / chapters read.
  final int progress;

  /// Total episodes / chapters (0 when unknown).
  final int total;

  /// Mean score (0-100), or 0 when unscored.
  final double score;

  /// "Ep" for anime, "Ch" for manga — the unit for [progress]/[total].
  final String unit;

  /// A short label for the card subtitle, e.g. "WATCHING · Ep 8/12".
  String get progressLabel {
    if (total <= 0) return status;
    return '$status · $unit $progress/$total';
  }
}

/// Normalizes a title for matching: lowercase, strip punctuation and
/// bracketed release-group tags, collapse whitespace. AniList titles and
/// extension titles differ in casing/punctuation, so a loose match is the
/// only reliable join.
String normalizeTitle(String title) {
  return title
      .toLowerCase()
      .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

enum FavoriteFilterMode { and, or }

/// Canonical key for a favorite-group name.
///
/// Groups are matched by name across two separate DB reads (getAllFavorite
/// vs getAllFavoriteGroup), and the tag strip, the manager sheet and the
/// sidebar each hold their own [FavoriteGroup] instances. Raw `==` on those
/// names fails for non-ASCII tags: the same visible string can arrive with
/// different outer whitespace or casing than the instance the UI holds, so
/// a byte-equal comparison misses and the tag never joins the selection.
///
/// Trim and case-fold so `あ１`, ` あ１ ` and any case variant all resolve to
/// ONE key.
String favoriteGroupKey(String name) => name.trim().toLowerCase();

/// [groups] in the user's drag order ([orderKeys], group keys). Groups the
/// order doesn't know yet (new, or from before any reorder) lead in their
/// incoming order — matching new groups being prepended.
List<FavoriteGroup> orderFavoriteGroups(
  List<FavoriteGroup> groups,
  List<String> orderKeys,
) {
  if (orderKeys.isEmpty) return groups;
  final rank = {for (final (i, k) in orderKeys.indexed) k: i};
  final unknown = [
    for (final g in groups)
      if (!rank.containsKey(favoriteGroupKey(g.name))) g,
  ];
  final known =
      [
        for (final g in groups)
          if (rank.containsKey(favoriteGroupKey(g.name))) g,
      ]..sort(
        (a, b) => rank[favoriteGroupKey(a.name)]!.compareTo(
          rank[favoriteGroupKey(b.name)]!,
        ),
      );
  return [...unknown, ...known];
}

/// Undo window for [FavoritePageNotifier.deleteFavoriteDeferred].
const kFavoriteUndoWindow = Duration(seconds: 5);

/// Outcome of [FavoritePageNotifier.createFavoriteGroup].
enum FavoriteGroupCreate { created, empty, exists, failed }

/// Undo window for a group delete: the toast's lifetime, the DB delete
/// runs once it has passed (UI_PRINCIPLES U-70 / undo ruling).
const kFavoriteGroupUndoWindow = Duration(seconds: 5);

class FavoritePageState {
  final List<Favorite> favorites;
  final List<Favorite> filteredFavorites;
  final List<FavoriteGroup> favoriteGroups;
  final List<FavoriteGroup> selectedFavoriteGroups;
  final Set<ExtensionType> selectedTypes;
  final FavoriteFilterMode filterMode;
  final String query;
  final Duration duration;
  final String filterSummary;
  // AniList join: normalized title → progress/score summary. Derived from
  // the AniList collections (watched in build). Empty when the account is
  // unlinked or nothing matches. Kept in the same state so the favorite page
  // is ONE service (no separate anilist lookup provider).
  final Map<String, FavoriteAnilist> anilistByTitle;

  /// First DB read still running.
  final bool loading;
  FavoritePageState({
    required this.favorites,
    required this.favoriteGroups,
    required this.filteredFavorites,
    required this.selectedFavoriteGroups,
    this.selectedTypes = const {},
    this.filterMode = FavoriteFilterMode.or,
    this.query = '',
    this.duration = const Duration(days: 36500),
    this.filterSummary = '',
    this.anilistByTitle = const {},
    this.loading = false,
  });

  FavoritePageState copyWith({
    List<Favorite>? favorites,
    List<FavoriteGroup>? favoriteGroups,
    List<Favorite>? filteredFavorites,
    List<FavoriteGroup>? selectedFavoriteGroups,
    Set<ExtensionType>? selectedTypes,
    FavoriteFilterMode? filterMode,
    String? query,
    Duration? duration,
    String? filterSummary,
    Map<String, FavoriteAnilist>? anilistByTitle,
    bool? loading,
  }) {
    return FavoritePageState(
      filteredFavorites: filteredFavorites ?? this.filteredFavorites,
      favorites: favorites ?? this.favorites,
      favoriteGroups: favoriteGroups ?? this.favoriteGroups,
      selectedFavoriteGroups:
          selectedFavoriteGroups ?? this.selectedFavoriteGroups,
      selectedTypes: selectedTypes ?? this.selectedTypes,
      filterMode: filterMode ?? this.filterMode,
      query: query ?? this.query,
      duration: duration ?? this.duration,
      filterSummary: filterSummary ?? this.filterSummary,
      anilistByTitle: anilistByTitle ?? this.anilistByTitle,
      loading: loading ?? this.loading,
    );
  }
}

@Riverpod(keepAlive: true)
class FavoritePageNotifier extends _$FavoritePageNotifier {
  @override
  FavoritePageState build() {
    // The join recomputes when AniList data loads or refreshes (the single
    // favorite service owns it, no separate lookup provider). Listened to,
    // not watched: a rebuild would empty the lists until the DB is read again.
    final anime = anilistCollectionProvider(AnilistType.anime);
    final manga = anilistCollectionProvider(AnilistType.manga);
    Map<String, FavoriteAnilist> join() =>
        _joinAnilist(ref.read(anime).value, ref.read(manga).value);
    for (final collection in [anime, manga]) {
      ref.listen(collection, (before, now) {
        if (identical(before?.value, now.value)) return;
        state = state.copyWith(anilistByTitle: join());
      });
    }
    Future.microtask(init);
    return FavoritePageState(
      favorites: [],
      favoriteGroups: [],
      filteredFavorites: [],
      selectedFavoriteGroups: [],
      selectedTypes: {},
      filterMode: FavoriteFilterMode.or,
      anilistByTitle: join(),
      loading: true,
    );
  }

  /// Joins the AniList anime + manga collections into a normalized-title →
  /// [FavoriteAnilist] map. Shared by `build()` so the favorite cards read the
  /// join from the state (via `select`) instead of a separate provider.
  Map<String, FavoriteAnilist> _joinAnilist(
    List<AnilistList>? anime,
    List<AnilistList>? manga,
  ) {
    if ((anime == null || anime.isEmpty) && (manga == null || manga.isEmpty)) {
      return const {};
    }
    final map = <String, FavoriteAnilist>{};
    void ingest(List<AnilistList>? lists, String mediaType) {
      if (lists == null) return;
      final unit = mediaType == 'ANIME' ? 'Ep' : 'Ch';
      for (final list in lists) {
        for (final entry in list.entries) {
          final media = entry.media;
          if (media == null) continue;
          final titles = [
            media.title.english,
            media.title.romaji,
            media.title.userPreferred,
            media.title.native,
          ].whereType<String>();
          final total =
              (mediaType == 'ANIME' ? media.episodes : media.chapters) ?? 0;
          final info = FavoriteAnilist(
            status: entry.status,
            progress: entry.progress,
            total: total,
            score: entry.score,
            unit: unit,
          );
          for (final title in titles) {
            map.putIfAbsent(normalizeTitle(title), () => info);
          }
        }
      }
    }

    ingest(anime, 'ANIME');
    ingest(manga, 'MANGA');
    return map;
  }

  Future<void> init() async {
    // Favorites read the backend DB; hold on the connection gate so a cold
    // start shows the section's loading state instead of a failed fetch.
    try {
      await ref.read(backendConnectionProvider.future);
      if (!ref.mounted) return;
      await refreshFavoritesAndGroup();
    } finally {
      if (ref.mounted) state = state.copyWith(loading: false);
    }
  }

  Future<void> refreshFavoritesAndGroup() async {
    final futures = await Future.wait([
      DatabaseService.getAllFavoriteGroup(),
      DatabaseService.getAllFavorite(),
    ]);
    final groups = [
      for (final g in futures[0] as List<FavoriteGroup>)
        // Pending (undoable) deletes stay hidden until they land.
        if (!_pendingGroupDeletes.containsKey(favoriteGroupKey(g.name))) g,
    ];
    state = state.copyWith(
      favoriteGroups: orderFavoriteGroups(
        groups,
        MiruSettings.getFavoriteGroupOrder(),
      ),
      favorites: [
        for (final f in futures[1] as List<Favorite>)
          if (!_pendingDeletes.containsKey(f)) f,
      ],
    );
    _refilter();
  }

  /// Drag reorder: [keys] is the full new chip order (group keys). Applied
  /// to every surface that lists groups and persisted.
  void reorderGroups(List<String> keys) {
    MiruSettings.setFavoriteGroupOrder(keys);
    state = state.copyWith(
      favoriteGroups: orderFavoriteGroups(state.favoriteGroups, keys),
    );
  }

  final _pendingGroupDeletes = <String, _PendingGroupDelete>{};

  /// Removes [group] from the UI (and the selection) now; the DB delete
  /// runs after [delay] unless [undoGroupDelete] comes first.
  void deleteGroupDeferred(
    FavoriteGroup group, {
    Duration delay = kFavoriteGroupUndoWindow,
  }) {
    final key = favoriteGroupKey(group.name);
    final index = state.favoriteGroups.indexWhere(
      (g) => favoriteGroupKey(g.name) == key,
    );
    if (index < 0) return;
    final wasSelected = state.selectedFavoriteGroups.any(
      (g) => favoriteGroupKey(g.name) == key,
    );
    _pendingGroupDeletes[key]?.timer.cancel();
    _pendingGroupDeletes[key] = _PendingGroupDelete(
      group: state.favoriteGroups[index],
      index: index,
      wasSelected: wasSelected,
      timer: Timer(delay, () async {
        if (_pendingGroupDeletes.remove(key) == null) return;
        if (!await deleteFavoriteGroup(group)) {
          // Backend refused: bring it back rather than lose it silently.
          await refreshFavoritesAndGroup();
        }
      }),
    );
    state = state.copyWith(
      favoriteGroups: [
        for (final g in state.favoriteGroups)
          if (favoriteGroupKey(g.name) != key) g,
      ],
      selectedFavoriteGroups: [
        for (final g in state.selectedFavoriteGroups)
          if (favoriteGroupKey(g.name) != key) g,
      ],
    );
    _refilter();
  }

  /// Puts a pending-delete group back where it was (and re-selects it).
  void undoGroupDelete(String name) {
    final pending = _pendingGroupDeletes.remove(favoriteGroupKey(name));
    if (pending == null) return;
    pending.timer.cancel();
    final groups = [...state.favoriteGroups];
    groups.insert(pending.index.clamp(0, groups.length), pending.group);
    state = state.copyWith(
      favoriteGroups: groups,
      selectedFavoriteGroups: pending.wasSelected
          ? [...state.selectedFavoriteGroups, pending.group]
          : null,
    );
    _refilter();
  }

  final _pendingDeletes = <Favorite, ({int index, Timer timer})>{};

  /// Hides [favorite] now; the DB delete runs after [kFavoriteUndoWindow]
  /// unless [undoFavoriteDelete] or [addFavorite] comes first.
  void deleteFavoriteDeferred(Favorite favorite) {
    final index = state.favorites.indexOf(favorite);
    if (index < 0) return;
    _pendingDeletes[favorite]?.timer.cancel();
    _pendingDeletes[favorite] = (
      index: index,
      timer: Timer(kFavoriteUndoWindow, () async {
        if (_pendingDeletes.remove(favorite) == null) return;
        // Backend refused: bring it back rather than lose it silently.
        if (!await deleteFavorite(favorite)) await refreshFavoritesAndGroup();
      }),
    );
    state = state.copyWith(
      favorites: [
        for (final f in state.favorites)
          if (f != favorite) f,
      ],
    );
    _refilter();
  }

  /// Puts a pending-delete favorite back where it was.
  void undoFavoriteDelete(Favorite favorite) {
    // The hidden row, not the caller's copy: that may be a draft without id.
    final hidden = _pendingDeletes.keys.where((f) => f == favorite).firstOrNull;
    final pending = _pendingDeletes.remove(favorite);
    if (hidden == null || pending == null) return;
    pending.timer.cancel();
    final favorites = [...state.favorites];
    favorites.insert(pending.index.clamp(0, favorites.length), hidden);
    state = state.copyWith(favorites: favorites);
    _refilter();
  }

  /// Removes the favorite and REFETCHES both lists: the group snapshots in
  /// [favoriteGroups] still carry the deleted favorite otherwise, so tag
  /// counts and tag filtering keep showing it until the next app start.
  ///
  /// Returns whether the delete reached the backend. A `false` means the
  /// favorite is still stored, so callers must NOT clear their optimistic
  /// state (the follow-up refresh would restore it anyway).
  Future<bool> deleteFavorite(Favorite favorite) async {
    _pendingDeletes.remove(favorite)?.timer.cancel();
    try {
      await DatabaseService.deleteFavorite(favorite.url, favorite.package);
    } catch (e, st) {
      _log.severe('deleteFavorite failed', e, st);
      return false;
    }
    await refreshFavoritesAndGroup();
    return true;
  }

  /// The DB write behind [deleteFavorites]; the seam tests stub.
  @visibleForOverriding
  Future<void> persistFavoriteDelete(Favorite favorite) =>
      DatabaseService.deleteFavorite(favorite.url, favorite.package);

  /// Batch [deleteFavorite] with one refetch. Returns those the backend
  /// refused; they are still favorites.
  Future<Set<Favorite>> deleteFavorites(Iterable<Favorite> favorites) async {
    final failed = <Favorite>{};
    await Future.wait([
      for (final f in favorites.toSet())
        () async {
          try {
            await persistFavoriteDelete(f);
            _pendingDeletes.remove(f)?.timer.cancel();
          } catch (e, st) {
            _log.severe('deleteFavorites failed for ${f.url}', e, st);
            failed.add(f);
          }
        }(),
    ]);
    await refreshFavoritesAndGroup();
    return failed;
  }

  /// Same refetch contract as [deleteFavorite]: the DB delete must land
  /// before the groups are re-read, or the deleted group reappears.
  ///
  /// Returns whether the delete reached the backend.
  Future<bool> deleteFavoriteGroup(FavoriteGroup favoriateGroup) async {
    try {
      await DatabaseService.deleteFavoriteGroup([favoriateGroup.name]);
    } catch (e, st) {
      _log.severe('deleteFavoriteGroup failed', e, st);
      return false;
    }
    await refreshFavoritesAndGroup();
    return true;
  }

  void addFavorite(Favorite favorite) {
    // Favorited again inside the undo window: that delete must not land.
    _pendingDeletes.remove(favorite)?.timer.cancel();
    state = state.copyWith(
      favorites: [
        favorite,
        for (final f in state.favorites)
          if (f != favorite) f,
      ],
    );
    _refilter();
  }

  /// The DB write behind [saveFavorite]; the seam tests stub.
  @visibleForOverriding
  Future<Favorite> persistFavorite(Favorite draft) =>
      DatabaseService.putFavorite(
        draft.url,
        Detail(
          title: draft.title,
          cover: draft.cover,
          detailUrl: draft.url,
          package: draft.package,
        ),
        draft.package,
        stringToExtensionType(draft.type),
      );

  final _saving = <Favorite, Future<Favorite?>>{};

  /// Favorites [draft]: shown at once, taken back when the write fails (null).
  /// Inside its undo window the removed row returns instead, tags and all.
  Future<Favorite?> saveFavorite(Favorite draft) {
    undoFavoriteDelete(draft);
    if (_saving[draft] case final saving?) return saving;
    final present = state.favorites.where((f) => f == draft).firstOrNull;
    if (present != null) return Future.value(present);
    addFavorite(draft);
    return _saving[draft] = _persistDraft(draft);
  }

  Future<Favorite?> _persistDraft(Favorite draft) async {
    Favorite? stored;
    try {
      stored = await persistFavorite(draft);
    } catch (e, st) {
      _log.severe('saveFavorite failed', e, st);
    }
    _saving.remove(draft);
    if (!ref.mounted) return stored;
    // Removed again meanwhile: undo must bring back the row with its id.
    final pending = _pendingDeletes.remove(draft);
    if (pending != null) {
      if (stored == null) {
        pending.timer.cancel();
      } else {
        _pendingDeletes[stored] = pending;
      }
    }
    state = state.copyWith(
      favorites: [
        for (final f in state.favorites)
          if (f != draft) f else ?stored,
      ],
    );
    _refilter();
    return stored;
  }

  /// Single derivation: `filteredFavorites` is computed from the CURRENT
  /// state (selectedTypes + query + duration + selectedFavoriteGroups +
  /// filterMode). This is the ONE source of truth — no parallel cache. Every
  /// filter setter updates its state field and calls this.
  void _refilter() {
    final now = DateTime.now();
    // 1. Type filter.
    var result = state.selectedTypes.isEmpty
        ? state.favorites
        : state.favorites
              .where(
                (e) =>
                    state.selectedTypes.contains(stringToExtensionType(e.type)),
              )
              .toList();
    // 2. Keyword filter.
    // Trimmed and case-insensitive: "frieren" finds "Frieren".
    final needle = state.query.trim().toLowerCase();
    if (needle.isNotEmpty) {
      result = result
          .where((e) => e.title.toLowerCase().contains(needle))
          .toList();
    }
    // 3. Duration filter (added within X days).
    if (state.duration != const Duration(days: 36500)) {
      result = result
          .where((e) => now.difference(e.date) <= state.duration)
          .toList();
    }
    // 4. Group filter (AND/OR) — if groups are selected, narrow further.
    //    A group's nested favorites come from a separate DB read than the
    //    flat list, so the join goes through Favorite's value equality; the
    //    set also drops a favorite belonging to several selected groups.
    //
    //    The hidden-extension filter is deliberately NOT applied here: the
    //    favorites page shows every saved favorite, including ones whose
    //    source the user hid in /search. Only the home shelves narrow by
    //    [hiddenExtensions], through [visibleFavorites].
    if (state.selectedFavoriteGroups.isNotEmpty) {
      final inGroups = favoritesInGroups(state.selectedFavoriteGroups).toSet();
      result = result.where(inGroups.contains).toList();
    }
    // Build the summary for the active-filter chip.
    final summary = <String>[];
    if (state.selectedTypes.isNotEmpty) {
      summary.add('type: ${state.selectedTypes.map((e) => e.name).join(',')}');
    }
    if (state.query.isNotEmpty) {
      summary.add('keyword: ${state.query}');
    }
    state = state.copyWith(
      filteredFavorites: result,
      filterSummary: summary.join(' | '),
    );
  }

  void filterWithType(Set<ExtensionType> type) {
    state = state.copyWith(selectedTypes: type);
    _refilter();
  }

  /// Convenience used by the router-driven list views. `null` or
  /// [ExtensionType.all] clears the type filter; otherwise a single type is
  /// applied.
  void setTypeFilter(ExtensionType? type) {
    filterWithType(type == null || type == ExtensionType.all ? {} : {type});
  }

  /// Toggle the AND/OR filtering mode for selected favorite groups.
  void setFilterMode(FavoriteFilterMode mode) {
    state = state.copyWith(filterMode: mode);
    _refilter();
  }

  void filterWithKeyword(String keyword) {
    state = state.copyWith(query: keyword);
    _refilter();
  }

  void filterWithDuration(Duration duration) {
    state = state.copyWith(duration: duration);
    _refilter();
  }

  void filterFavoriteGroups(List<FavoriteGroup> favGroups) {
    state = state.copyWith(selectedFavoriteGroups: favGroups);
    _refilter();
  }

  /// Group-scoped favorites: the union (OR mode) or intersection (AND mode)
  /// of the given groups' favorites; every favorite when [favGroups] is
  /// empty. Shared by the favorites-page filter and the manager sheet, so
  /// both read ONE selection. Hidden-extension favorites are NOT dropped
  /// here — only the home shelves narrow by [hiddenExtensions], through
  /// [visibleFavorites].
  List<Favorite> favoritesInGroups(List<FavoriteGroup> favGroups) {
    if (favGroups.isEmpty) return state.favorites;
    // Match by name: the database keys groups by name, and a captured
    // [FavoriteGroup] object breaks equality after a favorites refresh. The
    // name is compared through [favoriteGroupKey] so non-ASCII tags whose
    // instances differ only in Unicode normalization form still join.
    final favGroup = state.favoriteGroups
        .where(
          (e) => favGroups.any(
            (g) => favoriteGroupKey(g.name) == favoriteGroupKey(e.name),
          ),
        )
        .toList();
    return state.filterMode == FavoriteFilterMode.and
        ? _intersectFavorites(favGroup)
        // OR across groups dedupes: the same favorite in two selected
        // groups must appear once, or the grids hit duplicate item keys.
        : favGroup.expand((e) => e.favorites).toSet().toList();
  }

  /// Toggles a group in the selection BY NAME. The dashboard's tag strip and
  /// the manager sheet both call this, so the two surfaces cannot disagree
  /// about which groups the feed filters by.
  void toggleGroupName(String name) {
    final key = favoriteGroupKey(name);
    final isSelected = state.selectedFavoriteGroups.any(
      (g) => favoriteGroupKey(g.name) == key,
    );
    final next = isSelected
        ? state.selectedFavoriteGroups
              .where((g) => favoriteGroupKey(g.name) != key)
              .toList()
        : [
            ...state.selectedFavoriteGroups,
            ...state.favoriteGroups.where(
              (g) => favoriteGroupKey(g.name) == key,
            ),
          ];
    filterFavoriteGroups(next);
  }

  List<Favorite> _intersectFavorites(List<FavoriteGroup> groups) {
    if (groups.isEmpty) return [];
    final first = groups.first.favorites.toSet();
    var result = first;
    for (var i = 1; i < groups.length; i++) {
      result = result.intersection(groups[i].favorites.toSet());
    }
    // Preserve order from the first group
    return groups.first.favorites.where((f) => result.contains(f)).toList();
  }

  /// The DB write behind [createFavoriteGroup]; the one seam tests stub.
  @visibleForOverriding
  Future<FavoriteGroup> persistNewGroup(String name) =>
      DatabaseService.putFavoriteGroup(name);

  /// Whether [name] (trimmed, case-insensitive) is already a group.
  bool groupExists(String name) => state.favoriteGroups.any(
    (g) => favoriteGroupKey(g.name) == favoriteGroupKey(name),
  );

  /// Persists a new group (DB first, then state, so it survives a refresh /
  /// restart) and prepends it. Every surface that creates groups uses this.
  Future<FavoriteGroupCreate> createFavoriteGroup(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return FavoriteGroupCreate.empty;
    if (groupExists(trimmed)) return FavoriteGroupCreate.exists;
    // Re-adding a name still in its undo window: finish that delete first,
    // or its timer would wipe the new group seconds later.
    final pending = _pendingGroupDeletes.remove(favoriteGroupKey(trimmed));
    if (pending != null) {
      pending.timer.cancel();
      await deleteFavoriteGroup(pending.group);
    }
    try {
      final newGroup = await persistNewGroup(trimmed);
      state = state.copyWith(
        favoriteGroups: [newGroup, ...state.favoriteGroups],
      );
      return FavoriteGroupCreate.created;
    } catch (e, st) {
      _log.severe('createFavoriteGroup failed', e, st);
      return FavoriteGroupCreate.failed;
    }
  }

  /// The DB write behind [setFavoriteGroups]; the seam tests stub.
  @visibleForOverriding
  Future<void> persistGroupMembers(List<FavoriteGroup> groups) =>
      DatabaseService.putFavoriteByIndex(groups);

  /// Puts [favorite] in exactly the groups named [names] (matched by
  /// [favoriteGroupKey]).
  Future<void> setFavoriteGroups(Favorite favorite, Set<String> names) {
    final want = {for (final n in names) favoriteGroupKey(n)};
    return editFavoriteTags(
      [favorite],
      add: want,
      remove: {
        for (final g in state.favoriteGroups)
          if (!want.contains(favoriteGroupKey(g.name)))
            favoriteGroupKey(g.name),
      },
    );
  }

  /// Adds [favorites] to the groups in [add] and takes them out of those in
  /// [remove] (both [favoriteGroupKey]s); other groups are left alone. Only
  /// groups whose membership changes are written; state updates in place (no
  /// reload), so open filters stay put. A title that isn't a favorite yet
  /// becomes one: only favorites can hold tags. Throws when a write fails.
  ///
  /// One edit at a time: each starts from the memberships the last one left,
  /// or two quick taps would overwrite each other.
  Future<void> editFavoriteTags(
    Iterable<Favorite> favorites, {
    Set<String> add = const {},
    Set<String> remove = const {},
  }) {
    final edit = _lastTagEdit.then((_) => _editTags(favorites, add, remove));
    _lastTagEdit = edit.then((_) {}, onError: (_) {});
    return edit;
  }

  Future<void> _lastTagEdit = Future.value();

  Future<void> _editTags(
    Iterable<Favorite> favorites,
    Set<String> add,
    Set<String> remove,
  ) async {
    final edited = <Favorite>{};
    for (final f in favorites) {
      final stored = await saveFavorite(f);
      if (stored == null) throw StateError('favorite not saved: ${f.url}');
      edited.add(stored);
    }
    if (!ref.mounted) return;
    FavoriteGroup members(FavoriteGroup g, List<Favorite> favorites) =>
        FavoriteGroup(
          id: g.id,
          name: g.name,
          date: g.date,
          favorites: favorites,
        );
    final changed = <FavoriteGroup>[];
    final next = [
      for (final g in state.favoriteGroups)
        if (add.contains(favoriteGroupKey(g.name)) &&
            !g.favorites.toSet().containsAll(edited))
          members(g, [
            ...g.favorites,
            ...edited.difference(g.favorites.toSet()),
          ])
        else if (remove.contains(favoriteGroupKey(g.name)) &&
            g.favorites.any(edited.contains))
          members(g, [...g.favorites.where((f) => !edited.contains(f))])
        else
          g,
    ];
    for (var i = 0; i < next.length; i++) {
      if (!identical(next[i], state.favoriteGroups[i])) changed.add(next[i]);
    }
    if (changed.isEmpty) return;
    await persistGroupMembers(changed);
    if (!ref.mounted) return;
    // Selected groups are matched by name in [_refilter]; swap the
    // instances so the selection sees the new membership.
    state = state.copyWith(
      favoriteGroups: next,
      selectedFavoriteGroups: [
        for (final s in state.selectedFavoriteGroups)
          next.firstWhere(
            (g) => favoriteGroupKey(g.name) == favoriteGroupKey(s.name),
            orElse: () => s,
          ),
      ],
    );
    _refilter();
  }

  void updateFavorites({
    List<FavoriteGroup>? favoriteGroup,
    List<Favorite>? favorites,
  }) {
    state = state.copyWith(
      favoriteGroups: favoriteGroup ?? state.favoriteGroups,
      favorites: favorites ?? state.favorites,
    );
  }
}

/// A group hidden by [FavoritePageNotifier.deleteGroupDeferred], kept so
/// Undo can restore it in place.
class _PendingGroupDelete {
  const _PendingGroupDelete({
    required this.group,
    required this.index,
    required this.wasSelected,
    required this.timer,
  });

  final FavoriteGroup group;
  final int index;
  final bool wasSelected;
  final Timer timer;
}
