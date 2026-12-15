import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/core/constant/app_theme.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/view/cloudflare/create_tunnel_dialog.dart';
import 'package:softel_control/view/cloudflare/tunnel_details_view.dart';
import 'package:softel_control/view/cloudflare/tunnel_status_chip.dart';

class TunnelsView extends GetView<CloudflareController> {
  const TunnelsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() => controller.selected.value != null ? const TunnelDetailsView() : _list(context));
  }

  Widget _list(BuildContext context) {
    final clients = Get.find<ClientController>().clients;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Cloudflare Tunnels',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
              const Spacer(),
              SizedBox(
                width: 220,
                child: Obx(
                  () => DropdownButtonFormField<int?>(
                    key: ValueKey(controller.clientFilter.value),
                    initialValue: controller.clientFilter.value,
                    decoration: const InputDecoration(labelText: 'Client', isDense: true),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('All clients')),
                      for (final c in clients) DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => controller.clientFilter.value = v,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Refresh status',
                onPressed: () => controller.loadTunnels(),
                icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => CreateTunnelDialog(clientId: controller.clientFilter.value),
                ),
                icon: const Icon(Icons.add),
                label: const Text('New tunnel'),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryBlue),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.tunnels.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = controller.visibleTunnels;
              if (list.isEmpty) {
                return const Center(
                  child: Text('No tunnels yet. Create one to reach a client PC from the internet.',
                      style: TextStyle(color: AppTheme.textSecondary)),
                );
              }
              return ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _TunnelRow(tunnel: list[i], onTap: () => controller.openDetails(list[i])),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _TunnelRow extends StatelessWidget {
  final CloudflareTunnel tunnel;
  final VoidCallback onTap;
  const _TunnelRow({required this.tunnel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final routes = tunnel.routes;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceLight.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_outlined, color: AppTheme.primaryBlue),
            const SizedBox(width: 16),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tunnel.name,
                      style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
                  Text('${tunnel.clientName}  ·  ${tunnel.cfTunnelId.length > 8 ? tunnel.cfTunnelId.substring(0, 8) : tunnel.cfTunnelId}…',
                      style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12)),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: routes.isEmpty
                  ? const Text('No public hostname yet', style: TextStyle(color: AppTheme.textTertiary))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final r in routes.take(3))
                          Text('${r.hostname}  →  ${r.serviceUrl}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                        if (routes.length > 3)
                          Text('+${routes.length - 3} more', style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12)),
                      ],
                    ),
            ),
            SizedBox(
              width: 110,
              child: Text(
                tunnel.createdAt == null ? '' : DateFormat('dd/MM/yyyy').format(tunnel.createdAt!),
                style: const TextStyle(color: AppTheme.textTertiary, fontSize: 12),
              ),
            ),
            TunnelStatusChip(status: tunnel.status),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: AppTheme.textTertiary),
          ],
        ),
      ),
    );
  }
}
