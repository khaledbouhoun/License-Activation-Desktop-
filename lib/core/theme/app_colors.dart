import 'package:flutter/material.dart';

/// Colour tokens of the app, one set for each brightness.
///
/// Read them with `context.colors` (see [AppColorsContext]); never hard-code a
/// colour in a widget. Graphite neutrals keep long tables calm, one cobalt
/// accent marks what can be acted on, and the four semantic colours are kept
/// for status only (active, expiring, expired, information).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brightness,
    required this.canvas,
    required this.sidebar,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.hover,
    required this.pressed,
    required this.selected,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textOnAccent,
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.infoSoft,
    required this.chartGrid,
    required this.shadow,
    required this.scrim,
    required this.tooltip,
    required this.tooltipText,
  });

  final Brightness brightness;

  /// Window background behind pages.
  final Color canvas;
  final Color sidebar;

  /// Panels, tables, dialogs.
  final Color surface;
  final Color surfaceRaised;

  /// Inputs, code blocks, table headers.
  final Color surfaceSunken;

  final Color hover;
  final Color pressed;
  final Color selected;
  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textOnAccent;

  final Color accent;
  final Color accentHover;
  final Color accentSoft;

  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color info;
  final Color infoSoft;

  final Color chartGrid;
  final Color shadow;
  final Color scrim;
  final Color tooltip;
  final Color tooltipText;

  bool get isDark => brightness == Brightness.dark;

  static const dark = AppColors(
    brightness: Brightness.dark,
    canvas: Color(0xFF14161B),
    sidebar: Color(0xFF111317),
    surface: Color(0xFF1A1D23),
    surfaceRaised: Color(0xFF20242B),
    surfaceSunken: Color(0xFF16191E),
    hover: Color(0xFF232730),
    pressed: Color(0xFF2A2F39),
    selected: Color(0xFF232A3D),
    border: Color(0xFF2A2E37),
    borderStrong: Color(0xFF3A3F4A),
    textPrimary: Color(0xFFE7E9EE),
    textSecondary: Color(0xFFA2A8B3),
    textTertiary: Color(0xFF6E7582),
    textOnAccent: Color(0xFFFFFFFF),
    accent: Color(0xFF6C8CFF),
    accentHover: Color(0xFF819CFF),
    accentSoft: Color(0x296C8CFF),
    success: Color(0xFF3CC38A),
    successSoft: Color(0x243CC38A),
    warning: Color(0xFFE9A945),
    warningSoft: Color(0x24E9A945),
    danger: Color(0xFFF06B73),
    dangerSoft: Color(0x24F06B73),
    info: Color(0xFF58A6E8),
    infoSoft: Color(0x2458A6E8),
    chartGrid: Color(0xFF262A33),
    shadow: Color(0x66000000),
    scrim: Color(0x99080A0D),
    tooltip: Color(0xFFE7E9EE),
    tooltipText: Color(0xFF14161B),
  );

  static const light = AppColors(
    brightness: Brightness.light,
    canvas: Color(0xFFF6F7F9),
    sidebar: Color(0xFFEFF1F4),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF7F8FA),
    hover: Color(0xFFF0F2F5),
    pressed: Color(0xFFE6E9EE),
    selected: Color(0xFFE8EDFF),
    border: Color(0xFFE3E6EB),
    borderStrong: Color(0xFFCDD2DA),
    textPrimary: Color(0xFF15181E),
    textSecondary: Color(0xFF575E6B),
    textTertiary: Color(0xFF8A919D),
    textOnAccent: Color(0xFFFFFFFF),
    accent: Color(0xFF3557E6),
    accentHover: Color(0xFF2A48C9),
    accentSoft: Color(0x1A3557E6),
    success: Color(0xFF16855A),
    successSoft: Color(0x1A16855A),
    warning: Color(0xFFB06A00),
    warningSoft: Color(0x1FB06A00),
    danger: Color(0xFFD23A47),
    dangerSoft: Color(0x1AD23A47),
    info: Color(0xFF1E74B8),
    infoSoft: Color(0x1A1E74B8),
    chartGrid: Color(0xFFEDEFF2),
    shadow: Color(0x1A15181E),
    scrim: Color(0x6615181E),
    tooltip: Color(0xFF15181E),
    tooltipText: Color(0xFFF6F7F9),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: l(canvas, other.canvas),
      sidebar: l(sidebar, other.sidebar),
      surface: l(surface, other.surface),
      surfaceRaised: l(surfaceRaised, other.surfaceRaised),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      hover: l(hover, other.hover),
      pressed: l(pressed, other.pressed),
      selected: l(selected, other.selected),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      textOnAccent: l(textOnAccent, other.textOnAccent),
      accent: l(accent, other.accent),
      accentHover: l(accentHover, other.accentHover),
      accentSoft: l(accentSoft, other.accentSoft),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      danger: l(danger, other.danger),
      dangerSoft: l(dangerSoft, other.dangerSoft),
      info: l(info, other.info),
      infoSoft: l(infoSoft, other.infoSoft),
      chartGrid: l(chartGrid, other.chartGrid),
      shadow: l(shadow, other.shadow),
      scrim: l(scrim, other.scrim),
      tooltip: l(tooltip, other.tooltip),
      tooltipText: l(tooltipText, other.tooltipText),
    );
  }

  Color toneColor(Tone tone) => switch (tone) {
    Tone.neutral => textSecondary,
    Tone.accent => accent,
    Tone.success => success,
    Tone.warning => warning,
    Tone.danger => danger,
    Tone.info => info,
  };

  Color toneSoft(Tone tone) => switch (tone) {
    Tone.neutral => hover,
    Tone.accent => accentSoft,
    Tone.success => successSoft,
    Tone.warning => warningSoft,
    Tone.danger => dangerSoft,
    Tone.info => infoSoft,
  };
}

/// Meaning of a colour, used by badges, alerts, notifications and charts.
enum Tone { neutral, accent, success, warning, danger, info }

extension AppColorsContext on BuildContext {
  /// The colour tokens of the current theme. Falls back to the dark set when a
  /// widget is shown outside the app theme (for example in a widget test).
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.dark;
}
