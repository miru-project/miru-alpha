/// The downloads screens' shared absolute spacing tokens (the
/// absolute/relative split: geometry here, colour and type stay role tokens).
///
/// One page gutter so the library view, the series view and the hub cannot
/// drift apart again — the screens previously mixed 8px page padding with
/// card-internal 12px padding, and rows ended up ~20px from the screen edge
/// where the design puts them at 16.
const double kDownloadPageGutter = 12;

/// The full-bleed card contract: cards on the mobile downloads screens carry
/// NO horizontal padding of their own. Their rows pad vertically only, so a
/// row's content sits at the page gutter and every screen's titles share one
/// 16px column with the screen edge — the same inset the sections, chips and
/// search field align to. A row that genuinely needs to inset from the card
/// edge (an indented drawer, a nested list) states its own offset explicitly.
///
/// Vertical rhythm snaps to the 4/8/16/24/32 ladder; horizontal, to the page
/// gutter (16) or 4/8 for intra-row gaps.
