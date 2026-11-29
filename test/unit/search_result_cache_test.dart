import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    show ExtensionListItem;
import 'package:miru_alpha/provider/extension_provider.dart';

/// The page-scoped result cache: a chip change inside `/search` must reuse the
/// pages already fetched, and only leaving the page drops them.
void main() {
  group('SearchResultCache', () {
    late SearchResultCache cache;
    setUp(() => cache = SearchResultCache());

    ExtensionListItem item(String title) =>
        ExtensionListItem(title: title, url: 'u-$title', cover: '');

    test('a miss fetches once and a second read hits the cache', () async {
      var calls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        calls++;
        return [item('Frieren')];
      }

      final first = await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      final second = await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);

      expect(calls, 1, reason: 'the second read must not touch the network');
      expect(identical(first, second), isTrue);
      expect(cache.length, 1);
    });

    test('a different query, page or source is a separate entry', () async {
      var calls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        calls++;
        return [item('x')];
      }

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      await cache.getOrFetch('ani.gogo', 1, 'jojo', fetch); // other query
      await cache.getOrFetch('ani.gogo', 2, 'frieren', fetch); // other page
      await cache.getOrFetch('rawkuma', 1, 'frieren', fetch); // other source

      expect(calls, 4, reason: 'each key is its own cache slot');
      expect(cache.length, 4);
    });

    test('clear drops every entry so the next read refetches', () async {
      var calls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        calls++;
        return [item('x')];
      }

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      cache.clear();
      expect(cache.length, 0);

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      expect(calls, 2, reason: 'after a clear the page is fetched again');
    });

    test('a null query and an empty query share one slot', () async {
      var calls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        calls++;
        return [item('x')];
      }

      await cache.getOrFetch('ani.gogo', 1, null, fetch);
      await cache.getOrFetch('ani.gogo', 1, '', fetch);
      expect(calls, 1, reason: 'both mean "browse latest", one cache entry');
    });

    test('evict(package, query) drops only that source/query', () async {
      var calls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        calls++;
        return [item('x')];
      }

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      await cache.getOrFetch('ani.gogo', 2, 'frieren', fetch);
      await cache.getOrFetch('ani.gogo', 1, 'jojo', fetch);
      await cache.getOrFetch('rawkuma', 1, 'frieren', fetch);
      expect(cache.length, 4);

      cache.evict('ani.gogo', 'frieren');

      // Both pages of that (source, query) are gone; the other query and the
      // other source survive.
      expect(cache.length, 2);

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      expect(calls, 5, reason: 'the evicted page must be fetched again');
    });

    test('CONTROL: without evict a retry is served from the cache', () async {
      // The bug evict exists for: retryFailed/refresh invalidate the provider,
      // and without dropping the entry first the refetch is handed the stored
      // list back — the retry looks like a no-op. Same code path, no evict.
      var networkCalls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        networkCalls++;
        return [item('stale')];
      }

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      // Stands in for the invalidate-triggered refetch.
      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);

      expect(
        networkCalls,
        1,
        reason: 'documents the regression: an invalidate alone hits no network',
      );
    });

    test('forceRefresh bypasses the cache but refreshes it', () async {
      var calls = 0;
      Future<List<ExtensionListItem>> fetch() async {
        calls++;
        return [item('v$calls')];
      }

      await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      final fresh = await cache.getOrFetch(
        'ani.gogo',
        1,
        'frieren',
        fetch,
        forceRefresh: true,
      );
      expect(calls, 2, reason: 'forceRefresh must hit the network');
      expect(fresh.single.title, 'v2');

      // The refreshed value replaced the stored one.
      final again = await cache.getOrFetch('ani.gogo', 1, 'frieren', fetch);
      expect(calls, 2);
      expect(again.single.title, 'v2');
    });
  });
}
