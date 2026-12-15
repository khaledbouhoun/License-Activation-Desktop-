import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';

/// Builds the Material theme from the tokens, so stock widgets (buttons,
/// inputs, menus, dialogs, checkboxes...) already look like the app.
abstract final class AppThemes {
  static final ThemeData dark = _build(AppColors.dark);
  static final ThemeData light = _build(AppColors.light);

  static ThemeData _build(AppColors c) {
    final t = AppTypography(c);
    final scheme = ColorScheme(
      brightness: c.brightness,
      primary: c.accent,
      onPrimary: c.textOnAccent,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.accent,
      secondary: c.accent,
      onSecondary: c.textOnAccent,
      error: c.danger,
      onError: c.textOnAccent,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.surfaceSunken,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceRaised,
      surfaceContainerHighest: c.surfaceRaised,
      outline: c.borderStrong,
      outlineVariant: c.border,
      shadow: c.shadow,
      scrim: c.scrim,
      inverseSurface: c.tooltip,
      onInverseSurface: c.tooltipText,
    );

    final controlShape = RoundedRectangleBorder(borderRadius: Radii.smAll);
    WidgetStateProperty<Color?> overlay(Color hover, Color pressed) => WidgetStateProperty.resolveWith((s) {
      if (s.contains(WidgetState.pressed)) return pressed;
      if (s.contains(WidgetState.hovered) || s.contains(WidgetState.focused)) return hover;
      return null;
    });

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(borderRadius: Radii.smAll, borderSide: BorderSide(color: color, width: width));

    return ThemeData(
      useMaterial3: true,
      brightness: c.brightness,
      colorScheme: scheme,
      extensions: [c],
      fontFamily: Fonts.text,
      fontFamilyFallback: Fonts.fallback,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.surface,
      splashFactory: NoSplash.splashFactory,
      hoverColor: c.hover,
      highlightColor: Colors.transparent,
      focusColor: c.accentSoft,
      dividerColor: c.border,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textTheme: TextTheme(
        displaySmall: t.display,
        headlineSmall: t.pageTitle,
        titleLarge: t.pageTitle,
        titleMedium: t.sectionTitle,
        titleSmall: t.bodyStrong,
        bodyLarge: t.body,
        bodyMedium: t.body,
        bodySmall: t.caption,
        labelLarge: t.bodyStrong,
        labelMedium: t.label,
        labelSmall: t.caption,
      ),
      iconTheme: IconThemeData(color: c.textSecondary, size: 18),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withValues(alpha: 0.28),
        selectionHandleColor: c.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceSunken,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 10),
        hintStyle: t.body.copyWith(color: c.textTertiary),
        labelStyle: t.body.copyWith(color: c.textSecondary),
        floatingLabelStyle: t.label.copyWith(color: c.accent),
        helperStyle: t.caption,
        errorStyle: t.caption.copyWith(color: c.danger),
        counterStyle: t.caption,
        prefixIconColor: c.textTertiary,
        suffixIconColor: c.textTertiary,
        prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 32),
        suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 32),
        border: inputBorder(c.border),
        enabledBorder: inputBorder(c.border),
        disabledBorder: inputBorder(c.border.withValues(alpha: 0.6)),
        focusedBorder: inputBorder(c.accent, 1.5),
        errorBorder: inputBorder(c.danger),
        focusedErrorBorder: inputBorder(c.danger, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, Sizes.control)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
          shape: WidgetStatePropertyAll(controlShape),
          textStyle: WidgetStatePropertyAll(t.bodyStrong),
          iconSize: const WidgetStatePropertyAll(16),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return c.accent.withValues(alpha: 0.4);
            if (s.contains(WidgetState.hovered)) return c.accentHover;
            return c.accent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textOnAccent.withValues(alpha: 0.7) : c.textOnAccent,
          ),
          overlayColor: overlay(Colors.white.withValues(alpha: 0.06), Colors.black.withValues(alpha: 0.10)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, Sizes.control)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
          shape: WidgetStatePropertyAll(controlShape),
          textStyle: WidgetStatePropertyAll(t.bodyStrong),
          iconSize: const WidgetStatePropertyAll(16),
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return c.accent.withValues(alpha: 0.4);
            if (s.contains(WidgetState.hovered)) return c.accentHover;
            return c.accent;
          }),
          foregroundColor: WidgetStatePropertyAll(c.textOnAccent),
          iconColor: WidgetStatePropertyAll(c.textOnAccent),
          overlayColor: overlay(Colors.white.withValues(alpha: 0.06), Colors.black.withValues(alpha: 0.10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, Sizes.control)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
          shape: WidgetStatePropertyAll(controlShape),
          textStyle: WidgetStatePropertyAll(t.bodyStrong),
          iconSize: const WidgetStatePropertyAll(16),
          backgroundColor: WidgetStatePropertyAll(c.surface),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textTertiary : c.textPrimary,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textTertiary : c.textSecondary,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(color: s.contains(WidgetState.hovered) ? c.borderStrong : c.border),
          ),
          overlayColor: overlay(c.hover, c.pressed),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, Sizes.control)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10)),
          shape: WidgetStatePropertyAll(controlShape),
          textStyle: WidgetStatePropertyAll(t.bodyStrong),
          iconSize: const WidgetStatePropertyAll(16),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textTertiary : c.textPrimary,
          ),
          iconColor: WidgetStatePropertyAll(c.textSecondary),
          overlayColor: overlay(c.hover, c.pressed),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(Sizes.iconButton, Sizes.iconButton)),
          fixedSize: const WidgetStatePropertyAll(Size(Sizes.iconButton, Sizes.iconButton)),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          iconSize: const WidgetStatePropertyAll(18),
          shape: WidgetStatePropertyAll(controlShape),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? c.textTertiary.withValues(alpha: 0.5)
                : s.contains(WidgetState.hovered)
                ? c.textPrimary
                : c.textSecondary,
          ),
          overlayColor: overlay(c.hover, c.pressed),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.xs)),
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(color: s.contains(WidgetState.selected) ? c.accent : c.borderStrong, width: 1.5),
        ),
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.accent : Colors.transparent),
        checkColor: WidgetStatePropertyAll(c.textOnAccent),
        overlayColor: WidgetStatePropertyAll(c.hover),
        splashRadius: 14,
        visualDensity: VisualDensity.compact,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return c.border;
          return s.contains(WidgetState.selected) ? c.success : c.borderStrong;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbIcon: const WidgetStatePropertyAll(null),
        overlayColor: WidgetStatePropertyAll(c.hover),
        splashRadius: 12,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shadowColor: c.shadow,
        barrierColor: c.scrim,
        shape: RoundedRectangleBorder(borderRadius: Radii.lgAll, side: BorderSide(color: c.border)),
        titleTextStyle: t.sectionTitle.copyWith(fontSize: 16),
        contentTextStyle: t.bodySecondary,
        insetPadding: const EdgeInsets.all(Space.x6),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: c.shadow,
        shape: RoundedRectangleBorder(borderRadius: Radii.mdAll, side: BorderSide(color: c.border)),
        textStyle: t.body,
        labelTextStyle: WidgetStatePropertyAll(t.body),
        menuPadding: const EdgeInsets.symmetric(vertical: Space.x1),
        position: PopupMenuPosition.under,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(c.surfaceRaised),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: Radii.mdAll, side: BorderSide(color: c.border))),
          elevation: const WidgetStatePropertyAll(12),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        textStyle: t.caption.copyWith(color: c.tooltipText, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 5),
        decoration: BoxDecoration(color: c.tooltip, borderRadius: BorderRadius.circular(Radii.xs)),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(3),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.hovered) || s.contains(WidgetState.dragged) ? c.textTertiary : c.borderStrong,
        ),
        crossAxisMargin: 2,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.accentSoft,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.accentSoft,
        disabledColor: c.surface,
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: Radii.smAll),
        labelStyle: t.bodyStrong.copyWith(color: c.textSecondary),
        secondaryLabelStyle: t.bodyStrong.copyWith(color: c.accent),
        padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 2),
        showCheckmark: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.tooltip,
        contentTextStyle: t.body.copyWith(color: c.tooltipText),
        behavior: SnackBarBehavior.floating,
        width: 420,
        shape: RoundedRectangleBorder(borderRadius: Radii.mdAll),
      ),
      listTileTheme: ListTileThemeData(
        dense: true,
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: Radii.smAll),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.windows: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}
