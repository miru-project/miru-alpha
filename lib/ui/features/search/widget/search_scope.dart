import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/search/current_single_extension.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// What the desktop header search acts on — derived from the ROUTE, never
/// from page mount/unmount: the shell keeps every branch alive
/// (indexedStack), so a source page left in the Search tab stays mounted
/// while the user is on Home.
enum SearchScopeKind {
  /// Every installed source (overlay, global mode). Home and every page
  /// without a list of its own.
  global,

  /// The source open on `/search/single` (overlay, single mode).
  source,

  /// The Favorite page's list (find-in-page: the page's own field).
  favorites,

  /// The Extension page's list (find-in-page: the page's own field).
  extensions,
}

@immutable
class SearchScope {
  const SearchScope(this.kind, {this.source});
  const SearchScope.global() : kind = SearchScopeKind.global, source = null;

  final SearchScopeKind kind;

  /// Set only for [SearchScopeKind.source].
  final ExtensionMeta? source;

  /// Local scopes filter a list already on screen — no overlay.
  bool get isPageFilter =>
      kind == SearchScopeKind.favorites || kind == SearchScopeKind.extensions;

  @override
  bool operator ==(Object other) =>
      other is SearchScope &&
      other.kind == kind &&
      other.source?.packageName == source?.packageName;

  @override
  int get hashCode => Object.hash(kind, source?.packageName);
}

/// Pure route → scope map. [source] is the meta of the source page on
/// screen, when the route is one.
SearchScope resolveSearchScope(String path, {ExtensionMeta? source}) {
  if ((path == '/search/single' || path == '/search/globalSearch') &&
      source != null) {
    return SearchScope(SearchScopeKind.source, source: source);
  }
  if (path == '/home/favorite') {
    return const SearchScope(SearchScopeKind.favorites);
  }
  if (path == '/extension') {
    return const SearchScope(SearchScopeKind.extensions);
  }
  return const SearchScope.global();
}

/// The page on screen: a `context.push`ed route is an [ImperativeRouteMatch]
/// whose location/extra the list's own `uri`/`extra` don't reflect (they
/// stay on the page it was pushed over, e.g. `/search`).
(String, Object?) routeLocationOf(RouteMatchList config) {
  final leaf = config.lastOrNull;
  if (leaf is ImperativeRouteMatch) {
    return (leaf.matches.uri.path, leaf.matches.extra);
  }
  return (config.uri.path, config.extra);
}

/// Current location path + the extra it was pushed with; rebuilds on every
/// navigation, tab switches included (`GoRouterState.of` alone doesn't).
(String, Object?) useRouteLocation(BuildContext context) {
  final delegate = GoRouter.of(context).routerDelegate;
  (String, Object?) read() => routeLocationOf(delegate.currentConfiguration);

  final location = useState(read());
  useEffect(() {
    void onChange() => location.value = read();
    delegate.addListener(onChange);
    return () => delegate.removeListener(onChange);
  }, [delegate]);
  return location.value;
}

/// The scope for the route on screen. The source meta comes from the
/// route's own extra first (exact for the page shown); the mount-tracked
/// provider is only the fallback.
SearchScope useSearchScope(BuildContext context, WidgetRef ref) {
  final (path, extra) = useRouteLocation(context);
  final tracked = ref.watch(currentSingleExtensionProvider);
  final source = extra is SearchPageParam ? extra.meta : tracked;
  return resolveSearchScope(path, source: source);
}

/// Focus targets of the pages' own filter fields, per local scope. The
/// header trigger / Ctrl+F focus the field of the page on screen instead
/// of opening a second input over it.
class PageSearchFocusNotifier
    extends Notifier<Map<SearchScopeKind, FocusNode>> {
  @override
  Map<SearchScopeKind, FocusNode> build() => const {};

  void register(SearchScopeKind kind, FocusNode node) =>
      state = {...state, kind: node};

  void unregister(SearchScopeKind kind, FocusNode node) {
    if (state[kind] != node) return;
    state = {...state}..remove(kind);
  }

  /// Focuses the field for [kind]; false when no page registered one.
  bool focus(SearchScopeKind kind) {
    final node = state[kind];
    if (node == null || node.context == null) return false;
    node.requestFocus();
    return true;
  }
}

final pageSearchFocusProvider =
    NotifierProvider<PageSearchFocusNotifier, Map<SearchScopeKind, FocusNode>>(
      PageSearchFocusNotifier.new,
    );

/// A focus node for a page's own filter field, registered for [kind] while
/// the page is mounted.
FocusNode usePageSearchFocus(WidgetRef ref, SearchScopeKind kind) {
  final node = useFocusNode();
  useEffect(() {
    final notifier = ref.read(pageSearchFocusProvider.notifier);
    Future.microtask(() => notifier.register(kind, node));
    return () => Future.microtask(() => notifier.unregister(kind, node));
  }, [node]);
  return node;
}

/// Platform-correct shortcut label: ⌘K on macOS, Ctrl K elsewhere.
String shortcutLabel(String key) =>
    defaultTargetPlatform == TargetPlatform.macOS ? '⌘$key' : 'Ctrl $key';
