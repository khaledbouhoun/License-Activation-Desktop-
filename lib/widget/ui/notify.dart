import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';

/// Toast notifications in the app's style.
///
/// [snackbar] keeps the signature of `Get.snackbar`, so controllers only swap
/// the call; the tone (success, error, info) is read from the title and
/// message, and from the red background some callers asked for.
abstract final class AppNotify {
  static void snackbar(
    String title,
    String message, {
    SnackPosition? snackPosition,
    Color? backgroundColor,
    Color? colorText,
    Duration? duration,
  }) {
    final tone = _toneOf(title, message, backgroundColor);
    show(title, message, tone: tone, duration: duration);
  }

  static void show(String title, String message, {Tone tone = Tone.info, Duration? duration}) {
    if (Get.overlayContext == null) return; // no window yet (or a unit test)
    final ctx = Get.context;
    final c = (ctx == null ? null : Theme.of(ctx).extension<AppColors>()) ?? AppColors.dark;
    final t = AppTypography(c);
    final color = c.toneColor(tone);
    final icon = switch (tone) {
      Tone.success => Icons.check_circle_rounded,
      Tone.danger => Icons.error_rounded,
      Tone.warning => Icons.warning_rounded,
      _ => Icons.info_rounded,
    };

    if (Get.isSnackbarOpen && tone != Tone.danger) Get.closeCurrentSnackbar();

    Get.showSnackbar(
      GetSnackBar(
        titleText: Text(title, style: t.bodyStrong),
        messageText: Text(message, style: t.bodySecondary, maxLines: 4, overflow: TextOverflow.ellipsis),
        icon: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Icon(icon, color: color, size: 20),
        ),
        shouldIconPulse: false,
        snackPosition: SnackPosition.BOTTOM,
        snackStyle: SnackStyle.FLOATING,
        maxWidth: 440,
        margin: const EdgeInsets.all(Space.x5),
        padding: const EdgeInsets.fromLTRB(Space.x3, Space.x3, Space.x4, Space.x3),
        borderRadius: Radii.md,
        backgroundColor: c.surfaceRaised,
        borderColor: c.borderStrong,
        borderWidth: 1,
        boxShadows: [BoxShadow(color: c.shadow, blurRadius: 24, offset: const Offset(0, 8))],
        duration: duration ?? Duration(seconds: tone == Tone.danger ? 5 : 3),
        animationDuration: Motion.slow,
        forwardAnimationCurve: Motion.curve,
        isDismissible: true,
        dismissDirection: DismissDirection.horizontal,
      ),
    );
  }

  static Tone _toneOf(String title, String message, Color? background) {
    final text = '$title $message'.toLowerCase();
    if (background != null && background.r > 0.6 && background.g < 0.4) return Tone.danger;
    if (text.contains('error') || text.contains('fail') || text.contains('cannot') || text.contains('exception')) {
      return Tone.danger;
    }
    if (text.contains('success') ||
        text.contains('deleted') ||
        text.contains('added') ||
        text.contains('updated') ||
        text.contains('copied') ||
        text.contains('sent')) {
      return Tone.success;
    }
    if (title.toLowerCase() == 'info') return Tone.info;
    return Tone.info;
  }
}
