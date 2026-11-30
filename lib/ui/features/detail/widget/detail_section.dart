import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

// Re-export DetailSkeleton (now defined in skeleton.dart) so existing importers
// that pulled it in via detail_section.dart keep working.
export 'skeleton.dart';

/// Builder signature for the skeleton placeholder shown while [Detial] is
/// loading. Using a typedef (instead of the engine's [WidgetBuilder]) keeps
/// the call site terse: `skeletonBuilder: (ctx) => DetailSkeleton(...)`.
typedef SkeletonBuilder = Widget Function(BuildContext);

/// Subscribes to [DetialState] and renders one of three sub-states:
///   * `loading` → askeleton sized to [skeletonBuilder]
///   * `error`   → a tile that shows the message and a Retry button
///   * `ready`   → the [content] builder, receiving the current value
///
/// Each detail widget uses its own copy, so the data fetch is observed
/// independently per section. Retry calls [Detial.retry] on the provider,
/// which re-fetches the detail; a monotonic [DetialState.retryToken] is
/// bumped so any sub-state watching it also rebuilds.
class DetailSection<T> extends ConsumerWidget {
  const DetailSection({
    super.key,
    required this.detailPr,
    required this.content,
    required this.skeletonBuilder,
    this.selector,
    this.errorBuilder,
  });

  final DetialProvider detailPr;
  final Widget Function(BuildContext, T) content;
  final SkeletonBuilder skeletonBuilder;
  final T Function(DetialState)? selector;

  /// Optional override of the default retry tile. It receives the error state
  /// so a caller holding data the fetch failed for (the route-phase detail)
  /// can keep that content on screen and compose its own retry affordance —
  /// a source-named failure line, for one — instead of blanking the whole
  /// section.
  final Widget Function(BuildContext context, DetialState state)? errorBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(detailPr);
    // Status swaps (loading -> error -> ready) cross-fade instead of
    // hard-swapping, so the section settles rather than jumps.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      child: switch (s.status) {
        DetialStatus.loading => KeyedSubtree(
          key: const ValueKey('loading'),
          child: skeletonBuilder(context),
        ),
        DetialStatus.error => KeyedSubtree(
          key: const ValueKey('error'),
          child: errorBuilder != null
              ? errorBuilder!(context, s)
              : DetailRetryTile(
                  message: s.lastError,
                  onRetry: () => ref.read(detailPr.notifier).retry(),
                ),
        ),
        DetialStatus.ready => KeyedSubtree(
          key: const ValueKey('ready'),
          child: content(context, selector?.call(s) ?? s as T),
        ),
      },
    );
  }
}

/// Tappable destructive alert naming the failure; whole-surface tap retries.
/// Used by [DetailSection] when [DetialState.status] is [DetialStatus.error],
/// and by the detail skeleton's fetch-failed state.
class DetailRetryTile extends StatelessWidget {
  const DetailRetryTile({
    super.key,
    this.title,
    this.message,
    required this.onRetry,
  });

  /// Primary failure line. Defaults to the generic "load failed" label;
  /// callers that know the source pass the source-named line instead.
  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final msg = message;
    return FTappable(
      onPress: onRetry,
      child: FAlert(
        variant: .destructive,
        title: Text(title ?? 'detail.load_failed'.i18n),
        subtitle: msg == null
            ? null
            : Text(msg, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// The failed fetch's raw error and stack trace as a de-emphasized code card
/// under the [DetailRetryTile]: a label header with a copy affordance, then
/// the error message and the trace in a height-capped scrollable monospace
/// block. Visible by default per the product directive.
class DetailErrorTrace extends StatelessWidget {
  const DetailErrorTrace({super.key, this.error, this.stackTrace});

  final Object? error;
  final StackTrace? stackTrace;

  @override
  Widget build(BuildContext context) {
    final err = error;
    final trace = stackTrace;
    if (err == null && trace == null) return const SizedBox.shrink();
    final colors = context.theme.colors;
    // Explicit container: the touch theme's FCard padding (~12) reads
    // cramped around a code block, and the style delta didn't hold it.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.muted.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'STACK TRACE',
                  style: context.theme.typography.body.xs.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: colors.mutedForeground,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Clipboard.setData(
                  ClipboardData(
                    text: [
                      if (err != null) '$err',
                      if (trace != null) '$trace',
                    ].join('\n\n'),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        FLucideIcons.copy,
                        size: 12,
                        color: colors.mutedForeground,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Copy',
                        style: context.theme.typography.body.xs.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
              stops: [0.0, 0.88, 1.0],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: ConstrainedBox(
              // Vertical cap for the panel; the frames themselves run on
              // single non-wrapping lines inside a horizontal scroller so
              // long packages paths never cram mid-token. primary: false
              // keeps this scroller's position independent of the page's
              // PrimaryScrollController — otherwise dragging the trace
              // scrolls the whole page (header included) with it.
              constraints: const BoxConstraints(maxHeight: 140),
              child: SingleChildScrollView(
                primary: false,
                physics: const ClampingScrollPhysics(),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (err != null)
                        Text(
                          '$err',
                          softWrap: false,
                          style: context.theme.typography.body.xs2.copyWith(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                            color: colors.destructive,
                            height: 1.5,
                          ),
                        ),
                      if (trace != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          '$trace',
                          softWrap: false,
                          style: context.theme.typography.body.xs2.copyWith(
                            fontFamily: 'monospace',
                            color: colors.mutedForeground,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
