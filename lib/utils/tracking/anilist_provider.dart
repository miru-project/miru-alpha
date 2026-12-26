import 'package:dio/dio.dart';
import 'package:miru_alpha/miru_core/core.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/http/request.dart';

enum AnilistType { anime, manga }

enum AnilistMediaListStatus {
  current,
  completed,
  planning,
  paused,
  dropped,
  repeating,
}

class AniListProvider {
  static const String apiUrl = 'https://graphql.anilist.co';

  /// Fixed: the address AniList has on file for Miru.
  static const String loginUrl = 'http://127.0.0.1:3000/anilist';

  static String _typeToQuery(AnilistType type) {
    return (type == AnilistType.anime) ? "ANIME" : "MANGA";
  }

  static String mediaListStatusToQuery(
    AnilistMediaListStatus status, {
    bool firstLetterUpperCase = false,
  }) {
    switch (status) {
      case AnilistMediaListStatus.current:
        return "CURRENT";
      case AnilistMediaListStatus.completed:
        return "COMPLETED";
      case AnilistMediaListStatus.planning:
        return "PLANNING";
      case AnilistMediaListStatus.paused:
        return "PAUSED";
      case AnilistMediaListStatus.dropped:
        return "DROPPED";
      case AnilistMediaListStatus.repeating:
        return "REPEATING";
    }
  }

  static String mediaListStatusToTranslate(
    AnilistMediaListStatus status,
    AnilistType type,
  ) {
    switch (status) {
      case AnilistMediaListStatus.current:
        return (type == AnilistType.anime)
            ? "tracking.anilist.watching".i18n
            : "tracking.anilist.reading".i18n;
      case AnilistMediaListStatus.completed:
        return "tracking.anilist.completed".i18n;
      case AnilistMediaListStatus.planning:
        return "tracking.anilist.planning".i18n;
      case AnilistMediaListStatus.paused:
        return "tracking.anilist.hold-on".i18n;
      case AnilistMediaListStatus.dropped:
        return "tracking.anilist.dropped".i18n;
      case AnilistMediaListStatus.repeating:
        return (type == AnilistType.anime)
            ? "tracking.anilist.re-watching".i18n
            : "tracking.anilist.re-reading".i18n;
    }
  }

  static AnilistMediaListStatus stringToMediaListStatus(String status) {
    switch (status) {
      case "CURRENT":
        return AnilistMediaListStatus.current;
      case "COMPLETED":
        return AnilistMediaListStatus.completed;
      case "PLANNING":
        return AnilistMediaListStatus.planning;
      case "PAUSED":
        return AnilistMediaListStatus.paused;
      case "DROPPED":
        return AnilistMediaListStatus.dropped;
      case "REPEATING":
        return AnilistMediaListStatus.repeating;
      default:
        return AnilistMediaListStatus.current;
    }
  }

  static Future<void> logout() async {
    await MiruRequest.rawGet('${Core.baseUrl}/anilist/logout');
  }

