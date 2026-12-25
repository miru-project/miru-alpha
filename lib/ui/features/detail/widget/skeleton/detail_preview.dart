import 'package:flutter/widgets.dart';

/// What is known of a title before its detail arrives: the tapped card, else
/// the user's own favorite / history of it.
@immutable
class DetailPreview {
  const DetailPreview({this.title, this.cover});

  /// First non-empty value of each field.
  factory DetailPreview.of(Iterable<({String? title, String? cover})> sources) {
    String? first(Iterable<String?> values) => values.nonNulls
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .firstOrNull;
    return DetailPreview(
      title: first(sources.map((s) => s.title)),
      cover: first(sources.map((s) => s.cover)),
    );
  }

  final String? title;
  final String? cover;
}
