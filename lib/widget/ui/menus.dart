import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';

/// One entry of a row menu. The same list feeds the "More" button and the
/// right-click context menu, so both always offer the same actions.
class MenuAction<T> {
  const MenuAction(this.value, this.label, this.icon, {this.danger = false, this.enabled = true, this.iconWidget});
  final T value;
  final String label;
  final IconData icon;
  final bool danger;
  final bool enabled;

  /// Brand icon in place of [icon].
  final Widget? iconWidget;

  /// Marker for a divider between groups.
  static const divider = null;
}

List<PopupMenuEntry<T>> buildMenuEntries<T>(BuildContext context, List<MenuAction<T>?> actions) {
  final c = context.colors;
  final t = context.text;
  return [
    for (final a in actions)
      if (a == null)
        const PopupMenuDivider(height: 9)
      else
        PopupMenuItem<T>(
          value: a.value,
          enabled: a.enabled,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: Space.x3),
          child: Row(
            children: [
              IconTheme(
                data: IconThemeData(size: 16, color: a.danger ? c.danger : c.textSecondary),
                child: a.iconWidget ?? Icon(a.icon),
              ),
              const SizedBox(width: 10),
              Text(
                a.label,
                style: t.body.copyWith(color: !a.enabled ? c.textTertiary : (a.danger ? c.danger : c.textPrimary)),
              ),
            ],
          ),
        ),
  ];
}

/// Opens the menu where the user right-clicked.
Future<T?> showContextMenuAt<T>(BuildContext context, Offset position, List<MenuAction<T>?> actions) {
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
  return showMenu<T>(
    context: context,
    position: RelativeRect.fromRect(position & const Size(1, 1), Offset.zero & overlay.size),
    items: buildMenuEntries(context, actions),
    constraints: const BoxConstraints(minWidth: 200),
  );
}

/// "More actions" button showing the same menu.
class MoreMenuButton<T> extends StatelessWidget {
  const MoreMenuButton({super.key, required this.actions, required this.onSelected, this.tooltip = 'More actions'});

  final List<MenuAction<T>?> actions;
  final ValueChanged<T> onSelected;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: tooltip,
      icon: const Icon(Icons.more_horiz_rounded, size: 18),
      style: IconButtonTheme.of(context).style,
      constraints: const BoxConstraints(minWidth: 200),
      onSelected: onSelected,
      itemBuilder: (context) => buildMenuEntries(context, actions),
    );
  }
}
