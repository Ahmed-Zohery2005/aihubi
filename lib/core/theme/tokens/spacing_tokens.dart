/// 4-point spacing scale.
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

/// Fixed component sizes and layout breakpoints.
abstract final class Sizes {
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double logoTileSm = 36;
  static const double logoTileMd = 48;
  static const double logoTileLg = 64;
  static const double markSm = 28;
  static const double markLg = 40;
  static const double hairline = 1;
  static const double focusRing = 1.5;
  static const double progressHeight = 4;
  static const double labelBarHeight = 8;
  static const double composerMaxHeight = 160;
  static const double sidePanelWidth = 360;
  static const double contentMaxWidth = 1180;
  static const double userBubbleMaxWidth = 640;
  static const double modelCardWidth = 248;
  static const double rankColumn = 40;
  static const double rankColumnLarge = 56;
  static const double compareColumnWidth = 220;
  static const double compareLabelWidth = 120;
  static const double compareHeaderHeight = 72;
  static const double compareRowHeight = 48;
  static const double modelRailHeight = 148;
  static const double videoPreviewMaxHeight = 420;
  static const double imagePreviewHeight = 180;
  static const double sheetMaxWidth = 560;

  /// Width at which screens switch to the two-pane layout.
  static const double wideBreakpoint = 900;

  /// Width at which grids use two columns.
  static const double mediumBreakpoint = 600;
}

/// Durations for motion.
abstract final class Motion {
  static const fast = Duration(milliseconds: 140);
  static const medium = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 420);
}
