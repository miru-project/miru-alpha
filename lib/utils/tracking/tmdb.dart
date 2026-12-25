import 'package:dio/dio.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/miru_core/grpc_client.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';

/// TMDB calls need a credential (dart-define or Settings); the banner surfaces
/// this as a settings hint instead of a generic offline state.
class TmdbApiKeyMissingException implements Exception {
  const TmdbApiKeyMissingException();

  @override
  String toString() => 'TmdbApiKeyMissingException';
}

class TMDBProvider {
  static const apiKey = String.fromEnvironment('TMDB_API_KEY');
  static const apiAccessToken = String.fromEnvironment('TMDB_ACCESS_TOKEN');

  /// Credential from Settings → "TMDB api key": a v4 read access token when
  /// it looks like a JWT, a v3 api key otherwise. Missing settings storage
  /// (tests) counts as empty rather than throwing.
  static String get _settingCredential {
    try {
      return MiruSettings.getSettingSync<String>(SettingKey.tmdbKey).trim();
    } catch (_) {
      return '';
    }
  }

  /// Auth attempts for [url], most preferred first. The `--dart-define`
  /// values (dev launch configs) beat the Settings entry; a v4 bearer token
  /// beats a v3 api key. A 401 then falls through to the next variant.
  static List<({Options options, String url})> _authVariants(String url) {
    final setting = _settingCredential;
    final isJwt = setting.split('.').length == 3;
    return [
      for (final token in [
        if (apiAccessToken.isNotEmpty) apiAccessToken,
        if (setting.isNotEmpty && isJwt) setting,
      ])
        (
          url: url,
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
              'accept': 'application/json',
            },
          ),
        ),
      for (final key in [
        if (apiKey.isNotEmpty) apiKey,
        if (setting.isNotEmpty && !isJwt) setting,
      ])
        (
          url: url.contains('?') ? '$url&api_key=$key' : '$url?api_key=$key',
          options: Options(headers: {'accept': 'application/json'}),
        ),
    ];
  }

  /// GET [url] trying each credential variant in turn: a 401 (expired or
  /// wrong key) falls back to the next one. Returns null without hitting
  /// the network when no key is configured at all, so detail pages stay
  /// quiet instead of toasting a 401 on every entry.
  static Future<dynamic> _authGet(String url) => _authSend('GET', url);

  static Future<dynamic> _authSend(
    String method,
    String url, {
    Map<String, dynamic>? data,
  }) async {
    final variants = _authVariants(url);
    if (variants.isEmpty) {
      logger.warning('TMDB call skipped: no api key configured');
      return null;
    }
    DioException? unauthorized;
    for (final variant in variants) {
      try {
        return await MiruRequest.send(
          method,
          variant.url,
          data: data,
          options: variant.options,
        );
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) rethrow;
        unauthorized = e;
      }
    }
    throw unauthorized!;
  }

  /// Starts a sign-in: the page where the user approves Miru. The core does
  /// the OAuth round trip and stores the session, as for AniList.
  static Future<Uri> loginPage() async {
    if (!hasCredential) throw const TmdbApiKeyMissingException();
    final credentials = [
      apiAccessToken,
      apiKey,
      _settingCredential,
    ].where((c) => c.isNotEmpty).toList();
    for (final credential in credentials) {
      try {
        final res = await MiruRequest.rawPost(
          MiruRequest.baseHost.replace(path: '/tmdb/login').toString(),
          {'credential': credential},
        );
        return Uri.parse(res['url'] as String);
      } on DioException catch (e) {
        // 401: a rejected key; the next one may do, as in [_authSend].
        if (e.response?.statusCode != 401 || credential == credentials.last) {
          rethrow;
        }
      }
    }
    throw const TmdbApiKeyMissingException();
  }

  /// The user's session, which the core saved at sign-in; null = signed out.
  /// Read fresh: the browser may have finished a moment ago.
  static Future<String?> session() async {
    final response = await MiruGrpcClient.appSettingClient.getAppSetting(
      proto.GetAppSettingRequest(),
    );
    final value = response.settings
        .where((s) => s.key == 'tmdb_session_id')
        .firstOrNull
        ?.value;
    return value == null || value.isEmpty ? null : value;
  }

  static Future<void> logout() async {
    final id = await session();
    await MiruRequest.rawGet(
      MiruRequest.baseHost.replace(path: '/tmdb/logout').toString(),
    );
    if (id == null) return;
    try {
      await _userSend('DELETE', '/authentication/session', {'session_id': id});
    } catch (e) {
      // Signed out here either way.
      logger.info('TMDB session not ended remotely');
    }
  }

  static Future<Map<String, dynamic>> _userSend(
    String method,
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final resp = await _authSend(
      method,
      'https://api.themoviedb.org/3$path',
      data: data,
    );
    if (resp == null) throw const TmdbApiKeyMissingException();
    return (resp as Map).cast<String, dynamic>();
  }

  /// The signed-in user; null when signed out or the session was revoked.
  /// Anything else, offline included, throws.
  static Future<DomainTrackingAccount?> getAccount() async {
    // Never ask without one: an app token would answer for its own owner.
    final id = await session();
    if (id == null) return null;
    try {
      final json = await _userSend('GET', '/account?session_id=$id');
      final avatar = json['avatar']?['tmdb']?['avatar_path'] as String?;
      final name = json['name'] as String? ?? '';
      return DomainTrackingAccount(
        id: json['id'] as int,
        // The display name is optional there.
        name: name.isEmpty ? json['username'] as String? ?? '' : name,
        avatar: avatar == null ? null : getImageUrl(avatar),
        session: id,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) return null;
      rethrow;
    }
  }

  /// One page of [list] (`watchlist` / `favorite` / `rated`), newest first.
  static Future<({List<DomainTrackingEntry> items, int pages})> getListPage({
    required DomainTrackingAccount account,
    required String list,
    required TrackingMedia media,
    required String language,
    int page = 1,
  }) async {
    final kind = media == TrackingMedia.movie ? 'movies' : 'tv';
    final res = await _userSend(
      'GET',
      '/account/${account.id}/$list/$kind?session_id=${account.session}'
          '&language=$language&sort_by=created_at.desc&page=$page',
    );
    return (
      items: [
        for (final row in res['results'] as List)
          DomainTrackingEntry(
            media: media,
            mediaId: row['id'] as int,
            title: (row['title'] ?? row['name'] ?? '') as String,
            otherTitles: [
              ?(row['original_title'] ?? row['original_name']) as String?,
            ],
            cover: row['poster_path'] == null
                ? null
                : getImageUrl(row['poster_path'] as String),
            score: (row['rating'] as num?)?.toDouble(),
          ),
      ],
      pages: res['total_pages'] as int? ?? 1,
    );
  }

  /// Which of the user's lists one title is on, and its rating.
  static Future<Map<String, dynamic>> getTitleState(
    DomainTrackingAccount account,
    TrackingMedia media,
    int id,
  ) => _userSend(
    'GET',
    '/${media.name}/$id/account_states?session_id=${account.session}',
  );

  /// Puts a title on [list] (`watchlist` / `favorite`) or takes it off.
  static Future<void> setOnList(
    DomainTrackingAccount account,
    DomainTrackingEntry entry,
    String list, {
    required bool on,
  }) => _userSend(
    'POST',
    '/account/${account.id}/$list?session_id=${account.session}',
    {'media_type': entry.media.name, 'media_id': entry.mediaId, list: on},
  );

  /// Null [rating] removes it.
  static Future<void> rate(
    DomainTrackingAccount account,
    DomainTrackingEntry entry,
    double? rating,
  ) => _userSend(
    rating == null ? 'DELETE' : 'POST',
    '/${entry.media.name}/${entry.mediaId}/rating'
    '?session_id=${account.session}',
    rating == null ? null : {'value': rating},
  );

  static Future<TMDBDetail?> apiGetDetail(
    int tmdbId,
    String mediaType, {
    bool isRetry = false,
  }) async {
    final type = mediaType == "tv" ? "tv" : "movie";
    final url =
        "https://api.themoviedb.org/3/$type/$tmdbId?append_to_response=credits,images";

    try {
      final resp = await _authGet(url);
      if (resp == null) return null;
      return TMDBDetail.fromApi(resp, type);
    } catch (e) {
      if (!isRetry && e is DioException && e.response?.statusCode == 404) {
        // Fallback to the other media type since extensions sometimes misclassify
        final otherType = type == "tv" ? "movie" : "tv";
        return apiGetDetail(tmdbId, otherType, isRetry: true);
      }
      showSimpleToast("Failed to fetch TMDB detail: ${e.toString()}");
      return null;
    }
  }

  static String getImageUrl(String path) {
    return "https://image.tmdb.org/t/p/w300$path";
  }

  /// Wide backdrop for hero artwork; [getImageUrl] keeps w300 for posters.
  static String getBackdropUrl(String path) {
    return "https://image.tmdb.org/t/p/w1280$path";
  }

  /// True when any credential variant (dart-define or Settings) is configured.
  static bool get hasCredential =>
      _authVariants("https://api.themoviedb.org/3/configuration").isNotEmpty;

  /// "New on streaming" discover preset: titles carrying a flatrate
  /// (subscription) offer in the US region, newest first. A vote floor keeps
  /// the date-desc sort from surfacing unrated filler.
  ///
  /// Throws [TmdbApiKeyMissingException] when no credential is configured.
  static Future<List<dynamic>> apiDiscoverNewOnStreaming({
    required String mediaType,
    int page = 1,
  }) async {
    final type = mediaType == "tv" ? "tv" : "movie";
    final sortBy = type == "tv"
        ? "first_air_date.desc"
        : "primary_release_date.desc";
    final url =
        "https://api.themoviedb.org/3/discover/$type"
        "?language=en-US&page=$page&sort_by=$sortBy"
        "&with_watch_monetization_types=flatrate&watch_region=US"
        "&vote_count.gte=30";

    if (!hasCredential) {
      logger.warning('TMDB discover skipped: no api key configured');
      throw const TmdbApiKeyMissingException();
    }
    final resp = await _authGet(url);
    if (resp == null) throw const TmdbApiKeyMissingException();
    return resp['results'] as List;
  }

  /// Weekly trending titles across movies and TV (people filtered out).
  ///
  /// Throws [TmdbApiKeyMissingException] when no credential is configured.
  static Future<List<Map<String, dynamic>>> apiTrending({
    String window = 'week',
  }) async {
    if (!hasCredential) {
      logger.warning('TMDB trending skipped: no api key configured');
      throw const TmdbApiKeyMissingException();
    }
    final resp = await _authGet(
      "https://api.themoviedb.org/3/trending/all/$window?language=en-US",
    );
    if (resp == null) throw const TmdbApiKeyMissingException();
    return [
      for (final row in resp['results'] as List)
        if (row is Map<String, dynamic> &&
            (row['media_type'] == 'movie' || row['media_type'] == 'tv'))
          row,
    ];
  }

  static Future<TMDBDetail?> apiSearch(String query, String mediaType) async {
    final searchUrl =
        "https://api.themoviedb.org/3/search/multi?query=${Uri.encodeComponent(query)}";

    try {
      final searchResp = await _authGet(searchUrl);
      if (searchResp == null) return null;
      if ((searchResp['results'] as List).isNotEmpty) {
        final results = searchResp['results'] as List;
        final targetResult = results.firstWhere(
          (e) => e['media_type'] == 'movie' || e['media_type'] == 'tv',
          orElse: () => null,
        );

        if (targetResult != null) {
          return await apiGetDetail(
            targetResult['id'],
            targetResult['media_type'],
          );
        }
      }
    } catch (e) {
      showSimpleToast(e.toString());
    }
    return null;
  }
}
