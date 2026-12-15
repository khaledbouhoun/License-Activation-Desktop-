import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';

/// 4-point spacing scale.
abstract final class Space {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;

  /// Horizontal padding of every page.
  static const double page = 28;
}

/// Corner radii, smaller for small things: controls < panels < dialogs.
abstract final class Radii {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
}

/// Durations and curves of the few animations the app uses.
abstract final class Motion {
  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 180);
  static const slow = Duration(milliseconds: 260);
  static const curve = Curves.easeOutCubic;
}

/// Fixed sizes of controls, so buttons, inputs and selects line up.
abstract final class Sizes {
  static const double control = 34;
  static const double controlSmall = 28;
  static const double iconButton = 30;
  static const double tableRow = 52;
  static const double titleBar = 36;
  static const double sidebar = 232;
  static const double sidebarCollapsed = 60;
}

/// Font families. Segoe UI Variable is the Windows 11 system face and falls
/// back to Segoe UI on Windows 10: native, very legible at small sizes, and
/// no font has to be downloaded at run time. Licence keys and commands are
/// real code values, so they use Cascadia Mono (Consolas on older systems).
abstract final class Fonts {
  static const text = 'Segoe UI Variable Text';
  static const display = 'Segoe UI Variable Display';
  static const mono = 'Cascadia Mono';
  static const fallback = ['Segoe UI', 'Arial'];
  static const monoFallback = ['Consolas', 'Courier New', 'monospace'];
  static const tabular = [FontFeature.tabularFigures()];
}

/// The type scale. Use through `context.text` so colours follow the theme.
class AppTypography {
  const AppTypography(this.c);
  final AppColors c;

  TextStyle _t(double size, FontWeight w, Color color, {double height = 1.4, double spacing = 0, String? family}) =>
      TextStyle(
        fontFamily: family ?? Fonts.text,
        fontFamilyFallback: Fonts.fallback,
        fontSize: size,
        fontWeight: w,
        color: color,
        height: height,
        letterSpacing: spacing,
      );

  /// Login heading.
  TextStyle get display => _t(26, FontWeight.w600, c.textPrimary, height: 1.2, spacing: -0.4, family: Fonts.display);

  /// Title of a page.
  TextStyle get pageTitle => _t(21, FontWeight.w600, c.textPrimary, height: 1.25, spacing: -0.2, family: Fonts.display);

  /// Title of a panel, dialog or section.
  TextStyle get sectionTitle => _t(14.5, FontWeight.w600, c.textPrimary, height: 1.3);

  TextStyle get body => _t(13.5, FontWeight.w400, c.textPrimary);
  TextStyle get bodyStrong => _t(13.5, FontWeight.w500, c.textPrimary);
  TextStyle get bodySecondary => _t(13.5, FontWeight.w400, c.textSecondary);

  /// Form labels, table headers, buttons.
  TextStyle get label => _t(12.5, FontWeight.w500, c.textSecondary, height: 1.3);

  TextStyle get caption => _t(12, FontWeight.w400, c.textTertiary, height: 1.35);

  /// Large numbers on the dashboard.
  TextStyle get stat => _t(
    26,
    FontWeight.w600,
    c.textPrimary,
    height: 1.1,
    spacing: -0.5,
    family: Fonts.display,
  ).copyWith(fontFeatures: Fonts.tabular);

  /// Numbers inside tables and badges.
  TextStyle get numeric => body.copyWith(fontFeatures: Fonts.tabular);

  /// Licence keys, tunnel ids, commands.
  TextStyle get mono => TextStyle(
    fontFamily: Fonts.mono,
    fontFamilyFallback: Fonts.monoFallback,
    fontSize: 13,
    height: 1.45,
    color: c.textPrimary,
    letterSpacing: 0.2,
  );
}

extension AppTypographyContext on BuildContext {
  AppTypography get text => AppTypography(colors);
}
