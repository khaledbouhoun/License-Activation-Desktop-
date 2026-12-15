import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';
import 'package:softel_control/widget/ui/buttons.dart';

/// Desktop dialog: title bar with a close button, scrollable body, and a
/// footer with right-aligned actions. Esc closes it; Ctrl+Enter runs
/// [onSubmit] when given.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.description,
    required this.child,
    this.actions = const [],
    this.width = 480,
    this.onSubmit,
    this.onClose,
  });

  final String title;
  final String? description;
  final Widget child;
  final List<Widget> actions;
  final double width;
  final VoidCallback? onSubmit;

  /// Close handler; defaults to popping the dialog.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final close = onClose ?? () => Navigator.of(context).maybePop();

    Widget dialog = Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: MediaQuery.sizeOf(context).height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.x6, Space.x5, Space.x4, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(title, style: t.sectionTitle.copyWith(fontSize: 16)),
                        ),
                        if (description != null) ...[
                          const SizedBox(height: Space.x1),
                          Text(description!, style: t.bodySecondary),
                        ],
                      ],
                    ),
                  ),
                  AppIconButton(icon: Icons.close_rounded, tooltip: 'Close (Esc)', onPressed: close),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(Space.x6, Space.x5, Space.x6, Space.x6),
                child: child,
              ),
            ),
            if (actions.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.x6, vertical: 14),
                decoration: BoxDecoration(
                  color: c.surfaceSunken,
                  border: Border(top: BorderSide(color: c.border)),
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.lg)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(width: Space.x2), actions[i]],
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    if (onSubmit != null) {
      dialog = CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): onSubmit!},
        child: dialog,
      );
    }
    return dialog;
  }
}

/// Asks before doing something. The dialog closes itself, then [onConfirm]
/// runs.
Future<void> showConfirmDialog({
  required String title,
  required String message,
  required String confirmLabel,
  required VoidCallback onConfirm,
  String cancelLabel = 'Cancel',
  bool destructive = true,
}) {
  return Get.dialog(
    Builder(
      builder: (context) => AppDialog(
        title: title,
        width: 440,
        actions: [
          AppButton(label: cancelLabel, kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
          AppButton(
            label: confirmLabel,
            kind: destructive ? ButtonKind.danger : ButtonKind.primary,
            onPressed: () {
              Navigator.of(context).pop();
              onConfirm();
            },
          ),
        ],
        child: Text(message, style: context.text.bodySecondary.copyWith(height: 1.5)),
      ),
    ),
  );
}
