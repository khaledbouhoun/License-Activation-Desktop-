import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';
import 'package:softel_control/view/cloudflare/create_tunnel_dialog.dart';
import 'package:softel_control/view/cloudflare/tunnel_details_view.dart';
import 'package:softel_control/view/cloudflare/tunnel_status_chip.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Search text of the tunnels page, kept while moving between pages.
final RxString _query = ''.obs;

class TunnelsView extends GetView<CloudflareController> {
  const TunnelsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() => controller.selected.value != null ? const TunnelDetailsView() : _list(context));
  }

  void _create(BuildContext context) =>
      showDialog(context: context, builder: (_) => CreateTunnelDialog(clientId: controller.clientFilter.value));

  Widget _list(BuildContext context) {
    final clients = Get.find<ClientController>().clients;
    final q = _query.value.trim().toLowerCase();
    final visible = controller.visibleTunnels;
    final list = q.isEmpty
        ? visible
        : visible
              .where(
                (t) =>
                    t.name.toLowerCase().contains(q) ||
                    t.clientName.toLowerCase().contains(q) ||
                    t.routes.any((r) => r.hostname.toLowerCase().contains(q)),
              )
              .toList();

    return Column(
      children: [
        RefreshBar(active: controller.isLoading.value && controller.tunnels.isNotEmpty),
        Expanded(
          child: PageScaffold(
            header: PageHeader(
              title: 'Cloudflare tunnels',
              subtitle: 'Reach a service on a client PC from the internet, without opening ports',
              actions: [
                AppIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Refresh status',
                  onPressed: controller.isLoading.value ? null : () => controller.loadTunnels(),
                ),
                AppButton(
                  label: 'New tunnel',
                  icon: Icons.add_rounded,
                  kind: ButtonKind.primary,
                  onPressed: () => _create(context),
                ),
              ],
            ),
            toolbar: Wrap(
              spacing: Space.x2,
              runSpacing: Space.x2,
              children: [
                SearchField(
                  hint: 'Search tunnel, client or hostname',
                  initialValue: _query.value,
                  onChanged: (v) => _query.value = v,
                ),
                ToolbarSelect<int?>(
                  value: controller.clientFilter.value,
                  icon: Icons.person_outline_rounded,
                  options: [
                    const SelectOption<int?>(null, 'All clients'),
                    for (final c in clients) SelectOption<int?>(c.id, c.name),
                  ],
                  onChanged: (v) => controller.clientFilter.value = v,
                ),
              ],
            ),
            child: controller.isLoading.value && controller.tunnels.isEmpty
                ? const LoadingState(label: 'Loading tunnels…')
                : _table(context, list, visible.isEmpty),
          ),
        ),
      ],
    );
  }

  Widget _table(BuildContext context, List<CloudflareTunnel> list, bool none) {
    return TableFrame(
      minWidth: 900,
      child: Column(
        children: [
          const TableHeaderRow(
            cells: [
              TCell(flex: 3, child: Text('Tunnel')),
              TCell(flex: 4, child: Text('Public hostnames')),
              TCell(width: 110, child: Text('Created')),
              TCell(width: 170, child: Text('Status')),
              TCell(width: 32, child: SizedBox()),
            ],
          ),
          Expanded(
            child: list.isEmpty
                ? (none
                      ? EmptyState(
                          icon: Icons.cloud_outlined,
                          title: 'No tunnels yet',
                          message: 'Create one to reach a client PC from the internet.',
                          action: AppButton(
                            label: 'New tunnel',
                            icon: Icons.add_rounded,
                            kind: ButtonKind.primary,
                            onPressed: () => _create(context),
                          ),
                        )
                      : EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No tunnel matches “${_query.value}”',
                          message: 'Search by tunnel name, client or hostname.',
                        ))
                : Scrollbar(
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) => _TunnelRow(tunnel: list[i], onTap: () => controller.openDetails(list[i])),
                    ),
                  ),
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
    final c = context.colors;
    final t = context.text;
    final routes = tunnel.routes;
    final shortId = tunnel.cfTunnelId.length > 8 ? '${tunnel.cfTunnelId.substring(0, 8)}…' : tunnel.cfTunnelId;
    return HoverRow(
      onTap: onTap,
      minHeight: 60,
      cells: [
        TCell(
          flex: 3,
          child: Row(
            children: [
              Icon(Icons.cloud_outlined, size: 18, color: c.textTertiary),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tunnel.name, style: t.bodyStrong, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(child: Text(tunnel.clientName, style: t.caption, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: Space.x2),
                        Text(shortId, style: t.mono.copyWith(fontSize: 11, color: c.textTertiary)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        TCell(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.only(right: Space.x4),
            child: routes.isEmpty
                ? Text('No public hostname yet', style: t.caption)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final r in routes.take(3))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(r.hostname, style: t.body.copyWith(fontSize: 13), overflow: TextOverflow.ellipsis),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(Icons.east_rounded, size: 12, color: c.textTertiary),
                              ),
                              Flexible(
                                child: Text(r.serviceUrl, style: t.caption, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                      if (routes.length > 3) Text('+${routes.length - 3} more', style: t.caption),
                    ],
                  ),
          ),
        ),
        TCell(
          width: 110,
          child: Text(
            tunnel.createdAt == null ? '—' : DateFormat('dd/MM/yyyy').format(tunnel.createdAt!),
            style: t.numeric.copyWith(color: c.textSecondary),
          ),
        ),
        TCell(width: 170, child: TunnelStatusChip(status: tunnel.status)),
        TCell(
          width: 32,
          align: Alignment.centerRight,
          child: Icon(Icons.chevron_right_rounded, size: 18, color: c.textTertiary),
        ),
      ],
    );
  }
}
