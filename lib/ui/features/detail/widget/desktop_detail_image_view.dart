import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_image_viewer.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/core/amination/animated_box.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';

class DetailImageView extends StatelessWidget {
  final Detail detail;
  final String coverUrl;
  final Widget? child;
  const DetailImageView({
    super.key,
    required this.detail,
    required this.coverUrl,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBox.nopadding(
      onTap: () => showDetailImage(context, coverUrl),
      child: Hero(
        tag: kDetailCoverHero,
        child: MiruCard(
          style: .delta(
            decoration: .boxDelta(borderRadius: BorderRadius.circular(10)),
          ),
          child:
              child ??
              ImageWidget.defaultErr(title: detail.title, imageUrl: coverUrl),
        ),
      ),
    );
  }
}
