import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/detail_tag_chips.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/detail_description.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';

/// What the detail page opens over itself: all about the title.
class DetailSheets {
  const DetailSheets({
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  bool get _video => meta.type == ExtensionType.bangumi;

  Future<void> about(BuildContext context) => _show(
    context,
    title: detail.title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DetailDescription(detail: detail, full: true),
        DetailTagChips(
          detail: detail,
          meta: meta,
          detailPr: detailPr,
          tmdbFallback: _video,
          padding: const EdgeInsets.only(top: 16),
        ),
      ],
    ),
  );

  static Future<void> _show(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    context.theme.hapticFeedback.selectionClick();
    return showFSheet<void>(
      context: context,
      side: .btt,
      // Own height below; the default ratio would clip it.
      mainAxisMaxRatio: null,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.heightOf(context) * 0.88,
        ),
        child: HubSheetScaffold(
          title: title,
          subtitle: null,
          onClose: () => Navigator.of(context).pop(),
          child: child,
        ),
      ),
    );
  }
}
