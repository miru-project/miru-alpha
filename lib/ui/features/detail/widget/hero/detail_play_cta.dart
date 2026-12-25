import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_resume.dart';

/// The primary action, resume-aware: "Resume Ch. 3" over what is left of it,
/// or over its name while it hasn't been started.
class DetailPlayCta extends ConsumerWidget {
  const DetailPlayCta({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    required this.enabled,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  /// Greyed CTA (forui's disabled treatment for a null press) while the
  /// detail fetch is in a failed state.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = DetailResume(
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
      detailPr: detailPr,
    )..watchDeps(ref);
    final target = resume.targetIndex(ref);
    final title = resume.ctaLabel(ref, target);
    final name = resume.targetName(ref, target);
    // A name that only repeats the number says nothing new.
    final about =
        resume.progressLine(ref, target) ??
        (name == null || saysOwnNumber(name) ? null : name);
    // "Ep. 2" alone doesn't say of which season.
    final detailLine = [?about, ?resume.groupTitle(ref)].join(' · ');

    final ink = context.theme.colors.primaryForeground;

    final button = FButton(
      variant: .primary,
      style: const .delta(
        contentStyle: .delta(
          padding: .value(EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
          constraints: BoxConstraints(minHeight: 56),
        ),
      ),
      onPress: enabled && target != null
          ? () => resume.playNext(context, ref)
          : null,
      prefix: Icon(FLucideIcons.play, size: 18),
      // FButton's content row is not flexible, so the two-line column must
      // be wrapped in a Flexible itself — the episode name makes the
      // content far wider than the button's slot.
      builder: _flexChild,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.theme.typography.body.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
          if (detailLine.isNotEmpty)
            Text(
              detailLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.xs2.copyWith(color: ink),
            ),
        ],
      ),
    );
    final progress = resume.progress(ref, target);
    if (progress == 0) return button;
    return ClipRRect(
      borderRadius: context.theme.style.borderRadius.md,
      child: Stack(
        children: [
          button,
          // How far into it, along the button's own edge.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 4,
            child: IgnorePointer(
              child: ColoredBox(
                color: ink.withValues(alpha: 0.2),
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: progress,
                  child: ColoredBox(color: ink),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// FButton's documented `builder` hook; wrapping the content in [Expanded]
  /// left-aligns the icon + text at the button's start edge and pushes the
  /// remaining-time suffix to the far right, and lets the internal Row shrink
  /// instead of overflowing.
  static Widget _flexChild(
    BuildContext context,
    FButtonStyle style,
    TextStyle textStyle,
    IconThemeData iconStyle,
    FCircularProgressStyle progressStyle,
    Widget? child,
  ) => Expanded(child: child ?? const SizedBox.shrink());
}
