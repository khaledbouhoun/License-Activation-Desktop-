import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/view/anydesk/client_anydesk_field.dart';
import 'package:softel_control/view/cloudflare/install_card.dart';
import 'package:softel_control/view/cloudflare/route_dialog.dart';
import 'package:softel_control/view/cloudflare/tunnel_status_chip.dart';
import 'package:softel_control/widget/ui/ui.dart';
import 'package:url_launcher/url_launcher.dart';

final _when = DateFormat('dd/MM/yyyy HH:mm:ss');

class TunnelDetailsView extends GetView<CloudflareController> {
  const TunnelDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final t = controller.selected.value;
      if (t == null) return const SizedBox.shrink();
      final text = context.text;
      return Column(
        children: [
          RefreshBar(active: controller.detailsLoading.value),
          Expanded(
            child: PageScaffold(
              scrollable: true,
              header: PageHeader(
                leading: AppIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back to tunnels',
                  onPressed: controller.closeDetails,
                ),
                title: t.name,
                titleTrailing: TunnelStatusChip(status: t.status),
                subtitleWidget: Text(
                  t.statusCheckedAt == null
                      ? 'Status refreshes every ${CloudflareController.statusRefreshEvery.inSeconds} s'
                      : 'Status refreshes every ${CloudflareController.statusRefreshEvery.inSeconds} s. '
                            'Last check ${_when.format(t.statusCheckedAt!)}',
                  style: text.bodySecondary,
                ),
                actions: [
                  AppIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh now',
                    onPressed: controller.refreshDetails,
                  ),
                  AppButton(
                    label: 'Delete tunnel',
                    icon: Icons.delete_outline_rounded,
                    kind: ButtonKind.dangerGhost,
                    onPressed: () => _confirmDelete(t),
                  ),
                ],
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (controller.detailsError.value.isNotEmpty) ...[
                      InlineAlert(message: controller.detailsError.value),
                      const SizedBox(height: Space.x4),
                    ],
                    Panel(
                      title: 'Details',
                      padding: const EdgeInsets.fromLTRB(Space.x5, Space.x2, Space.x5, Space.x4),
                      child: Column(
                        children: [
                          KeyValueRow(label: 'Client', value: t.clientName),
                          KeyValueRow(label: 'Application', value: t.applicationName ?? '—'),
                          KeyValueRow(label: 'Tunnel ID', value: t.cfTunnelId, selectable: true, mono: true),
                          KeyValueRow(label: 'Created', value: t.createdAt == null ? '—' : _when.format(t.createdAt!)),
                        ],
                      ),
                    ),
                    const SizedBox(height: Space.x4),
                    _routes(context, t),
                    const SizedBox(height: Space.x4),
                    _connections(context, t),
                    const SizedBox(height: Space.x4),
                    InstallCard(
                      info: controller.install.value,
                      loading: controller.installLoading.value,
                      showToken: controller.showToken.value,
                      onLoad: controller.loadInstall,
                      onToggleToken: () => controller.showToken.toggle(),
                      onCopyInstaller: controller.copyInstallerToClipboard,
                      installerBusy: controller.installerBusy.value,
                      anyDesk: ClientAnyDeskField(
                        key: ValueKey('anydesk-${t.clientId}'),
                        clientId: t.clientId,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _routes(BuildContext context, CloudflareTunnel t) {
    final c = context.colors;
    final text = context.text;
    return Panel(
      title: 'Public hostnames',
      subtitle: 'Internet addresses that lead to a service on the client PC',
      padding: const EdgeInsets.fromLTRB(Space.x2, Space.x3, Space.x2, Space.x2),
      trailing: AppButton(
        label: 'Add hostname',
        icon: Icons.add_rounded,
        onPressed: () => showDialog(context: context, builder: (_) => const RouteDialog()),
      ),
      child: t.routes.isEmpty
          ? const EmptyState(
              compact: true,
              icon: Icons.public_rounded,
              title: 'No public hostname yet',
              message: 'Add one to publish a service of the client PC.',
            )
          : Column(
              children: [
                for (var i = 0; i < t.routes.length; i++)
                  HoverRow(
                    showDivider: i < t.routes.length - 1,
                    minHeight: 44,
                    onContextMenu: (pos) async {
                      final r = t.routes[i];
                      final a = await showContextMenuAt<String>(context, pos, const [
                        MenuAction('open', 'Open in browser', Icons.open_in_new_rounded),
                        MenuAction('edit', 'Edit', Icons.edit_outlined),
                        MenuAction.divider,
                        MenuAction('delete', 'Delete', Icons.delete_outline_rounded, danger: true),
                      ]);
                      if (!context.mounted) return;
                      if (a == 'open') launchUrl(Uri.parse(r.publicUrl));
                      if (a == 'edit') showDialog(context: context, builder: (_) => RouteDialog(route: r));
                      if (a == 'delete') _confirmDeleteRoute(r);
                    },
                    cells: [
                      TCell(
                        flex: 3,
                        child: Row(
                          children: [
                            Icon(Icons.public_rounded, size: 16, color: c.textTertiary),
                            const SizedBox(width: Space.x2),
                            Flexible(child: _Link(label: t.routes[i].hostname, url: t.routes[i].publicUrl)),
                          ],
                        ),
                      ),
                      TCell(
                        width: 32,
                        child: Icon(Icons.east_rounded, size: 14, color: c.textTertiary),
                      ),
                      TCell(
                        flex: 3,
                        child: Text(t.routes[i].serviceUrl, style: text.mono.copyWith(color: c.textSecondary)),
                      ),
                      TCell(
                        width: 72,
                        align: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIconButton(
                              icon: Icons.edit_outlined,
                              tooltip: 'Edit',
                              onPressed: () =>
                                  showDialog(context: context, builder: (_) => RouteDialog(route: t.routes[i])),
                            ),
                            AppIconButton(
                              icon: Icons.delete_outline_rounded,
                              tooltip: 'Delete',
                              color: c.danger,
                              onPressed: () => _confirmDeleteRoute(t.routes[i]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _connections(BuildContext context, CloudflareTunnel t) {
    final c = context.colors;
    final text = context.text;
    return Panel(
      title: 'Connections',
      subtitle: 'Links between the client PC and Cloudflare',
      padding: const EdgeInsets.fromLTRB(Space.x5, Space.x3, Space.x5, Space.x4),
      child: t.connections.isEmpty
          ? const InlineAlert(
              tone: Tone.info,
              message: 'No PC connected. Install the tunnel on the client PC (below).',
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.x2),
                  child: DefaultTextStyle(
                    style: text.label,
                    child: const Row(
                      children: [
                        TCell(flex: 2, child: Text('Data center')),
                        TCell(flex: 2, child: Text('IP address')),
                        TCell(flex: 2, child: Text('cloudflared')),
                        TCell(flex: 3, child: Text('Connected since')),
                      ],
                    ),
                  ),
                ),
                Divider(color: c.border),
                for (final conn in t.connections)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.x2),
                    child: Row(
                      children: [
                        TCell(flex: 2, child: Text(conn.coloName ?? '—', style: text.body)),
                        TCell(flex: 2, child: Text(conn.originIp ?? '—', style: text.mono)),
                        TCell(flex: 2, child: Text(conn.clientVersion ?? '—', style: text.numeric)),
                        TCell(
                          flex: 3,
                          child: Text(
                            conn.openedAt == null ? '—' : _when.format(conn.openedAt!),
                            style: text.numeric.copyWith(color: c.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  void _confirmDelete(CloudflareTunnel t) {
    showConfirmDialog(
      title: 'Delete tunnel ${t.name}?',
      message:
          'This deletes the tunnel in Cloudflare and its ${t.routes.length} public hostname(s). '
          'The client PC loses remote access. This cannot be undone.',
      confirmLabel: 'Delete tunnel',
      onConfirm: () => controller.deleteTunnel(t),
    );
  }

  void _confirmDeleteRoute(TunnelRoute r) {
    showConfirmDialog(
      title: 'Delete ${r.hostname}?',
      message: 'The address stops working and its DNS record is removed.',
      confirmLabel: 'Delete hostname',
      onConfirm: () => controller.deleteRoute(r),
    );
  }
}

/// Hostname that opens in the browser, underlined on hover.
class _Link extends StatelessWidget {
  const _Link({required this.label, required this.url});
  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: 'Open $url',
      child: Hoverable(
        cursor: SystemMouseCursors.click,
        builder: (context, hovered) => GestureDetector(
          onTap: () => launchUrl(Uri.parse(url)),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyStrong.copyWith(
              color: c.accent,
              decoration: hovered ? TextDecoration.underline : null,
              decorationColor: c.accent,
            ),
          ),
        ),
      ),
    );
  }
}
