import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Reusable, presentational search bar for the desktop search surface.
///
/// It is intentionally decoupled from any provider: callers pass the current
/// [query] and the callbacks. Depending on the mode it renders either:
///  * the **global** filter row (type tabs + pinned-scope toggle), or
///  * the bare field (single-extension mode; the panel names the source).
///
/// Escape is two-stage while this bar is on screen: it clears the query first,
/// and only closes the surrounding overlay once the field is already empty.
class GlobalSearchBar extends HookWidget {
  const GlobalSearchBar({
    super.key,
    required this.controller,
    required this.query,
    required this.onQuerySubmitted,
    this.selectedType,
    this.onSelectedTypeChanged,
    this.pinnedScope = false,
    this.onPinnedScopeChanged,
    this.extensionContext,
    this.autofocus = false,
    this.hint,
    this.focusNode,
    this.pinnedCount,
  });

  /// Owned by the surrounding overlay so its Escape handler can read/clear it
  /// (two-stage Esc). The bar never calls [TextEditingController.dispose].
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onQuerySubmitted;
  final ExtensionType? selectedType;
  final ValueChanged<ExtensionType?>? onSelectedTypeChanged;
  final bool pinnedScope;
  final ValueChanged<bool>? onPinnedScopeChanged;
  final ExtensionMeta? extensionContext;
  final bool autofocus;

  /// Pinned sources available to the pinned-only switch.
  final int? pinnedCount;

  /// Owned by the overlay when given, so it can focus the field itself.
  final FocusNode? focusNode;

  /// Placeholder naming the scope ("Search in X" / "Search all sources").
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final ownNode = useFocusNode();
    final focusNode = this.focusNode ?? ownNode;
    final hasText = useValueListenable(controller).text.isNotEmpty;

    // Keep the field in sync when the query changes from outside (e.g. arriving
    // on the single page with a preset query, or a deep link).
    useEffect(() {
      if (controller.text != query) controller.text = query;
      return null;
    }, [query]);

    final isSingle = extensionContext != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Global mode: type tabs + pinned scope over the field. Single
        // mode has no row here — the panel's scope tabs name the source.
        if (!isSingle) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: _TypeFilterRow(
              selectedType: selectedType,
              onSelectedTypeChanged: onSelectedTypeChanged,
              pinnedScope: pinnedScope,
              onPinnedScopeChanged: onPinnedScopeChanged,
              pinnedCount: pinnedCount,
            ),
          ),
          Container(height: 1, color: context.theme.colors.border),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                FLucideIcons.search,
                size: 20,
                color: context.theme.colors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FTextField(
                  autofocus: autofocus,
                  focusNode: focusNode,
                  control: FTextFieldControl.managed(controller: controller),
                  hint: hint ?? 'extension.search_across_extensions'.i18n,
                  onSubmit: onQuerySubmitted,
                  suffixBuilder: (context, style, states) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        if (hasText)
                          FButton.icon(
                            variant: FButtonVariant.ghost,
                            onPress: () => controller.clear(),
                            child: Icon(FLucideIcons.x, size: 16),
                          ),
                        // The panel is already open, so the open shortcut
                        // is noise here; Enter is the next action in both
                        // modes.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: context.theme.colors.border,
                            ),
                            borderRadius: BorderRadius.circular(4),
                            color: context.theme.colors.secondary,
                          ),
                          child: Text(
                            'Enter ↵',
                            style: context.theme.typography.body.xs.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: context.theme.colors.mutedForeground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Global mode: media type as forui toggle buttons (one at a time; All
/// clears) and the pinned-only switch with its count.
class _TypeFilterRow extends StatelessWidget {
  const _TypeFilterRow({
    required this.selectedType,
    required this.onSelectedTypeChanged,
    required this.pinnedScope,
    required this.onPinnedScopeChanged,
    required this.pinnedCount,
  });

  final ExtensionType? selectedType;
  final ValueChanged<ExtensionType?>? onSelectedTypeChanged;
  final bool pinnedScope;
  final ValueChanged<bool>? onPinnedScopeChanged;
  final int? pinnedCount;

  @override
  Widget build(BuildContext context) {
    final current = selectedType ?? ExtensionType.all;
    final types = [
      (ExtensionType.all, 'common.all', FLucideIcons.layers),
      (ExtensionType.bangumi, 'media.bangumi', FLucideIcons.play),
      (ExtensionType.manga, 'media.manga', FLucideIcons.bookOpen),
      (ExtensionType.fikushon, 'media.novel', FLucideIcons.bookMarked),
    ];
    final pinnedLabel = pinnedCount == null
        ? 'search.pinned_only'.i18n
        : '${'search.pinned_only'.i18n} · $pinnedCount';
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (type, key, icon) in types)
                FilterToggleButton(
                  label: key.i18n,
                  icon: icon,
                  selected: current == type,
                  onPress: () => onSelectedTypeChanged?.call(type),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Label beside a bare switch: FSwitch's own label is an FLabel
        // whose horizontal layout takes no intrinsic width, so in a Row it
        // collapsed to one glyph per line. The text still toggles it.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPinnedScopeChanged == null
              ? null
              : () => onPinnedScopeChanged!(!pinnedScope),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: ExcludeSemantics(
              child: Text(
                pinnedLabel,
                style: context.theme.typography.body.sm.copyWith(
                  color: context.theme.colors.mutedForeground,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        FSwitch(
          value: pinnedScope,
          onChange: onPinnedScopeChanged,
          semanticsLabel: pinnedLabel,
        ),
      ],
    );
  }
}
