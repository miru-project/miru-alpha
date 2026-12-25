import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// The source lists nothing to play: says so, and where to look.
class EpisodeListEmpty extends StatelessWidget {
  const EpisodeListEmpty({
    super.key,
    required this.meta,
    required this.detailUrl,
  });

  final ExtensionMeta meta;
  final String detailUrl;

  @override
  Widget build(BuildContext context) => _Empty(
    icon: FLucideIcons.listX,
    title: meta.type == ExtensionType.bangumi
        ? 'detail.no_episodes'.i18n
        : 'detail.no_chapters'.i18n,
    body: 'detail.empty_body'.fill({'source': meta.name}),
    action: FButton(
      variant: .outline,
      mainAxisSize: .min,
      prefix: const Icon(FLucideIcons.globe),
      onPress: () => context.push(
        '/mobileWebView',
        extra: WebviewParam(meta: meta, url: detailUrl),
      ),
      child: Text('detail.open_website'.i18n),
    ),
  );
}

/// A filter that matches nothing.
class EpisodeFilterEmpty extends StatelessWidget {
  const EpisodeFilterEmpty({super.key, required this.kind});

  final EpisodeKind? kind;

  @override
  Widget build(BuildContext context) => _Empty(
    icon: kind == EpisodeKind.downloaded
        ? FLucideIcons.download
        : FLucideIcons.checkCheck,
    title: kind == EpisodeKind.downloaded
        ? 'detail.none_downloaded'.i18n
        : 'detail.all_seen'.i18n,
  );
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        spacing: 8,
        children: [
          Icon(icon, size: 28, color: colors.mutedForeground),
          Text(
            title,
            textAlign: TextAlign.center,
            style: typography.body.sm.copyWith(fontWeight: FontWeight.w600),
          ),
          if (body case final body?)
            Text(
              body,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
          if (action case final action?) ...[const SizedBox(height: 4), action],
        ],
      ),
    );
  }
}
