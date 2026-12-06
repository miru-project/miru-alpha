import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The sticky header every downloads screen carries: title with an optional
/// muted count, and a trailing action.
///
/// It matches the app's OTHER pushed pages (History, Extension detail) and
/// the Favorite tab: the same `scaffoldStyle.headerDecoration` surface and
/// the same bold 24px title, so the downloads screens read as one app with
/// the pages beside them rather than as their own vocabulary.
///
/// [showBack] is false on the TAB screens (the hub) and true on the pages
/// PUSHED onto it (queue, library, series): a tab has nowhere to go back to,
/// so a chevron there would offer a dead affordance. The Favorite tab is the
/// reference for that.
class DownloadsScreenHeader extends StatelessWidget {
  const DownloadsScreenHeader({
    super.key,
    required this.title,
    this.count,
    this.subtitle,
    this.trailing,
    this.showBack = true,
  });

  final String title;

  /// Muted count beside the title (queue depth, library entries).
  final String? count;

  /// A second muted figure after the count (e.g. the stored size).
  ///
  /// It rides here rather than on the chip row: metadata inline with the
  /// carousel squeezed the pills and broke the symmetry with the Favorites
  /// tab's tag rail.
  final String? subtitle;
  final Widget? trailing;

  /// Whether the back chevron is drawn. False on a tab-root page.
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    Widget? mutedFigure(String value) => Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        value,
        style: typography.body.xs2.copyWith(color: colors.mutedForeground),
      ),
    );

    final countText = count == null ? null : mutedFigure(count!);
    final subtitleText = subtitle == null ? null : mutedFigure(subtitle!);
    return DecoratedBox(
      decoration: context.theme.scaffoldStyle.headerDecoration,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Row(
          children: [
            if (showBack) const HeaderBack(),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  ?countText,
                  ?subtitleText,
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Section title with a muted meta line on its left and actions on its
/// right — the one shape every hub section header uses.
class DownloadsSectionHeader extends StatelessWidget {
  const DownloadsSectionHeader({
    super.key,
    required this.title,
    this.meta,
    this.trailing,
    this.onPress,
  });

  final String title;

  /// e.g. `2 / 2 slots` or `28.4 GB`.
  final String? meta;
  final Widget? trailing;

  /// Makes the WHOLE header row a tap target.
  ///
  /// The trailing door used to be the only tappable thing in the row, and
  /// its label was as narrow as its text. When the header itself is the
  /// door — the title and its count are the way into the list — the whole
  /// row should be the target, so the user does not have to hit the
  /// smallest thing on screen.
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final metaText = meta == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              meta!,
              style: typography.body.xs2.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          );
    // The title row is min-sized so its Flexible children (title + meta)
    // shrink instead of taking their intrinsic width: inside the header's
    // bounded row the inner Row would otherwise be handed unbounded width
    // and overflow the screen on a long title.
    final row = Row(
      children: [
        Expanded(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (metaText != null) ...[
                const SizedBox(width: 8),
                Flexible(child: metaText),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
    if (onPress == null) return row;
    return FTappable(
      onPress: onPress,
      child: row,
    );
  }
}

/// The Wi-Fi / free-space guardrail strip: the constraint and the budget on
/// one line so an overnight batch never surprises the user at breakfast.
///
/// The LEFT HALF — the "icon + wifi-only" text — is an FTappable that opens
/// the download settings page: the constraint it names is a SETTING, so the
/// strip is the setting's shortcut, not a dead readout. When the gate is
/// actively HOLDING the queue (wifi-only on, device on mobile data) the icon
/// and text render in the warning colour so the hold is visible without
/// opening anything.
class DownloadGuardrailStrip extends StatelessWidget {
  const DownloadGuardrailStrip({
    super.key,
    required this.summary,
    required this.freeSpace,
    required this.waitingForNetwork,
    required this.onOpenPreferences,
  });

  final String summary;
  final String freeSpace;
  final bool waitingForNetwork;
  final VoidCallback onOpenPreferences;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    // The design's guardrail strip is a `text-body-sm` readout (16px text,
    // 24px line) inside a 40px strip, so the padding is 8px rather than the
    // 10px a 20px line would need. body.xs2 made the strip 36px and it read
    // as a sliver against the search field below.
    //
    // Holding state gets the warning colour: a queue that is not moving
    // while the text says "N queued" is exactly the confusion this colour
    // exists to explain.
    final holding = waitingForNetwork;
    // FColors has no amber ramp (established in the paused-slot
    // readout below); the error ramp is the app's standing
    // attention colour.
    final holdColor = holding ? colors.error : colors.mutedForeground;
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: FTappable(
                onPress: onOpenPreferences,
                child: Row(
                  children: [
                    Icon(FLucideIcons.wifi, size: 16, color: holdColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.sm.copyWith(color: holdColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              freeSpace,
              style: typography.body.sm.copyWith(color: colors.foreground),
            ),
          ],
        ),
      ),
    );
  }
}

/// The hub's status block: the guardrail readout and the attention alert
/// in ONE card.
///
/// They were two separate full-width tiers, which stacked the hub's header
/// five deep and pushed the first section below the fold — the Favorites
/// tab reaches its content in three tiers. Merging them keeps both
/// readouts visible while spending a single tier.
class DownloadHubStatusCard extends StatelessWidget {
  const DownloadHubStatusCard({
    super.key,
    required this.summary,
    required this.freeSpace,
    required this.waitingForNetwork,
    required this.onOpenPreferences,
    this.attentionTitle,
    this.attentionSubtitle,
    this.attentionSeries = const [],
    this.attentionCauses = const [],
    this.onRetryAll,
    this.onOpenAttention,
  });

  final String summary;
  final String freeSpace;

  /// True when the device's interfaces do not satisfy the stored network
  /// policy; the guardrail's wifi half renders in the attention colour and
  /// taps into the setting.
  final bool waitingForNetwork;
  final VoidCallback onOpenPreferences;

  /// Null when nothing needs attention; the alert row is then omitted.
  final String? attentionTitle;
  final String? attentionSubtitle;

  /// The series names of the failed downloads.
  ///
  /// The alert row is where the user learns that something went wrong, so it
  /// has to say WHAT — a count alone sends them hunting through the queue
  /// for the item that failed.
  final List<String> attentionSeries;

  /// The real failure reasons, from the backend's error text.
  ///
  /// These replace the hard-coded cause sentence: the user is told what
  /// actually failed, in the backend's own words, instead of one guess
  /// that is only sometimes right.
  final List<String> attentionCauses;

  final VoidCallback? onRetryAll;

  /// Opens the queue's "Needs attention" tab.
  ///
  /// The banner says WHAT failed; this is the way to GO there. Without it
  /// the banner named the failing series and left the user to find them in
  /// the queue's default "All" tab.
  final VoidCallback? onOpenAttention;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final showAlert = attentionTitle != null && onRetryAll != null;
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The wifi-only half is TAPPABLE and routes into the download
            // settings — the constraint it names is a SETTING, so the strip
            // is that setting's shortcut, not a dead readout. When the gate
            // is holding the queue the row renders in the attention colour.
            Row(
              children: [
                Expanded(
                  child: FTappable(
                    onPress: onOpenPreferences,
                    child: Row(
                      children: [
                        Icon(
                          FLucideIcons.wifi,
                          size: 16,
                          color: waitingForNetwork
                              ? colors.error
                              : colors.mutedForeground,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            summary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.sm.copyWith(
                              color: waitingForNetwork
                                  ? colors.error
                                  : colors.mutedForeground,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  freeSpace,
                  style: typography.body.sm.copyWith(color: colors.foreground),
                ),
              ],
            ),
            if (showAlert) ...[
              const SizedBox(height: 8),
              FDivider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    FLucideIcons.triangleAlert,
                    size: 16,
                    color: colors.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          attentionTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        // The count and the real cause on ONE line, and
                        // the cause WRAPS rather than truncating. The old
                        // fixed cause sentence was cut off mid-word ("rate
                        // lim..."), which left the user unable to tell
                        // what had actually gone wrong — and the one thing
                        // this banner exists to say.
                        //
                        // The count string no longer carries a cause of its
                        // own: with the backend's reason beside it, a fixed
                        // guess would say the same thing twice.
                        Text(
                          attentionCauses.isEmpty
                              ? attentionSubtitle ?? ''
                              : '${attentionSubtitle ?? ''} · '
                                    '${attentionCauses.join(' · ')}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs2.copyWith(
                            color: colors.foreground,
                          ),
                        ),
                        // WHICH downloads failed, by name. Without this the
                        // alert says "3 failed links" and the user has to
                        // find them; with it the answer is on the alert.
                        //
                        // The line is a DOOR: tapping it opens the queue's
                        // "Needs attention" tab, so the banner that says
                        // what failed is also the way to go there.
                        if (attentionSeries.isNotEmpty)
                          onOpenAttention == null
                              ? Text(
                                  attentionSeries.take(3).join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.body.xs2.copyWith(
                                    color: colors.mutedForeground,
                                  ),
                                )
                              : FTappable(
                                  onPress: onOpenAttention,
                                  child: Text(
                                    attentionSeries.take(3).join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: typography.body.xs2.copyWith(
                                      color: colors.mutedForeground,
                                      decoration: TextDecoration.underline,
                                      decorationColor: colors.mutedForeground,
                                    ),
                                  ),
                                ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    // "Retry all" is a RECOVERY action over the failures,
                    // not the screen's primary goal. An outlined box said
                    // "primary"; the secondary variant says "this is how
                    // you fix the problem" without claiming the page.
                    variant: .secondary,
                    size: .sm,
                    onPress: onRetryAll,
                    child: Text('download.retry_all'.i18n),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Failed-download banner: how many items need attention, why, and the bulk
/// retry that clears them.
class DownloadAttentionBanner extends StatelessWidget {
  const DownloadAttentionBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onRetryAll,
    this.series = const [],
  });

  final String title;
  final String subtitle;
  final VoidCallback onRetryAll;

  /// The series names of the failed downloads.
  ///
  /// The banner is where the user learns that something went wrong, so it
  /// has to say WHAT — a count alone sends them hunting through the queue
  /// for the item that failed.
  final List<String> series;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    return FAlert(
      icon: Icon(
        // Failed work is an error state, so it takes the theme's own error
        // hue: the mock's amber has no light-theme contrast against white
        // text, and the theme's error ramp carries both directions.
        FLucideIcons.triangleAlert,
        size: 16,
        color: colors.error,
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.xs2.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          FButton(
            variant: .outline,
            size: .sm,
            onPress: onRetryAll,
            child: Text('download.retry_all'.i18n),
          ),
        ],
      ),
      // The breakdown of WHAT needs attention is diagnostic text, not
      // decoration: the muted foreground left it dim enough to read as
      // secondary. The full foreground keeps it legible while the title
      // above still owns the emphasis.
      //
      // The series that failed are named ON THE BANNER, under the count.
      // Without them the banner says "3 failed links" and the user has to
      // find them; with them the answer is where the question was asked.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.xs2.copyWith(color: colors.foreground),
          ),
          if (series.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              series.take(3).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.xs2.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 44px hit box for the icon buttons on these screens — the mobile touch
/// floor. The icon itself stays centered inside the box, so the control looks
/// exactly as the mock draws it while the tap target meets the minimum.
///
/// The constraint belongs on [FButtonStyle.iconContentStyle], NOT on
/// [FButtonStyle.contentStyle]: `FButton.icon` reads the ICON content style
/// and never the text one, so a delta on `contentStyle` was silently
/// dropped and every icon button rendered at forui's 32px `size: .sm` box.
final kDownloadIconButtonStyle = FButtonStyleDelta.delta(
  iconContentStyle: FButtonIconContentStyleDelta.delta(
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
  ),
);

/// The tile a download shows when it has no cover art of its own.
///
/// The backend's download row carries NO cover field (the Go entity stores
/// url / watchUrl / detailUrl / package / key / title / mediaType / category
/// / status / savePath / date / priority — and no image), so a saved series
/// has nothing to draw. Until the backend carries a cover, this placeholder
/// has to look DELIBERATE: a plain grey box with a letter reads as a broken
/// image, and a row of them reads as a page that failed to load.
///
/// The tile is therefore drawn as a poster-shaped gradient plate with the
/// series' initial, sized and weighted like the reference page's cover art.
/// When the backend does supply a cover, the row's [ImageWidget] draws it
/// instead and this never appears.
class DownloadCoverPlaceholder extends StatelessWidget {
  const DownloadCoverPlaceholder({
    super.key,
    required this.width,
    required this.height,
    required this.title,
  });

  final double width;
  final double height;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // The plate is a hair darker than the card it sits on, so it reads as
    // artwork rather than as a hole in the row.
    final base = colors.secondary;
    final initial = title.isEmpty ? '?' : title.characters.first.toUpperCase();
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colors.border),
        // A soft top-left to bottom-right falloff gives the plate the same
        // depth as a lit poster. The two stops are the surface and a
        // slightly lifted version of it, so no new hue is introduced.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.alphaBlend(colors.primary.withAlpha(26), base), base],
        ),
      ),
      child: Center(
        child: Text(
          initial,
          style: context.theme.typography.body.xs.copyWith(
            color: colors.mutedForeground,
            fontWeight: FontWeight.bold,
            // The plate is small (44x64 in a slot card), so the initial is
            // set a touch larger than the surrounding body text to stay
            // legible at that size.
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
