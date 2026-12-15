import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/auth_controller.dart';
import 'package:softel_control/controller/dashboard_controller.dart';
import 'package:softel_control/core/theme/theme_controller.dart';
import 'package:softel_control/view/anydesk/remote_support_view.dart';
import 'package:softel_control/view/application/application_view.dart';
import 'package:softel_control/view/client/client_view.dart';
import 'package:softel_control/view/cloudflare/tunnels_view.dart';
import 'package:softel_control/view/dashboard/dashboard_view.dart';
import 'package:softel_control/view/subscription/subscription_view.dart';
import 'package:softel_control/widget/ui/ui.dart';

class _NavEntry {
  const _NavEntry(this.route, this.label, this.icon, this.selectedIcon);
  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _nav = [
  _NavEntry('/dashboard', 'Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded),
  _NavEntry('/subscriptions', 'Subscriptions', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  _NavEntry('/clients', 'Clients', Icons.people_alt_outlined, Icons.people_alt_rounded),
  _NavEntry('/applications', 'Applications', Icons.widgets_outlined, Icons.widgets_rounded),
  _NavEntry('/tunnels', 'Cloudflare tunnels', Icons.cloud_outlined, Icons.cloud_rounded),
  _NavEntry('/remote', 'Remote support', Icons.support_agent_outlined, Icons.support_agent_rounded),
];

/// User choice to collapse or expand the sidebar; null follows the window width.
final RxnBool _collapsedByUser = RxnBool();

class MainScreen extends GetView<DashboardController> {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CallbackShortcuts(
      bindings: {
        for (var i = 0; i < _nav.length; i++)
          SingleActivator(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i), control: true): () =>
              controller.changeNavigation(_nav[i].route),
      },
      child: Focus(
        autofocus: true,
        child: AppWindowFrame(
          child: LayoutBuilder(
            builder: (context, box) => Obx(() {
              final collapsed = _collapsedByUser.value ?? box.maxWidth < 1180;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Sidebar(collapsed: collapsed, controller: controller),
                  Expanded(
                    child: ColoredBox(
                      color: c.canvas,
                      child: AnimatedSwitcher(
                        duration: Motion.base,
                        switchInCurve: Motion.curve,
                        switchOutCurve: Curves.easeIn,
                        // Pages fill the area, so short pages start at the top.
                        layoutBuilder: (current, previous) => Stack(
                          fit: StackFit.expand,
                          children: [...previous, ?current],
                        ),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, 0.008), end: Offset.zero).animate(anim),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey<int>(controller.selectedIndex.value),
                          child: _getSelectedView(),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _getSelectedView() {
    switch (controller.selectedIndex.value) {
      case 0:
        return const DashboardView();
      case 1:
        return const SubscriptionView();
      case 2:
        return const ClientView();
      case 3:
        return const ApplicationView();
      case 4:
        return const TunnelsView();
      case 6:
        return const RemoteSupportView();
      default:
        return const EmptyState(
          icon: Icons.construction_outlined,
          title: 'This page is not available yet',
        );
    }
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.collapsed, required this.controller});
  final bool collapsed;
  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final theme = Get.find<ThemeController>();
    return AnimatedContainer(
      duration: Motion.base,
      curve: Motion.curve,
      width: collapsed ? Sizes.sidebarCollapsed : Sizes.sidebar,
      decoration: BoxDecoration(
        color: c.sidebar,
        border: Border(right: BorderSide(color: c.border)),
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: collapsed ? Sizes.sidebarCollapsed : Sizes.sidebar,
          maxWidth: collapsed ? Sizes.sidebarCollapsed : Sizes.sidebar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2, Space.x3, Space.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      const SizedBox(width: 4),
                      const BrandMark(size: 28),
                      if (!collapsed) ...[
                        const SizedBox(width: Space.x3),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Softel Control', style: t.bodyStrong, overflow: TextOverflow.ellipsis),
                              Text('Licence administration', style: t.caption, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Space.x5),
                Obx(
                  () => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _nav.length; i++)
                        _NavItem(
                          entry: _nav[i],
                          shortcut: 'Ctrl+${i + 1}',
                          collapsed: collapsed,
                          selected: controller.selectedRoute.value == _nav[i].route,
                          onTap: () => controller.changeNavigation(_nav[i].route),
                        ),
                    ],
                  ),
                ),
                const Spacer(),
                _NavButton(
                  icon: c.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  label: c.isDark ? 'Switch to light' : 'Switch to dark',
                  collapsed: collapsed,
                  onTap: theme.toggle,
                ),
                _NavButton(
                  icon: collapsed ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded,
                  label: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                  collapsed: collapsed,
                  onTap: () => _collapsedByUser.value = !collapsed,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.x2),
                  child: Divider(color: c.border),
                ),
                _NavButton(
                  icon: Icons.logout_rounded,
                  label: 'Log out',
                  collapsed: collapsed,
                  onTap: () => Get.find<AuthController>().logout(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.entry,
    required this.shortcut,
    required this.collapsed,
    required this.selected,
    required this.onTap,
  });

  final _NavEntry entry;
  final String shortcut;
  final bool collapsed;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Tooltip(
        message: collapsed ? '${entry.label}  ($shortcut)' : shortcut,
        waitDuration: Duration(milliseconds: collapsed ? 200 : 900),
        preferBelow: false,
        child: Hoverable(
          cursor: SystemMouseCursors.click,
          builder: (context, hovered) => GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: Motion.base,
              curve: Motion.curve,
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: selected
                    ? c.selected
                    : hovered
                    ? c.hover
                    : Colors.transparent,
                borderRadius: Radii.smAll,
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? entry.selectedIcon : entry.icon,
                    size: 18,
                    color: selected ? c.accent : (hovered ? c.textPrimary : c.textSecondary),
                  ),
                  if (!collapsed) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.label,
                        overflow: TextOverflow.ellipsis,
                        style: t.body.copyWith(
                          color: selected || hovered ? c.textPrimary : c.textSecondary,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.collapsed, required this.onTap});
  final IconData icon;
  final String label;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final content = Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: hoverDuration,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(color: hovered ? c.hover : Colors.transparent, borderRadius: Radii.smAll),
          child: Row(
            children: [
              Icon(icon, size: 17, color: hovered ? c.textPrimary : c.textTertiary),
              if (!collapsed) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.label.copyWith(color: hovered ? c.textPrimary : c.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return collapsed ? Tooltip(message: label, child: content) : content;
  }
}
