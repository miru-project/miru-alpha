import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Opens the download sheet for [target] and returns the task id the backend
/// queued, or null when the user dismissed it.
///
/// The only entry point: the sheet's state lives in
/// `DownloadSheetController`, so re-opening it for the same target shows the
/// mirror and ladder it already resolved instead of re-running
/// `watch()`/`mirror()`.
Future<int?> showDownloadSheet({
  required BuildContext context,
  required DownloadTarget target,
}) {
  // desktop: same flow as a dialog
  if (!DeviceUtil.isMobileLayout(context)) {
    return showFDialog<int>(
      context: context,
      builder: (context, _, animation) => FDialog(
        animation: animation,
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 440),
        builder: (_, _) => DownloadSheet(target: target, dialog: true),
      ),
    );
  }
  return showFSheet<int>(
    context: context,
    side: .btt,
    // The sheet stacks a source chip, a tile list, the remember switch and the
    // CTA; forui's default 9/16 cap clips the last of those on a phone.
    mainAxisMaxRatio: 0.92,
    builder: (context) => DownloadSheet(target: target),
  );
}

/// The sheet body: a projection of [DownloadSheetController] onto the screen.
///
/// Only the remember switch is widget state. The mirror, the ladder and the
/// selection all come from the notifier, so there is no second copy to drift.
///
/// QUALITY-FIRST: the ladder is the primary list and the mirror is a chip that
/// opens an inline popover. Changing source never replaces the body, so the user
/// keeps their place. When the extension offers a single source, or the stream
/// has no ladder, the corresponding control is ABSENT instead of inert.
class DownloadSheet extends HookConsumerWidget {
  const DownloadSheet({super.key, required this.target, this.dialog = false});

  final DownloadTarget target;

