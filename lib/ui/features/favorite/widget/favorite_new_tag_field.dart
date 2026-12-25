import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Inline "New tag": creates on submit, reports a taken name in place.
class FavoriteNewTagField extends HookConsumerWidget {
  const FavoriteNewTagField({
    super.key,
    required this.onDone,
    this.onCreated,
    this.autofocus = true,
  });

  final VoidCallback onDone;
  final ValueChanged<String>? onCreated;

  /// On in the popover (it exists to type a name); off in the tags dialog,
  /// where the checkboxes come first.
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = useTextEditingController();
    final error = useState<String?>(null);
    Future<void> create() async {
      final name = text.text.trim();
      final result = await ref
          .read(favoritePageProvider.notifier)
          .createFavoriteGroup(name);
      switch (result) {
        case FavoriteGroupCreate.created:
          onCreated?.call(name);
          text.clear();
          error.value = null;
          onDone();
        case FavoriteGroupCreate.exists:
          error.value = 'favorite.name_exists'.i18n;
        case FavoriteGroupCreate.failed:
          error.value = 'favorite.add_group_failed'.i18n;
        case FavoriteGroupCreate.empty:
          break;
      }
    }

    return FTextField(
      autofocus: autofocus,
      size: .sm,
      hint: autofocus ? 'favorite.new_tag_hint'.i18n : 'favorite.new_tag'.i18n,
      prefixBuilder: autofocus
          ? null
          : (context, style, variants) => Padding(
              padding: const EdgeInsetsDirectional.only(start: 10),
              child: Icon(
                FLucideIcons.plus,
                size: 14,
                color: context.theme.colors.mutedForeground,
              ),
            ),
      control: .managed(controller: text, onChange: (_) => error.value = null),
      error: switch (error.value) {
        final e? => Text(e),
        null => null,
      },
      onSubmit: (_) => create(),
      suffixBuilder: (context, style, variants) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: FButton.icon(
          variant: .ghost,
          size: .xs,
          onPress: create,
          child: const Icon(FLucideIcons.cornerDownLeft),
        ),
      ),
    );
  }
}
