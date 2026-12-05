import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/event_service.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/core/image_widget.dart';

/// A tiny extension icon followed by the source display text.
///
/// The icon resolves from the INSTALLED-extension snapshot the core pushes
/// ([MiruEventService.latestExtensionMeta]) — not the repo catalog, which
/// also lists extensions the user never installed. Falls back to text-only
/// when the package is unknown or carries no icon.
class DownloadSourceLine extends StatelessWidget {
  const DownloadSourceLine({
    super.key,
    required this.package,
    required this.display,
  });

  /// The primary extension package id; the icon shown is its installed icon.
  final String package;

  /// The display text — one extension name or `Name +N`.
  final String display;

  /// The installed extension with [package], or null when it is unknown.
  static proto.ExtensionMeta? _installedMeta(String package) {
    for (final meta in MiruEventService().latestExtensionMeta) {
      if (meta.package == package) return meta;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final icon = _installedMeta(package)?.icon;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null && icon.isNotEmpty) ...[
          ImageWidget(
            imageUrl: icon,
            width: 14,
            height: 14,
            borderRadius: 3,
            errChild: const SizedBox.shrink(),
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            display,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.xs2.copyWith(
              color: colors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}
