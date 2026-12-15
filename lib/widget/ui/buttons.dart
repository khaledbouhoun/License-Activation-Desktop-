import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';

enum ButtonKind {
  /// The one main action of a page or dialog.
  primary,

  /// Other actions: outlined, quiet.
  secondary,

  /// Low-emphasis actions such as Cancel.
  ghost,

  /// Confirms something that cannot be undone.
  danger,

  /// Destructive action that still needs a confirmation step.
  dangerGhost,
}

/// The app's button. Wraps the themed Material buttons so hover, focus and
/// pressed states come for free, and adds a loading state.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ButtonKind.secondary,
    this.icon,
    this.leading,
    this.loading = false,
    this.tooltip,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;

  /// Custom leading widget, used for brand icons (e.g. WhatsApp).
  final Widget? leading;
  final bool loading;
  final String? tooltip;

  /// Fill the available width (login, dialogs on narrow screens).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final action = loading ? null : onPressed;

    Widget? iconWidget;
    if (loading) {
      iconWidget = SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(
          strokeWidth: 1.8,
          color: kind == ButtonKind.primary || kind == ButtonKind.danger ? c.textOnAccent : c.textSecondary,
        ),
      );
    } else if (leading != null) {
      iconWidget = leading;
    } else if (icon != null) {
      iconWidget = Icon(icon);
    }

    final text = Text(label, overflow: TextOverflow.ellipsis);
    final Widget button = switch (kind) {
      ButtonKind.primary =>
        iconWidget == null
            ? FilledButton(onPressed: action, child: text)
            : FilledButton.icon(onPressed: action, icon: iconWidget, label: text),
      ButtonKind.secondary =>
        iconWidget == null
            ? OutlinedButton(onPressed: action, child: text)
            : OutlinedButton.icon(onPressed: action, icon: iconWidget, label: text),
      ButtonKind.ghost =>
        iconWidget == null
            ? TextButton(onPressed: action, child: text)
            : TextButton.icon(onPressed: action, icon: iconWidget, label: text),
      ButtonKind.danger => _danger(c, action, iconWidget, text),
      ButtonKind.dangerGhost => _dangerGhost(c, action, iconWidget, text),
    };

    Widget result = expand ? SizedBox(width: double.infinity, child: button) : button;
    if (loading) result = MouseRegion(cursor: SystemMouseCursors.wait, child: result);
    if (tooltip != null) result = Tooltip(message: tooltip!, child: result);
    return result;
  }

  Widget _danger(AppColors c, VoidCallback? action, Widget? icon, Widget text) {
    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? c.danger.withValues(alpha: 0.4)
            : s.contains(WidgetState.hovered)
            ? Color.lerp(c.danger, Colors.black, 0.08)
            : c.danger,
      ),
    );
    return icon == null
        ? FilledButton(style: style, onPressed: action, child: text)
        : FilledButton.icon(style: style, onPressed: action, icon: icon, label: text);
  }

  Widget _dangerGhost(AppColors c, VoidCallback? action, Widget? icon, Widget text) {
    final style = ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(c.danger),
      iconColor: WidgetStatePropertyAll(c.danger),
      overlayColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.pressed)
            ? c.dangerSoft
            : s.contains(WidgetState.hovered) || s.contains(WidgetState.focused)
            ? c.dangerSoft.withValues(alpha: 0.6)
            : null,
      ),
    );
    return icon == null
        ? TextButton(style: style, onPressed: action, child: text)
        : TextButton.icon(style: style, onPressed: action, icon: icon, label: text);
  }
}

/// Square icon button with a tooltip. Every icon-only control has one.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 18,
    this.child,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Colour for icons that carry meaning (danger). Neutral otherwise.
  final Color? color;
  final double size;

  /// Custom icon widget (brand icons).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: size,
      color: color,
      icon: child ?? Icon(icon),
    );
  }
}

/// Small spinner for inline loading (headers, buttons).
class InlineSpinner extends StatelessWidget {
  const InlineSpinner({super.key, this.size = 14});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(strokeWidth: 1.8, color: context.colors.textTertiary),
  );
}

/// Gap helpers to keep spacing on the scale.
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size);
}

/// Builds its child with the current hover state.
class Hoverable extends StatefulWidget {
  const Hoverable({super.key, required this.builder, this.cursor = MouseCursor.defer});
  final Widget Function(BuildContext context, bool hovered) builder;
  final MouseCursor cursor;

  @override
  State<Hoverable> createState() => _HoverableState();
}

class _HoverableState extends State<Hoverable> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.cursor,
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: widget.builder(context, _hovered),
  );
}

/// Duration used by hover transitions across the app.
const hoverDuration = Motion.fast;
