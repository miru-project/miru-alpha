import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/core/html_text.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/mobile_selection.dart';
import 'package:url_launcher/url_launcher.dart';

/// Rich-text description parsed from the extension's inline HTML (`<i>`/`<b>`/
/// `<br>` …), [_collapsedLines] until expanded; the toggle only shows when
/// something is cut off.
class DetailDescription extends HookWidget {
  const DetailDescription({super.key, required this.detail, this.full = false});

  final Detail detail;

  /// All of it, no toggle (About).
  final bool full;

  static const _collapsedLines = 3;

  @override
  Widget build(BuildContext context) {
    final expanded = useState(false);
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final desc = detail.desc?.trim() ?? '';
    if (desc.isEmpty) {
      return Text(
        'media.no_description'.i18n,
        style: typography.body.sm.copyWith(color: colors.mutedForeground),
      );
    }
    final span = htmlToSpan(
      desc,
      style: typography.body.sm.copyWith(
        color: colors.mutedForeground,
        height: 1.45,
      ),
    );
    if (full) return _FullText(detail: detail, text: desc);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style,
            children: [span],
          ),
          maxLines: _collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selectable with the mobile toolbar (Copy / Share / Select All …)
            // on every host — see [MobileSelection]. htmlToSpan only emits
            // TextSpans, so SelectionArea can select every segment.
            MobileSelection(
              shareTitle: detail.title,
              child: Text.rich(
                span,
                maxLines: expanded.value ? null : _collapsedLines,
                overflow: expanded.value ? null : TextOverflow.ellipsis,
              ),
            ),
            // Same air below as the toggle's own.
            if (!overflows) const SizedBox(height: 6),
            if (overflows)
              FTappable(
                onPress: () => expanded.value = !expanded.value,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Text(
                        expanded.value
                            ? 'media.show_less'.i18n
                            : 'media.read_more'.i18n,
                        style: typography.body.xs.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.foreground,
                        ),
                      ),
                      Icon(
                        expanded.value
                            ? FLucideIcons.chevronUp
                            : FLucideIcons.chevronDown,
                        size: 14,
                        color: colors.foreground,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The whole text: both languages apart, links that open.
class _FullText extends HookWidget {
  const _FullText({required this.detail, required this.text});

  final Detail detail;
  final String text;

  @override
  Widget build(BuildContext context) {
    final links = useMemoized(() => <GestureRecognizer>[]);
    void drop() {
      for (final l in links) {
        l.dispose();
      }
      links.clear();
    }

    useEffect(() => drop, const []);
    drop();
    return MobileSelection(
      shareTitle: detail.title,
      child: Text.rich(
        htmlToSpan(
          splitScripts(text),
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.foreground,
            height: 1.5,
          ),
          link: (url) {
            final tap = TapGestureRecognizer()
              ..onTap = () => launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              );
            links.add(tap);
            return tap;
          },
        ),
      ),
    );
  }
}
