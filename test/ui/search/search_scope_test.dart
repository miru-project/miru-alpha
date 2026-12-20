import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/search/current_single_extension.dart';
import 'package:miru_alpha/ui/features/search/widget/search_scope.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

ExtensionMeta _meta(String pkg, String name) => ExtensionMeta(
  name: name,
  version: '1.0.0',
  author: '',
  license: '',
  lang: 'en',
  packageName: pkg,
  webSite: '',
  tags: const [],
  api: '1',
  type: ExtensionType.bangumi,
);

final _ani = _meta('ani.pkg', 'AniGoGo');
final _raw = _meta('raw.pkg', 'Rawkuma');

/// Renders the scope like the shell header does: inside the shell route,
/// above the routed page.
class _ScopeProbe extends HookConsumerWidget {
  const _ScopeProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = useSearchScope(context, ref);
    return Text(
      'scope:${scope.kind.name}:${scope.source?.name ?? '-'}',
      textDirection: TextDirection.ltr,
    );
  }
}

String _probeText(WidgetTester tester) =>
    tester.widget<Text>(find.textContaining('scope:')).data!;

void main() {
  group('resolveSearchScope', () {
    test('home and pages without a list are global', () {
      for (final path in ['/home', '/home/history', '/search', '/tracking']) {
        expect(
          resolveSearchScope(path).kind,
          SearchScopeKind.global,
          reason: path,
        );
      }
    });

    test('source page is scoped to its source', () {
      final scope = resolveSearchScope('/search/single', source: _ani);
      expect(scope.kind, SearchScopeKind.source);
      expect(scope.source, _ani);
      // A detail pushed over it is not the source page any more.
      expect(
        resolveSearchScope('/search/single/detail', source: _ani).kind,
        SearchScopeKind.global,
      );
    });

    test('source route without its meta falls back to global', () {
      expect(resolveSearchScope('/search/single').kind, SearchScopeKind.global);
    });

    test('favorite and extension pages are page filters', () {
      final fav = resolveSearchScope('/home/favorite');
      final ext = resolveSearchScope('/extension');
      expect(fav.kind, SearchScopeKind.favorites);
      expect(ext.kind, SearchScopeKind.extensions);
      expect(fav.isPageFilter && ext.isPageFilter, isTrue);
      expect(resolveSearchScope('/home').isPageFilter, isFalse);
    });
  });

  group('useSearchScope follows the route', () {
    late GoRouter router;
    late ProviderContainer container;

    Future<void> pump(WidgetTester tester) async {
      router = GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (context, state, child) => Column(
              children: [
                const _ScopeProbe(),
                Expanded(child: child),
              ],
            ),
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const SizedBox()),
              GoRoute(
                path: '/search',
                builder: (_, _) => const SizedBox(),
                routes: [
                  GoRoute(path: 'single', builder: (_, _) => const SizedBox()),
                ],
              ),
              GoRoute(
                path: '/home/favorite',
                builder: (_, _) => const SizedBox(),
              ),
            ],
          ),
        ],
      );
      container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
    }

    testWidgets('home is global', (tester) async {
      await pump(tester);
      expect(_probeText(tester), 'scope:global:-');
    });

    testWidgets('a PUSHED source page scopes to the meta it was pushed with', (
      tester,
    ) async {
      await pump(tester);
      router.go('/search');
      await tester.pump();
      // push: the match list's own uri stays '/search' — the leaf is read.
      router.push('/search/single', extra: SearchPageParam(meta: _ani));
      await tester.pumpAndSettle();
      expect(_probeText(tester), 'scope:source:AniGoGo');
    });

    testWidgets('route extra wins over a stale mount-tracked source', (
      tester,
    ) async {
      await pump(tester);
      // Another source page registered itself and never cleared.
      container
          .read(currentSingleExtensionProvider.notifier)
          .setExtension(_raw);
      router.go('/search');
      await tester.pump();
      router.push('/search/single', extra: SearchPageParam(meta: _ani));
      await tester.pumpAndSettle();
      expect(_probeText(tester), 'scope:source:AniGoGo');
    });

    testWidgets('leaving the source page returns home to global', (
      tester,
    ) async {
      await pump(tester);
      // The old bug: the source stayed "current" while kept alive.
      container
          .read(currentSingleExtensionProvider.notifier)
          .setExtension(_ani);
      router.go('/search');
      await tester.pump();
      router.push('/search/single', extra: SearchPageParam(meta: _ani));
      await tester.pumpAndSettle();
      router.go('/home');
      await tester.pumpAndSettle();
      expect(_probeText(tester), 'scope:global:-');

      router.go('/home/favorite');
      await tester.pumpAndSettle();
      expect(_probeText(tester), 'scope:favorites:-');
    });
  });

  group('page search focus', () {
    testWidgets('focus targets the registered field; unregister is per node', (
      tester,
    ) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(child: TextField(focusNode: node)),
        ),
      );
      final notifier = container.read(pageSearchFocusProvider.notifier);
      expect(notifier.focus(SearchScopeKind.favorites), isFalse);

      notifier.register(SearchScopeKind.favorites, node);
      expect(notifier.focus(SearchScopeKind.favorites), isTrue);
      await tester.pump();
      expect(node.hasFocus, isTrue);

      // A stale node's unregister must not drop the live one.
      notifier.unregister(SearchScopeKind.favorites, FocusNode());
      expect(
        container.read(pageSearchFocusProvider),
        contains(SearchScopeKind.favorites),
      );
      notifier.unregister(SearchScopeKind.favorites, node);
      expect(container.read(pageSearchFocusProvider), isEmpty);
    });
  });

  test('shortcut label is platform-correct', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(shortcutLabel('K'), '⌘K');
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(shortcutLabel('K'), 'Ctrl K');
    debugDefaultTargetPlatformOverride = null;
  });
}
