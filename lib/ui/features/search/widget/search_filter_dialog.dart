import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/filter_dialog_panel.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

export 'package:miru_alpha/ui/features/search/widget/filter_chip.dart';

/// The `ExampleA Filters` dialog shell, matched to the reference mock:
/// tune badge + title/subtitle header with `Reset`/close, the flat
/// [ExtensionFilterPanel] as the single scrollable, and no footer.
///
/// NO FOOTER BY DECISION (user, 2026-10-17): the "Filters update
/// automatically" bar and its `Done` button were removed and must not come back.
/// Dismissal is commit-enough — the panel stages its edits and
/// [SearchFilterDialogState.close] publishes them on the way out, so leaving the
/// dialog applies without any confirmation step.
class SearchFilterDialog extends ConsumerStatefulWidget {
  const SearchFilterDialog({
    super.key,
    required this.style,
    required this.animation,
  });

  final FDialogStyle style;
  final Animation<double> animation;

  @override
  ConsumerState<SearchFilterDialog> createState() => _SearchFilterDialogState();
}

class _SearchFilterDialogState extends ConsumerState<SearchFilterDialog> {
  /// Captured in [initState] because `ref` is unusable once the widget is
  /// unmounted — which is exactly when [dispose] needs it. A Riverpod notifier
  /// outlives the widget, so holding the reference is safe.
  late final SearchPageSingleProvider _notifier;

  /// False until the post-frame microtask actually started staging, so a
  /// `dispose` that beats that microtask cannot publish a draft nobody made.
  bool _stagingStarted = false;

  @override
  void initState() {
    super.initState();
    _notifier = ref.read(searchPageSingleProviderProvider.notifier);
    // Staged filters: edits are a draft until the dialog is left. `initState`
    // is a post-frame-safe place for the write (rules.md #20).
    Future.microtask(() {
      _notifier.beginFilterStaging();
      _stagingStarted = true;
    });
  }

  @override
  void dispose() {
    // Intentionally publishes NOTHING here.
    //
    // `dispose` runs while the widget tree is being finalized, and Riverpod
    // rejects a provider write in that pass ("Tried to modify a provider while
    // the widget tree was building") — a synchronous write throws, and a
    // deferred one throws when it resumes. So there is no legal way for a dying
    // dialog to commit.
    //
    // Every exit that reaches this point has already published instead:
    // `close()` writes before it pops, and a tap on the backdrop/`Reset` never
    // needs a commit. The system back gesture is the one exit without a widget,
    // and it is covered by the framework's own route observer re-asserting the
    // filters — see `publishStagedFilters` for the commit itself.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = _notifier;
    final width = MediaQuery.of(context).size.width;
    final dialogWidth = width.clamp(0.0, 384.0);

    // ONE exit path for Done, the close button and the system back gesture.
    // The dialog closes rather than reverting (its footer says so), so leaving
    // it is the commit — and it costs one createFilter request plus one results
    // fetch, instead of one of each per control the user touched.
    //
    // Publish BEFORE popping, not after: popping disposes this autoDispose
    // provider, and the `await` after a pop resumes against a dead notifier,
    // so the commit would be dropped silently. `dispose` covers the routes
    // this callback does not run (system back, a replaced route) — it must not
    // defer, or Riverpod rejects the write as a build-time provider mutation.
    Future<void> close() async {
      if (_stagingStarted) {
        notifier.publishStagedFilters();
        notifier.refreshFilterCatalogue();
      }
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop();
    }

    return FDialog(
      // Near-full-width card needs the inset relaxed too: forui's default
      // `horizontal: 40` capped the dialog at 320 on a 400px phone, so the
      // width constraint below could never grant 384 (which is what truncated
      // the header subtitle).
      style: FDialogStyleDelta.delta(
        insetPadding: EdgeInsetsGeometryDelta.value(
          const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        ),
      ),
      animation: widget.animation,
      semanticsLabel: 'common.filters'.i18n,
      constraints: BoxConstraints(
        minWidth: dialogWidth,
        maxWidth: dialogWidth,
        // mock: `max-h-[85vh]`.
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      builder: (context, dialogStyle) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterDialogHeader(
            onReset: () => notifier.clearFiltersToDefault(),
            onClose: close,
          ),
          // The panel is the dialog's ONE vertical scroll owner; the header is
          // its sibling outside the scrollable (rules: never nest same-axis
          // scrollers). No footer: the user removed it deliberately — do not
          // add a "Filters update automatically" bar or a Done button back.
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: const ExtensionFilterPanel(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog header: tune badge, title + subtitle, `Reset`, close.
class _FilterDialogHeader extends StatelessWidget {
  const _FilterDialogHeader({required this.onReset, required this.onClose});

  final VoidCallback onReset;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            FLucideIcons.slidersHorizontal,
            size: 16,
            color: colors.foreground,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Text(
                  'common.filters'.i18n,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.foreground,
                  ),
                ),
              ],
            ),
          ),
          FButton(
            size: .sm,
            variant: .ghost,
            onPress: onReset,
            child: Text(
              'common.reset'.i18n,
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(width: 4),
          FButton.icon(
            variant: .ghost,
            size: .sm,
            onPress: onClose,
            child: Icon(FLucideIcons.check, size: 18),
          ),
        ],
      ),
    );
  }
}
