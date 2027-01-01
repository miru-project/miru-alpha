import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:grpc/grpc.dart';
import 'package:miru_alpha/miru_core/grpc_failure.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';

/// The way to a picture, in order: the link, then what it leads to.
enum WatchStep { extension, source }

/// Who failed. Texts: `watch.fail.<name>`.
enum WatchCause {
  /// the app's own core is not answering
  core,
  extension,
  mirror,
  video,

  /// A download that is gone. No error to anyone: the page streams instead.
  file,
}

class WatchFailure {
  const WatchFailure(
    this.cause, {
    required this.message,
    this.host,
    this.answer,
    this.trace = '',
    this.mirrors = const [],
  });

  final WatchCause cause;

  /// The error itself, "TypeError: x is undefined", without who passed it on.
  final String message;
  final String? host;

  /// What [host] said, "403 Forbidden"; null when it did not.
  final String? answer;

  /// Where in the extension, one call a line.
  final String trace;
  final List<pb.ExtensionMirrorGroup> mirrors;

  String get title => 'watch.fail.${cause.name}'.i18n;

  /// The place in the extension, "at watch (example.a.js:16)"; null when it is
  /// not known.
  String? get where {
    final js = RegExp(r'at (\S+) \(([^():]+\.js):(\d+)').firstMatch(trace);
    if (js != null) return 'at ${js[1]} (${js[2]}:${js[3]})';
    final go = RegExp(r'[\w.-]+\.go:\d+').firstMatch(trace);
    return go == null ? null : 'at ${go[0]}';
  }

  /// For whoever wrote the extension. The host only: a full link can carry a
  /// login.
  String report(ExtensionMeta meta, String episode) => [
    '${meta.name} ${meta.version} (${meta.packageName}, API ${meta.api})',
    episode,
    '',
    title,
    if (host != null) '$host: ${answer ?? 'no response'}',
    message,
    if (trace.isNotEmpty) trace,
  ].join('\n');

  /// The extension, or the mirror it was asked for, gave no stream.
  factory WatchFailure.of(Object error) {
    final mirror = error is WatchMirrorException ? error : null;
    final cause = mirror?.cause ?? error;
    // the app's own stack says nothing about an extension
    final failure = GrpcFailure.from(cause);
    final lines = failure.headline
        .replaceFirst(_passedOn, '')
        // "SyntaxError: SyntaxError: ", once by the engine, once by its error
        .replaceFirstMapped(RegExp(r'^(\w+: )\1'), (match) => match[1]!)
        .split('\n')
        .map((line) => line.trimRight())
        .where((line) => line.isNotEmpty)
        .toList();
    return WatchFailure(
      mirror != null
          ? .mirror
          : cause is GrpcError && cause.code == StatusCode.unavailable
          ? .core
          : .extension,
      message: lines.firstOrNull ?? failure.codeName,
      // a script's calls come with its error, a compiled extension's beside
      // it; else that is the core's own stack, which helps no author
      trace:
          (lines.length > 1
                  ? lines.skip(1)
                  : failure.stackLines.any(
                      (line) => line.contains('/miru-core/'),
                    )
                  ? const <String>[]
                  : failure.stackLines)
              // the line that starts every script
              .where((line) => !line.contains('at <eval>'))
              .map((line) => line.replaceAll('\t', '  '))
              .join('\n'),
      mirrors: mirror == null
          ? const []
          : otherMirrors(mirror.v2watch, mirror.mirrorUrl),
    );
  }

  /// What the core and the script engine put before the error itself.
  static final _passedOn = RegExp(
    r'^(exception: )?((watch|mirror) [\w.-]+: )?(extension code \d+: )?'
    r'(extension [\w.-]+ not loaded: )?'
    r'(js exception:\s*(stack:\s*)?)?',
    caseSensitive: false,
  );
}

/// What there is to switch to from [current], in the extension's own groups.
/// Empty for V1, which has no mirrors, and where the one is all there is.
List<pb.ExtensionMirrorGroup> otherMirrors(
  pb.ExtensionWatch? watch,
  String? current,
) => [
  for (final group in watch?.groups ?? const <pb.ExtensionMirrorGroup>[])
    if (group.mirrors.any((mirror) => mirror.url != current))
      pb.ExtensionMirrorGroup(
        title: group.title,
        mirrors: group.mirrors.where((mirror) => mirror.url != current),
      ),
];

const _patience = Duration(seconds: 8);

/// Asks the server itself why [url] does not play: the engine only knows that
/// it does not.
Future<WatchFailure> diagnoseStream(
  String url, {
  required Map<String, String> headers,
  required String message,
  bool isFile = false,
}) async {
  if (isFile) {
    final path = url.startsWith('file:') ? Uri.parse(url).toFilePath() : url;
    return WatchFailure(
      File(path).existsSync() ? .video : .file,
      message: message,
    );
  }
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.isScheme('http') && !uri.isScheme('https')) {
    return WatchFailure(
      .extension,
      message: url.isEmpty
          ? 'No url in what it returned'
          : 'Not a web address: ${url.length > 40 ? '${url.substring(0, 40)}…' : url}',
    );
  }
  final host = MiruRequest.targetOf(uri).host;
  WatchFailure at(String? answer) =>
      WatchFailure(.video, message: message, host: host, answer: answer);
  final cancel = CancelToken();
  try {
    final response = await MiruRequest.rawStream(
      url,
      headers: headers,
      cancelToken: cancel,
    ).timeout(_patience);
    // it came, and the player cannot use it
    return at(response.headers.value('content-type') ?? message);
  } on DioException catch (error) {
    final response = error.response;
    return at(
      response == null ||
              response.headers.value(MiruRequest.proxyErrorHeader) != null
          ? null
          : '${response.statusCode} ${response.statusMessage ?? ''}'.trim(),
    );
  } on TimeoutException {
    return at(null);
  } finally {
    // the whole video would follow
    cancel.cancel();
  }
}
