import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';

/// Shown when a list has nothing to show. Says what to do next.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.compact = false});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.x6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: compact ? 36 : 44,
                height: compact ? 36 : 44,
                decoration: BoxDecoration(
                  color: c.surfaceSunken,
                  borderRadius: Radii.mdAll,
                  border: Border.all(color: c.border),
                ),
                child: Icon(icon, size: compact ? 18 : 22, color: c.textTertiary),
              ),
              SizedBox(height: compact ? Space.x3 : Space.x4),
              Text(title, style: t.bodyStrong, textAlign: TextAlign.center),
              if (message != null) ...[
                const SizedBox(height: Space.x1),
                Text(message!, style: t.bodySecondary, textAlign: TextAlign.center),
              ],
              if (action != null) ...[const SizedBox(height: Space.x4), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered spinner with an optional line of text.
class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
          if (label != null) ...[const SizedBox(height: Space.x3), Text(label!, style: context.text.bodySecondary)],
        ],
      ),
    );
  }
}

/// A message in the flow of the page: errors, warnings, notes.
class InlineAlert extends StatelessWidget {
  const InlineAlert({super.key, required this.message, this.tone = Tone.danger, this.icon, this.action});

  final String message;
  final Tone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = c.toneColor(tone);
    final defaultIcon = switch (tone) {
      Tone.danger => Icons.error_outline_rounded,
      Tone.warning => Icons.warning_amber_rounded,
      Tone.success => Icons.check_circle_outline_rounded,
      _ => Icons.info_outline_rounded,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 10),
      decoration: BoxDecoration(
        color: c.toneSoft(tone),
        borderRadius: Radii.smAll,
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon ?? defaultIcon, size: 16, color: color),
          ),
          const SizedBox(width: Space.x2),
          Expanded(child: Text(message, style: context.text.body.copyWith(color: c.textPrimary))),
          if (action != null) ...[const SizedBox(width: Space.x2), action!],
        ],
      ),
    );
  }
}

/// Thin progress line shown at the top of a page while it refreshes in place.
class RefreshBar extends StatelessWidget {
  const RefreshBar({super.key, required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 2,
    child: AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: Motion.base,
      child: active ? const LinearProgressIndicator() : const SizedBox.shrink(),
    ),
  );
}
