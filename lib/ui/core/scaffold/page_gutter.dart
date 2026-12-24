/// Mobile page side padding. Equals forui's page padding, which
/// [MiruScaffold] adds unless `childPad: false`: a page that opts out pads
/// with this, one that doesn't adds nothing.
///
/// Exceptions: global search results (kSearchGutter), and full-bleed readers,
/// web view and code.
const double kPageGutter = 12;

/// Where a back button's box starts: its glyph has air of its own, so the box
/// hangs 8 into the gutter.
const double kPageBackGutter = kPageGutter - 8;
