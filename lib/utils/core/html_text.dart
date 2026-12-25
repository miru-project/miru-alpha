import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

final _tag = RegExp(r'<[^>]*>', multiLine: true);
final _tagName = RegExp(r'^<\s*/?\s*([a-zA-Z0-9]+)');
final _hexEntity = RegExp(r'&#x([0-9a-fA-F]+);');
final _decEntity = RegExp(r'&#(\d+);');
final _horizontalWs = RegExp(r'[ \t]+');
final _mdLink = RegExp(r'\[([^\]\n]+)\]\((https?://[^)\s]+)\)');

/// Japanese or Chinese running straight into a Latin sentence.
final _scriptSeam = RegExp(
  r'([\u3040-\u30ff\u4e00-\u9fff。！？」』）!?])[ \t]+(?=[A-Z][a-z]+[ -][A-Za-z])',
);

/// Sources that ship a synopsis twice, original then translation, often glue
/// the two together; this parts them. Short text is left alone: there a Latin
/// name after Japanese is one sentence.
String splitScripts(String source) => source.replaceAllMapped(_scriptSeam, (m) {
  const paragraph = 60;
  return m.start >= paragraph && source.length - m.end >= paragraph
      ? '${m[1]}<br>\n'
      : m[0]!;
});

/// Converts the inline-HTML subset that extension descriptions ship
/// (`<i>`, `<b>`, `<br>`, entity codes …) into a styled [TextSpan] for
/// `Text.rich`, so `<i>title</i>` renders as italics instead of literal
/// angle brackets on screen.
///
/// Unknown tags disappear along with their brackets while their inner
/// text is kept, and an unclosed emphasis tag styles through the end of
/// the string — source descriptions are hand-written and frequently
/// unbalanced. Consecutive line breaks collapse to one.
///
/// Markdown links (`[label](url)`) show their label; [link] makes them
/// tappable, and its caller disposes the recognizers.
TextSpan htmlToSpan(
  String source, {
  required TextStyle style,
  GestureRecognizer Function(String url)? link,
}) {
  final children = <InlineSpan>[];
  var italic = 0;
  var bold = 0;

  void add(String text, {String? url}) {
    if (text.isEmpty) return;
    final to = url == null ? null : link?.call(url);
    children.add(
      TextSpan(
        text: text,
        recognizer: to,
        style: style.copyWith(
          fontStyle: italic > 0 ? FontStyle.italic : null,
          fontWeight: bold > 0 ? FontWeight.w600 : null,
          decoration: to == null ? null : TextDecoration.underline,
        ),
      ),
    );
  }

  void emit(String raw) {
    final text = _decodeEntities(raw.replaceAll(_horizontalWs, ' '));
    var from = 0;
    for (final m in _mdLink.allMatches(text)) {
      add(text.substring(from, m.start));
      add(m[1]!, url: m[2]);
      from = m.end;
    }
    add(text.substring(from));
  }

  void emitBreak() {
    final last = children.isEmpty ? null : children.last;
    if (last is TextSpan && (last.text ?? '').endsWith('\n')) return;
    children.add(const TextSpan(text: '\n'));
  }

  var cursor = 0;
  for (final match in _tag.allMatches(source)) {
    emit(source.substring(cursor, match.start));
    cursor = match.end;

    final tag = match.group(0)!;
    final name = _tagName.firstMatch(tag)?.group(1)?.toLowerCase();
    if (name == null) continue;
    final closing = tag.startsWith('</') || tag.endsWith('/>');

    switch (name) {
      case 'i' || 'em':
        italic = closing ? (italic > 0 ? italic - 1 : 0) : italic + 1;
      case 'b' || 'strong':
        bold = closing ? (bold > 0 ? bold - 1 : 0) : bold + 1;
      case 'br':
        emitBreak();
      case 'p' ||
          'div' ||
          'li' ||
          'ul' ||
          'ol' ||
          'h1' ||
          'h2' ||
          'h3' ||
          'h4' ||
          'h5' ||
          'h6' ||
          'blockquote' ||
          'pre':
        // Block boundaries read as line breaks in plain text.
        emitBreak();
      default:
        // Unknown/self-closing tags (img, span, a …) drop their brackets
        // only; emit() below keeps the inner text they wrap.
        break;
    }
  }
  emit(source.substring(cursor));
  return TextSpan(style: style, children: children);
}

/// Decodes the entity codes sources actually emit, `&amp;` last so a
/// literal `&amp;lt;` does not double-decode.
String _decodeEntities(String text) => text
    .replaceAllMapped(
      _hexEntity,
      (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)),
    )
    .replaceAllMapped(
      _decEntity,
      (m) => String.fromCharCode(int.parse(m.group(1)!)),
    )
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');
