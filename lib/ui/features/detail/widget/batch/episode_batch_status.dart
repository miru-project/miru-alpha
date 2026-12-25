import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// "Adding 3 of 12…": links are looked up one by one, which takes a while.
class EpisodeBatchProgress extends StatelessWidget {
  const EpisodeBatchProgress({
    super.key,
    required this.batch,
    required this.onStop,
  });

  final EpisodeBatch batch;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => _StatusRow(
    leading: const FCircularProgress(),
    text: 'detail.batch_adding'.i18n.fill({
      'done': '${batch.current}',
      'total': '${batch.total}',
    }),
    actions: [
      FButton(
        variant: .outline,
        size: .sm,
        mainAxisSize: .min,
        onPress: onStop,
        child: Text('detail.batch_stop'.i18n),
      ),
    ],
  );
}

/// What could not be added, until retried or dismissed.
class EpisodeBatchFailed extends StatelessWidget {
  const EpisodeBatchFailed({
    super.key,
    required this.count,
    required this.onRetry,
    required this.onDismiss,
  });

  final int count;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => _StatusRow(
    leading: Icon(
      FLucideIcons.circleAlert,
      size: 18,
      color: context.theme.colors.destructive,
    ),
    text: 'detail.batch_not_added'.i18n.fill({'count': '$count'}),
    actions: [
      FButton(
        variant: .outline,
        size: .sm,
        mainAxisSize: .min,
        onPress: onRetry,
        child: Text('common.retry'.i18n),
      ),
      SizedBox.square(
        dimension: 44,
        child: FButton.icon(
          variant: .ghost,
          semanticsLabel: 'common.close'.i18n,
          onPress: onDismiss,
          child: const Icon(FLucideIcons.x),
        ),
      ),
    ],
  );
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.leading,
    required this.text,
    required this.actions,
  });

  final Widget leading;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
    child: Row(
      spacing: 12,
      children: [
        leading,
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.sm.copyWith(
                color: context.theme.colors.foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        ...actions,
      ],
    ),
  );
}