  /// Dialog chrome: no grabber / close glyph, Cancel beside the CTA.
  final bool dialog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final provider = downloadSheetControllerProvider(target);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    // One request per sheet. Deferred past the frame: `start()` writes provider
    // state, and a write from inside the build phase throws
    // "Tried to modify a provider while the widget tree was building".
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) controller.start();
      });
      return null;
    }, const []);

    final remembering = useState(
      (MiruSettings.getSetting<String>(SettingKey.downloadQuality) ?? '')
          .isNotEmpty,
    );

    // A page chapter (manga/novel) has no stream url; its downloadability is
    // the resolved page list itself.
    final isPageDownload = state.pages.isNotEmpty;
    final canConfirm =
        (isPageDownload || state.downloadUrl != null) &&
        !state.loading &&
        state.error == null;
    // With a ladder the CTA names the rung; without one it names the format, so
    // the button never degrades to a bare "Download" that says nothing about
    // what is about to be queued.
    final format = state.stream?.type.toUpperCase() ?? '';
    // The size rides the CTA: it is the last place a user can be warned about a
    // 4 GB file before it is queued. An estimated figure keeps its "~".
    final size = formatBytes(
      state.estimatedBytes,
      approximate: state.probeEstimated,
    );
    final cta = state.loading
        ? 'download.probing'.i18n
        : isPageDownload
        ? 'download.cta_pages'.i18n.fill({'count': '${state.pages.length}'})
        : switch (state.choice) {
            final choice? when size != '—' => 'download.cta_sized'.i18n.fill({
              'quality': choice.label,
              'size': size,
            }),
            final choice? => 'download.cta_resolution'.i18n.fill({
              'quality': choice.label,
            }),
            _ when format.isEmpty => 'download.cta_plain'.i18n,
            _ when size != '—' => 'download.cta_format_sized'.i18n.fill({
              'format': format,
              'size': size,
            }),
            _ => 'download.cta_format'.i18n.fill({'format': format}),
          };

    // On the source page the row tap IS the action; a disabled Download button
    // beside a list that advances by itself is a dead control the user will
    // try to press.
    final confirm = state.step == DownloadSheetStep.mirror
        ? null
        : FButton(
            mainAxisSize: dialog ? .min : .max,
            // No url yet (still resolving, or the extension returned nothing)
            // means there is nothing to queue. A held network policy returns -1
            // (nothing queued): keep the sheet open so the toast explains why.
            onPress: !canConfirm
                ? null
                : () async {
                    final taskId = await controller.download();
                    if (taskId >= 0 && context.mounted) {
                      Navigator.of(context).pop(taskId);
                    }
                  },
            child: Text(cta, maxLines: 1, overflow: TextOverflow.ellipsis),
          );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!dialog) ...[const _Grabber(), const SizedBox(height: 4)],
        _Header(
          title: target.title,
          state: state,
          onClose: dialog ? null : () => Navigator.of(context).pop(),
          onResolve: controller.resolve,
        ),
        const SizedBox(height: 12),
        if (state.error != null)
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'download.sheet_failed'.i18n,
                textAlign: TextAlign.center,
                style: theme.typography.body.sm.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
          )
        // Entry page of a multi-source episode: the sources are the
        // content, because no ladder exists until one resolves.
        else if (state.step == DownloadSheetStep.mirror)
          Flexible(
            child: _SourceList(
              sources: state.sources,
              groups: state.groups,
              onPick: (source) => controller.resolve(source.mirrorUrl),
            ),
          )
        else if (state.choosesResolution)
          Flexible(
            child: _Ladder(
              options: state.ladder!,
              selected: state.choice?.label,
              onSelect: controller.select,
              estimated: state.probeEstimated,
            ),
          )
        // the CTA only says "checking"; a dialog has room to show it
        else if (dialog && state.loading)
          const SizedBox(height: 96, child: Center(child: FCircularProgress())),
        SizedBox(height: dialog ? 16 : 8),
        // Nothing to remember when the source has one file: hiding the
        // switch beats showing a control whose value can never apply.
        if (state.choosesResolution) ...[
          FSwitch(
            value: remembering.value,
            label: Text('download.remember_quality'.i18n),
            // The description names the quality that would be remembered,
            // so it reads as a promise about THIS download rather than a
            // placeholder — and it is absent while nothing is chosen.
            description: state.choice == null
                ? null
                : Text(
                    'download.remember_quality_desc'.i18n.fill({
                      'quality': state.choice!.label,
                    }),
                    style: theme.typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
            onChange: (value) {
              remembering.value = value;
              controller.rememberQuality(value);
            },
          ),
          SizedBox(height: dialog ? 16 : 12),
        ],
        if (dialog)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 8,
            children: [
              FButton(
                variant: .outline,
                mainAxisSize: .min,
                onPress: () => Navigator.of(context).pop(),
                child: Text('common.cancel'.i18n),
              ),
              if (confirm != null) Flexible(child: confirm),
            ],
          )
        else
          ?confirm,
      ],
    );
    if (dialog) {
      return Padding(padding: const EdgeInsets.all(16), child: content);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        border: Border(
          top: BorderSide(color: colors.border),
          left: BorderSide(color: colors.border),
          right: BorderSide(color: colors.border),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: content,
        ),
      ),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return SizedBox(
      height: 32,
      child: Center(
        child: Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: colors.mutedForeground,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.state,
    required this.onClose,
    required this.onResolve,
  });

  final String title;
  final DownloadSheetState state;

  /// Null hides the close glyph (dialog: Cancel closes).
  final VoidCallback? onClose;
  final ValueChanged<String> onResolve;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final active = state.active;
    // The subtitle states what the user can do here, and never numbers steps
    // the flow does not have.
    final subtitle = switch (state.step) {
      DownloadSheetStep.mirror => 'download.choose_source'.i18n.fill({
        'count': '${state.sources.length}',
      }),
      DownloadSheetStep.resolution =>
        state.choosesResolution
            ? 'download.one_quality'.i18n.fill({
                'count': '${state.ladder?.length ?? 0}',
              })
            // No ladder: say nothing. A line explaining that there is nothing to
            // choose from is noise on a sheet whose job is to download.
            : '',
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.lg.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              // An empty subtitle collapses entirely: a blank 2px gap plus an
              // empty text line would push the source chip down for nothing.
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.xs.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              if (active != null) ...[
                const SizedBox(height: 8),
                // The chip shows the mirror in use and opens an inline popover
                // of the others — the body is never replaced, so switching a
                // source costs no navigation.
                _SourceChooser(
                  label: active.name,
                  sources: state.sources,
                  active: active,
                  onPick: (source) {
                    if (source.mirrorUrl != active.mirrorUrl) {
                      onResolve(source.mirrorUrl);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        if (onClose != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FTappable(
              onPress: onClose,
              semanticsLabel: 'common.cancel'.i18n,
              child: SizedBox(
                // 48dp target around an 18px glyph: the top-right corner is the
                // hardest place on a phone to hit.
                width: 48,
                height: 48,
                child: Icon(
                  FLucideIcons.x,
                  size: 18,
                  color: colors.mutedForeground,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The mirror in use, and the way to change it.
///
/// A 36dp pill reading `Source · <name>` with a chevron; tapping opens a
/// popover, not a page. The chevron is present whenever there is more than one
/// source, because a value the user can change must look changeable.
class _SourceChooser extends HookWidget {
  const _SourceChooser({
    required this.label,
    required this.sources,
    required this.active,
    required this.onPick,
  });

  final String label;
  final List<DownloadSource> sources;
  final DownloadSource? active;
  final ValueChanged<DownloadSource> onPick;

  @override
  Widget build(BuildContext context) {
    // forui's own hook: it wires the TickerProvider and disposal.
    final controller = useFPopoverController();
    final theme = context.theme;
    final colors = theme.colors;

    final pill = Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'download.source_label'.i18n,
            style: theme.typography.body.xs.copyWith(
              color: colors.mutedForeground,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.body.xs.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (sources.length > 1) ...[
            const SizedBox(width: 4),
            Icon(
              FLucideIcons.chevronDown,
              size: 13,
              color: colors.mutedForeground,
            ),
          ],
        ],
      ),
    );

    // A single source is a fact, not a control.
    if (sources.length < 2) {
      return Align(alignment: Alignment.centerLeft, child: pill);
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: FPopover(
        control: FPopoverControl.managed(controller: controller),
        onTapHide: controller.hide,
        popoverBuilder: (context, _) => _SourceMenu(
          sources: sources,
          active: active,
          onPick: (source) {
            controller.hide();
            onPick(source);
          },
        ),
        child: pill,
      ),
    );
  }
}

/// The mirror list behind the chip: a popover the height of its content.
class _SourceMenu extends StatelessWidget {
  const _SourceMenu({
    required this.sources,
    required this.active,
    required this.onPick,
  });

  final List<DownloadSource> sources;
  final DownloadSource? active;
  final ValueChanged<DownloadSource> onPick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: FItemGroup(
        maxHeight: 280,
        children: [
          for (final source in sources)
            FItem(
              title: Text(source.name),
              selected: source.mirrorUrl == active?.mirrorUrl,
              onPress: () => onPick(source),
            ),
        ],
      ),
    );
  }
}

/// The sources as a list, for the one page where they are the content.
class _SourceList extends StatelessWidget {
  const _SourceList({
    required this.sources,
    required this.groups,
    required this.onPick,
  });

  final List<DownloadSource> sources;
  final int groups;
  final ValueChanged<DownloadSource> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FSelectTileGroup<int>(
      // Radio semantics: picking a source is one choice that resolves at once,
      // so the rows must not look like a multi-select list.
      control: FMultiValueControl.managedRadio(
        onChange: (picked) {
          if (picked.isEmpty) return;
          onPick(sources[picked.first]);
        },
      ),
      maxHeight: 320,
      label: Text(
        'watch.tab_mirror'.i18n,
        style: theme.typography.body.sm.copyWith(
          color: colors.mutedForeground,
          fontWeight: FontWeight.w600,
        ),
      ),
      children: [
        for (var i = 0; i < sources.length; i++)
          FSelectTile<int>(
            value: i,
            title: Text(sources[i].name),
            // The group title only discriminates when the extension returned
            // several groups; with one, every row would repeat the same word.
            subtitle: sources[i].groupTitle == sources[i].name || groups < 2
                ? null
                : Text(sources[i].groupTitle),
            // No radio mark here: the tap advances the sheet, so a trailing
            // chevron describes the actual behaviour.
            suffix: Icon(
              FLucideIcons.chevronRight,
              size: 14,
              color: colors.mutedForeground,
            ),
          ),
      ],
    );
  }
}

/// The quality ladder: one row per rung, the label leading and the codec as the
/// only secondary fact (a codec repeated on every row is noise).
class _Ladder extends StatelessWidget {
  const _Ladder({
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.estimated,
  });

  final List<ResolutionOption> options;
  final String? selected;
  final ValueChanged<String> onSelect;

  /// Sizes came from a bitrate, so they must read as approximations.
  final bool estimated;

  /// The secondary line: the codec when it discriminates, otherwise nothing.
  /// The size is drawn in the trailing slot instead, so this never competes for
  /// the row's width.
  Widget? _metaLine(ResolutionOption option, bool showCodec) {
    if (!showCodec || option.codec.isEmpty) return null;
    return Text(option.codec);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    // One repeated codec across every rung says nothing; two different ones do.
    final codecs = {for (final o in options) o.codec}..remove('');
    final showCodec = codecs.length > 1;
    return FSelectTileGroup<String>(
      control: FMultiValueControl.managedRadio(
        initial: selected,
        onChange: (picked) {
          if (picked.isEmpty) return;
          onSelect(picked.first);
        },
      ),
      maxHeight: 320,
      label: Text(
        'watch.tab_resolution'.i18n,
        style: theme.typography.body.sm.copyWith(
          color: colors.mutedForeground,
          fontWeight: FontWeight.w600,
        ),
      ),
      children: [
        for (final option in options)
          FSelectTile<String>(
            value: option.label,
            title: Text(
              option.label,
              style: theme.typography.body.md.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            subtitle: _metaLine(option, showCodec),
            // The size is the number the decision actually turns on, so it also
            // rides the trailing slot — near-formatted so it can never push the
            // row wide.
            details: option.bytes <= 0
                ? null
                : Text(
                    formatBytes(option.bytes, approximate: estimated),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
      ],
    );
  }
}
