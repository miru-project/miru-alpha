import 'dart:convert';

import 'package:dio/dio.dart';

class MiruRequest {
  static final _dio = Dio();
  static late final Uri baseHost;
  static late final Uri proxyBaseUrl;
  static Uri? _core;

  static void ensureInitalized({required String host}) {
    baseHost = Uri.parse(host);
    _core = baseHost;
    proxyBaseUrl = baseHost.replace(path: '/proxy/');
  }

  static Future<dynamic> get(String url, {Options? options}) async {
    final response = await _dio.get(proxyUrl(url).toString(), options: options);
    return response.data;
  }

  static Future<dynamic> post(
    String url,
    Map<String, dynamic> data, {
    Options? options,
  }) async {
    final response = await _dio.post(
      proxyUrl(url).toString(),
      data: data,
      options: options,
    );
    return response.data;
  }

  /// Any [method] through the proxy, for verbs without a helper (DELETE).
  static Future<dynamic> send(
    String method,
    String url, {
    Map<String, dynamic>? data,
    Options? options,
  }) async {
    final response = await _dio.request(
      proxyUrl(url).toString(),
      data: data,
      options: (options ?? Options()).copyWith(method: method),
    );
    return response.data;
  }

  static Future<dynamic> rawGet(String url, {Options? options}) async {
    final response = await _dio.get(url, options: options);
    return response.data;
  }

  /// The whole response, body unread: for callers that need its headers.
  static Future<Response<ResponseBody>> rawStream(
    String url, {
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) => _dio.get<ResponseBody>(
    url,
    options: Options(headers: headers, responseType: ResponseType.stream),
    cancelToken: cancelToken,
  );

  static Future<dynamic> rawPost(
    String url,
    Map<String, dynamic> data, {
    Options? options,
  }) async {
    final response = await _dio.post(url, data: data, options: options);
    return response.data;
  }

  static Uri proxyUrl(String url) {
    return proxyBaseUrl.resolve(Uri.encodeComponent(url));
  }

  static Future<void> download(String url, String savePath) async {
    await _dio.download(proxyUrl(url).toString(), savePath);
  }

  /// [url] as the video engine may open it: on the core, whoever it came from.
  /// The engine follows links on its own, so it never gets another server's.
  static String streamUrl(String url, Map<String, dynamic> headers) {
    final core = _core;
    final uri = Uri.tryParse(url);
    if (core == null ||
        uri == null ||
        !uri.isScheme('http') && !uri.isScheme('https') ||
        isStream(uri) ||
        uri.origin == core.origin) {
      return url;
    }
    final name = uri.pathSegments.where((it) => it.isNotEmpty).lastOrNull;
    return core
        .replace(
          pathSegments: ['proxy', name ?? 'stream'],
          queryParameters: {
            '__u': _encode(url),
            if (headers.isNotEmpty)
              '__mh': _encode(
                jsonEncode({
                  for (final MapEntry(:key, :value) in headers.entries)
                    key: '$value',
                }),
              ),
          },
        )
        .toString();
  }

  /// A stream url of the core's proxy.
  static bool isStream(Uri url) =>
      url.path.startsWith('/proxy/') && url.queryParameters['__u'] != null;

  /// The master playlist [url] with only [variant] and its audio in it, the
  /// first one when null. The core does that; other playlists are not touched.
  static String singleVariant(String url, [Uri? variant]) =>
      isStream(Uri.parse(url))
      ? '$url&__v=${variant == null ? '' : _encode('${targetOf(variant)}')}'
      : url;

  /// Unpadded, like the core.
  static String _encode(String text) =>
      base64Url.encode(utf8.encode(text)).replaceAll('=', '');

  /// Set by the proxy on an answer of its own: the server was not reached.
  static const proxyErrorHeader = 'miru-proxy-error';

  /// The address behind a stream url of the core's proxy; any other url is
  /// its own.
  static Uri targetOf(Uri url) {
    if (!isStream(url)) return url;
    final target = url.queryParameters['__u']!;
    try {
      return Uri.parse(utf8.decode(base64Url.decode(base64.normalize(target))));
    } on FormatException {
      return url;
    }
  }
}
