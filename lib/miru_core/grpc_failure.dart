import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart';
import 'package:grpc/protos.dart' show DebugInfo;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;

/// A gRPC failure flattened into the facts an error screen shows.
///
/// The transport only guarantees a code and a message; miru-core additionally
/// sends the failing operation and a Go stack as `google.rpc.DebugInfo` status
/// details, which arrive in [GrpcError.details]. This turns both into one shape
/// so every error surface renders the same thing instead of a bare "Unknown".
class GrpcFailure {
  const GrpcFailure({
    required this.code,
    required this.codeName,
    required this.headline,
    required this.details,
    required this.stackLines,
  });

  /// Builds the view model from any error a screen caught.
  ///
  /// Non-gRPC failures keep their own text so a panel is never blank.
  factory GrpcFailure.from(Object error, [StackTrace? stack]) {
    if (error is! GrpcError) {
      return GrpcFailure(
        code: -1,
        codeName: 'non-grpc',
        headline: error.toString(),
        details: '',
        stackLines: _splitStack(stack?.toString()),
      );
    }

    final details = <String>[];
    final stackLines = <String>[];
    for (final d in error.details ?? const <GeneratedMessage>[]) {
      if (d is DebugInfo) {
        if (d.detail.isNotEmpty) details.add(d.detail);
        stackLines.addAll(d.stackEntries);
        continue;
      }
      details.add(d.toString());
    }

    final message = error.message?.trim() ?? '';
    final headline = message.isEmpty
        ? (details.isEmpty ? 'miru-core reported no message' : details.first)
        : message;
    final extra = details.where((d) => d != headline).toList();

    return GrpcFailure(
      code: error.code,
      codeName: error.codeName,
      headline: headline,
      details: extra.join('\n\n'),
      stackLines: stackLines.isEmpty
          ? _splitStack(stack?.toString())
          : stackLines,
    );
  }

  /// Numeric gRPC status code.
  final int code;

  /// Symbolic name of [code], e.g. `Internal`.
  final String codeName;

  /// The line the user reads first: what failed, per miru-core.
  final String headline;

  /// Anything else miru-core reported beyond [headline].
  final String details;

  /// Server-side stack frames, when the core supplied them.
  final List<String> stackLines;

  /// Title for the error card, e.g. `Internal (13)`.
  String get title => '$codeName ($code)';

  /// False when the failure says nothing beyond its code — the UI can then skip
  /// the empty body instead of rendering a blank panel.
  bool get hasDetail => details.isNotEmpty || stackLines.isNotEmpty;

  /// One block of text for the clipboard / a bug report.
  String get fullReport {
    final b = StringBuffer()
      ..writeln('gRPC $code ($codeName)')
      ..writeln(headline);
    if (details.isNotEmpty) {
      b
        ..writeln()
        ..writeln(details);
    }
    if (stackLines.isNotEmpty) {
      b
        ..writeln()
        ..writeln('--- stack trace ---')
        // A tab is drawn as one narrow space.
        ..writeln(stackLines.join('\n').replaceAll('\t', '    '));
    }
    return b.toString();
  }

  Future<void> copyToClipboard() =>
      Clipboard.setData(ClipboardData(text: fullReport));

  static List<String> _splitStack(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split('\n')
        .map((l) => l.trimRight())
        .where((l) => l.isNotEmpty)
        .toList();
  }
}
