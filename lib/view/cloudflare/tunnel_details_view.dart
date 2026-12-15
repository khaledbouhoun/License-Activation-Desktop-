import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/core/constant/app_theme.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/view/cloudflare/install_card.dart';
import 'package:softel_control/view/cloudflare/route_dialog.dart';
import 'package:softel_control/view/cloudflare/tunnel_status_chip.dart';
import 'package:url_launcher/url_launcher.dart';

final _when = DateFormat('dd/MM/yyyy HH:mm:ss');

class TunnelDetailsView extends GetView<CloudflareController> {
  const TunnelDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final t = controller.selected.value;
      if (t == null) return const SizedBox.shrink();
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back to tunnels',
                  onPressed: controller.closeDetails,
                  icon: const Icon(Icons.arrow_back, color: AppTheme.textSecondary),
                ),
                const SizedBox(width: 8),
                Text(t.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                const SizedBox(width: 16),
                TunnelStatusChip(status: t.status),
                if (controller.detailsLoading.value) ...[
                  const SizedBox(width: 12),
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                ],
                const Spacer(),
                IconButton(
                  tooltip: 'Refresh now',
                  onPressed: controller.refreshDetails,
                  icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
                ),
                TextButton.icon(
                  onPressed: () => _confirmDelete(context, t),
                  icon: const Icon(Icons.delete_outline, color: AppTheme.errorRed),
                  label: const Text('Delete tunnel', style: TextStyle(color: AppTheme.errorRed)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 56),
              child: Text(
                'Status refreshes every ${CloudflareController.statusRefreshEvery.inSeconds} s'
                '${t.statusCheckedAt == null ? '' : ' · last check ${_when.format(t.statusCheckedAt!)}'}',
                style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12),
              ),
            ),
            if (controller.detailsError.value.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 56, top: 8),
                child: Text(controller.detailsError.value, style: const TextStyle(color: AppTheme.errorRed)),
              ),
            const SizedBox(height: 24),
            _section('Details', [
              _kv('Client', t.clientName),
              _kv('Application', t.applicationName ?? '—'),
              _kv('Tunnel ID', t.cfTunnelId, selectable: true),
              _kv('Created', t.createdAt == null ? '—' : _when.format(t.createdAt!)),
            ]),
            const SizedBox(height: 16),
            _routes(context, t),
            const SizedBox(height: 16),
            _connections(t),
            const SizedBox(height: 16),
            InstallCard(
              info: controller.install.value,
              loading: controller.installLoading.value,
              showToken: controller.showToken.value,
              onLoad: controller.loadInstall,
              onToggleToken: () => controller.showToken.toggle(),
            ),
          ],
        ),
      );
    });
  }

  Widget _routes(BuildContext context, CloudflareTunnel t) {
    return _section(
      'Public hostnames',
      [
        if (t.routes.isEmpty)
          const Text('No public hostname yet. Add one to publish a service of the client PC.',
              style: TextStyle(color: AppTheme.textTertiary)),
        for (final r in t.routes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.public, size: 18, color: AppTheme.primaryBlue),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => launchUrl(Uri.parse(r.publicUrl)),
                  child: Text(r.hostname, style: const TextStyle(color: AppTheme.primaryBlueLight)),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.arrow_forward, size: 16, color: AppTheme.textTertiary),
                ),
                Expanded(child: Text(r.serviceUrl, style: const TextStyle(color: AppTheme.textSecondary))),
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit, size: 18, color: AppTheme.textSecondary),
                  onPressed: () => showDialog(context: context, builder: (_) => RouteDialog(route: r)),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppTheme.errorRed),
                  onPressed: () => _confirmDeleteRoute(context, r),
                ),
              ],
            ),
          ),
      ],
      action: TextButton.icon(
        onPressed: () => showDialog(context: context, builder: (_) => const RouteDialog()),
        icon: const Icon(Icons.add),
        label: const Text('Add hostname'),
      ),
    );
  }

  Widget _connections(CloudflareTunnel t) {
    return _section('Connections', [
      if (t.connections.isEmpty)
        const Text('No PC connected. Install the tunnel on the client PC (below).',
            style: TextStyle(color: AppTheme.textTertiary)),
      for (final c in t.connections)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(
            [
              if (c.coloName != null) 'Data center ${c.coloName}',
              if (c.originIp != null) 'IP ${c.originIp}',
              if (c.clientVersion != null) 'cloudflared ${c.clientVersion}',
              if (c.openedAt != null) 'since ${_when.format(c.openedAt!)}',
            ].join('  ·  '),
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
        ),
    ]);
  }

  Widget _section(String title, List<Widget> children, {Widget? action}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
            const Spacer(),
            ?action,
          ]),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {bool selectable = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(k, style: const TextStyle(color: AppTheme.textTertiary))),
          Expanded(
            child: selectable
                ? SelectableText(v, style: const TextStyle(color: AppTheme.textSecondary))
                : Text(v, style: const TextStyle(color: AppTheme.textSecondary)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, CloudflareTunnel t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete tunnel ${t.name}?'),
        content: Text(
          'This deletes the tunnel in Cloudflare and its ${t.routes.length} public hostname(s). '
          'The client PC loses remote access. This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.deleteTunnel(t);
            },
            child: const Text('Delete', style: TextStyle(color: AppTheme.errorRed)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteRoute(BuildContext context, TunnelRoute r) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${r.hostname}?'),
        content: const Text('The address stops working and its DNS record is removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.deleteRoute(r);
            },
            child: const Text('Delete', style: TextStyle(color: AppTheme.errorRed)),
          ),
        ],
      ),
    );
  }
}