  static Future postRequest({
    Map<String, dynamic>? varibale,
    required String queryString,
  }) async {
    try {
      final response = await MiruRequest.post(
        apiUrl,
        {"query": queryString},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
      return response;
    } catch (e) {
      logger.info(e);
    }
  }

  static const _viewerQuery =
      """{Viewer {name  id avatar{medium} statistics{anime{episodesWatched}manga{chaptersRead}}}}""";

  /// The signed-in user; null when signed out (AniList answers 400 / 401).
  /// Anything else, offline included, throws: it says nothing about the login.
  static Future<AnilistUser?> viewer() async {
    try {
      final response = await MiruRequest.post(
        apiUrl,
        {"query": _viewerQuery},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
      final user = response["data"]?["Viewer"];
      return user == null ? null : AnilistUser.fromJson(user);
    } on DioException catch (e) {
      if (const [400, 401].contains(e.response?.statusCode)) return null;
      rethrow;
    }
  }

  static Future<List<AnilistList>> getCollection(
    AnilistType anilistType,
    int userid,
  ) async {
    final query =
        """
      {
        MediaListCollection(userId: $userid, type : ${_typeToQuery(anilistType)}) {
          lists {
            status
            entries {
              id
              status
              progress
              score
              media {
                id
                status
                chapters
                episodes
                meanScore
                isFavourite
                nextAiringEpisode {
                  episode
                }
                coverImage {
                  large
                }
                title {
                  userPreferred
                  english
                  romaji
                  native
                }
              }
            }
          }
        }
      }
      """;
    final res = await postRequest(queryString: query);
    final lists = res["data"]["MediaListCollection"]["lists"] as List;
    return lists
        // Custom lists have no status and repeat entries of the others.
        .where((e) => e["status"] != null)
        .map((e) => AnilistList.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<AnilistMedia>> mediaQuerypage({
    required String searchString,
    required AnilistType type,
    int? page,
  }) async {
    final String nameQuery =
        """{Page(page:${page ?? 1}){
    media(search:"$searchString",type:${_typeToQuery(type)}){
        id
        type
        seasonYear
        isAdult
        description
        status
        episodes
        chapters
        season
        startDate{
            year
            month
            day
        }
        endDate{
            year
            month
            day
        }
        coverImage{
            large
        }
        title{
            romaji
            english
            native
            userPreferred 
        }
    }
  }}
  """;
    final res = await postRequest(queryString: nameQuery);
    final media = res["data"]["Page"]["media"] as List;
    return media
        .map((e) => AnilistMedia.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Current trending media from AniList's public catalogue, ranked by its
  /// trending order.
  ///
  /// No login required: the local proxy injects the stored token when the
  /// account is linked, and falls back to the anonymous request otherwise.
  /// [type] filters the catalogue when given; null mixes every media kind.
  static Future<List<AnilistMedia>> trendingMediaPage({
    AnilistType? type,
    int page = 1,
    int perPage = 14,
  }) async {
    final typeQuery = type == null ? '' : 'type:${_typeToQuery(type)}, ';
    final query =
        """{Page(page:$page, perPage:$perPage){
  media(${typeQuery}sort:TRENDING_DESC, isAdult:false){
    id
    type
    status
    episodes
    chapters
    meanScore
    coverImage{
        large
    }
    title{
        userPreferred
    }
  }
}}
""";
    final res = await postRequest(queryString: query);
    if (res == null) {
      throw Exception('AniList request failed');
    }
    final data = res['data'];
    if (data == null) {
      throw Exception('AniList response missing data');
    }
    final media = data['Page']['media'] as List;
    return media
        .map((e) => AnilistMedia.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Banner catalogue: trending media with the wide artwork, description and
  /// title variants the home banner renders. Adult content excluded.
  static Future<List<AnilistMedia>> trendingBannerPage({
    required AnilistType type,
    int page = 1,
    int perPage = 5,
  }) async {
    final query =
        """{Page(page:$page, perPage:$perPage){
  media(type:${_typeToQuery(type)}, sort:TRENDING_DESC, isAdult:false){
    id
    type
    status
    episodes
    chapters
    meanScore
    description(asHtml:false)
    bannerImage
    coverImage{
        large
    }
    title{
        romaji
        english
        userPreferred
    }
  }
}}
""";
    final res = await postRequest(queryString: query);
    if (res == null) {
      throw Exception('AniList request failed');
    }
    final data = res['data'];
    if (data == null) {
      throw Exception('AniList response missing data');
    }
    final media = data['Page']['media'] as List;
    return media
        .map((e) => AnilistMedia.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<int> editList({
    required AnilistMediaListStatus status,
    int? mediaId,
    int? id,
    int? progress,
    double? score,
    DateTime? startDate,
    DateTime? endDate,
    bool? isPrivate,
  }) async {
    final queryList = [];
    if (id == null) {
      queryList.add("mediaId:$mediaId");
    } else {
      queryList.add("id:$id");
    }

    if (score != null) {
      queryList.add("score:$score");
    }

    if (progress != null) {
      queryList.add("progress:$progress");
    }

    if (startDate != null) {
      queryList.add(
        "startedAt:{year:${startDate.year},month:${startDate.month},day:${startDate.day}}",
      );
    }

    if (endDate != null) {
      queryList.add(
        "completedAt:{year:${endDate.year},month:${endDate.month},day:${endDate.day}}",
      );
    }

    final queryStr = queryList.join(",");

    final queryString =
        """mutation{
    SaveMediaListEntry(status:${mediaListStatusToQuery(status)},private:${isPrivate ?? false},$queryStr){
        id
      }
    }""";

    final res = await postRequest(queryString: queryString);
    return res["data"]["SaveMediaListEntry"]["id"];
  }

  static Future<bool> deleteList({required int id}) async {
    final String deleteMutation =
        """
    mutation{
        DeleteMediaListEntry(id:$id){
              deleted
      }
    }
    """;
    final res = await postRequest(queryString: deleteMutation);
    return res["data"]["DeleteMediaListEntry"]["deleted"];
  }

  static Future<AnilistMedia> getMediaList(int id) async {
    final query =
        """
{
   Media(id: $id) {
    id
    title {
      userPreferred
    }
    coverImage {
      large
    }
    bannerImage
    type
    status
    episodes
    chapters
    volumes
    isFavourite
    nextAiringEpisode {
      episode
    }
    characters(sort: [ROLE, RELEVANCE, ID]) {
      edges {
        role
        node {
          id
          name {
            full
            native
          }
          image {
            large
            medium
          }
        }
        voiceActors(language: JAPANESE, sort: [RELEVANCE, ID]) {
          id
          name {
            full
            native
          }
          image {
            large
            medium
          }
        }
      }
    }
    mediaListEntry {
      id
      mediaId
      status
      score
      advancedScores
      progress
      progressVolumes
      repeat
      priority
      private
      hiddenFromStatusLists
      customLists
      notes
      updatedAt
      startedAt {
        year
        month
        day
      }
      completedAt {
        year
        month
        day
      }
      user {
        id
        name
      }
    }
  }
}
""";
    final res = await postRequest(queryString: query);
    return AnilistMedia.fromJson(res["data"]["Media"]);
  }
}
