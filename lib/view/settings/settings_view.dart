import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/auth_controller.dart';
import 'package:softel_control/core/theme/theme_controller.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Settings page. Not linked from the sidebar yet (route '/settings').
class SettingsView extends GetView<AuthController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AuthController>()) {
      Get.put(AuthController());
    }
    final theme = Get.find<ThemeController>();

    return PageScaffold(
      scrollable: true,
      header: const PageHeader(title: 'Settings', subtitle: 'Appearance and session'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Panel(
              title: 'Appearance',
              padding: const EdgeInsets.fromLTRB(Space.x2, Space.x2, Space.x2, Space.x2),
              child: Obx(
                () => _SettingRow(
                  icon: theme.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  title: 'Theme',
                  value: theme.isDark ? 'Dark' : 'Light',
                  onTap: theme.toggle,
                ),
              ),
            ),
            const SizedBox(height: Space.x4),
            Panel(
              title: 'Session',
              padding: const EdgeInsets.fromLTRB(Space.x2, Space.x2, Space.x2, Space.x2),
              child: _SettingRow(
                icon: Icons.logout_rounded,
                title: 'Log out',
                value: 'Forgets the admin key',
                danger: true,
                onTap: controller.logout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.icon, required this.title, required this.value, required this.onTap, this.danger = false});
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return HoverRow(
      showDivider: false,
      minHeight: 44,
      onTap: onTap,
      cells: [
        Icon(icon, size: 18, color: danger ? c.danger : c.textSecondary),
        const SizedBox(width: Space.x3),
        Expanded(child: Text(title, style: t.body.copyWith(color: danger ? c.danger : c.textPrimary))),
        Text(value, style: t.bodySecondary),
        const SizedBox(width: Space.x2),
        Icon(Icons.chevron_right_rounded, size: 18, color: c.textTertiary),
      ],
    );
  }
}
