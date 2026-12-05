import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The unit WORDS a detail page's play CTA uses for one extension type.
///
/// A manga reads "Play Ch. {ep} / Resume Ch. {ep}"; anything else (bangumi,
/// fikushon, all) reads episodes. The keys live under `detail.` in the i18n
/// tables, so the terms are one lookup, not a switch sprinkled through the
/// widgets.
class DetailUnitTerms {
  const DetailUnitTerms({required this.play, required this.resume});

  /// `Play Ch. {ep}` / `Play Ep. {ep}` — the key already carries its slot.
  final String play;

  /// `Resume Ch. {ep}` / `Resume Ep. {ep}`.
  final String resume;

  static DetailUnitTerms forType(ExtensionType type) => type == ExtensionType.manga
      ? DetailUnitTerms(
          play: 'detail.play_chapter'.i18n,
          resume: 'detail.resume_chapter'.i18n,
        )
      : DetailUnitTerms(
          play: 'detail.play_episode'.i18n,
          resume: 'detail.resume_episode'.i18n,
        );
}

/// Whether [type] plays a TIME-based medium (episodes measured in minutes) —
/// a manga records its position in PAGES, so progress badges and resume
/// labels differ.
bool isVideoExtension(ExtensionType type) => type != ExtensionType.manga;
