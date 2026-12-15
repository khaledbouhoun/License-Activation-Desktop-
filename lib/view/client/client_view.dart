import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/controller/dashboard_controller.dart';
import 'package:softel_control/data/model/client_model.dart';
import 'package:softel_control/view/anydesk/remote_support_view.dart';
import 'package:softel_control/view/client/add_edit_client_dialog.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Search text of the clients page, kept while moving between pages.
final RxString _query = ''.obs;

enum _ClientAction { tunnels, anydesk, edit, delete }

class ClientView extends GetView<ClientController> {
  const ClientView({super.key});

  List<ClientModel> _visible() {
    final q = _query.value.trim().toLowerCase();
    if (q.isEmpty) return controller.clients;
    return controller.clients
        .where((c) => '${c.id} ${c.name} ${c.email} ${c.phone} ${c.address}'.toLowerCase().contains(q))
        .toList();
  }

  void _openDialog(BuildContext context, [ClientModel? client]) =>
      showDialog(context: context, builder: (_) => AddEditClientDialog(client: client));

  void _run(BuildContext context, ClientModel client, _ClientAction action) {
    switch (action) {
      case _ClientAction.tunnels:
        Get.find<CloudflareController>().clientFilter.value = client.id;
        Get.find<DashboardController>().changeNavigation('/tunnels');
      case _ClientAction.anydesk:
        final anyDesk = Get.find<AnyDeskController>();
        final saved = anyDesk.clientAnyDeskId(client.id);
        if (saved.isNotEmpty) anyDesk.idController.text = groupAnyDeskId(saved);
        Get.dialog(AnyDeskConnectDialog(clientName: client.name));
      case _ClientAction.edit:
        _openDialog(context, client);
      case _ClientAction.delete:
        showConfirmDialog(
          title: 'Delete ${client.name}?',
          message: 'The client is removed from the list. This cannot be undone.',
          confirmLabel: 'Delete client',
          onConfirm: () => controller.deleteClient(client),
        );
    }
  }

  static const _actions = <MenuAction<_ClientAction>?>[
    MenuAction(_ClientAction.edit, 'Edit', Icons.edit_outlined),
    MenuAction(_ClientAction.tunnels, 'Cloudflare tunnels', Icons.cloud_outlined),
    MenuAction(_ClientAction.anydesk, 'Connect with AnyDesk', Icons.support_agent_outlined),
    MenuAction.divider,
    MenuAction(_ClientAction.delete, 'Delete', Icons.delete_outline_rounded, danger: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = _visible();
      final total = controller.clients.length;
      return Column(
        children: [
          RefreshBar(active: controller.isLoading.value && total > 0),
          Expanded(
            child: PageScaffold(
              header: PageHeader(
                title: 'Clients',
                subtitle: '$total client${total == 1 ? '' : 's'}',
                actions: [
                  AppButton(
                    label: 'New client',
                    icon: Icons.add_rounded,
                    kind: ButtonKind.primary,
                    onPressed: () => _openDialog(context),
                  ),
                ],
              ),
              toolbar: SearchField(
                hint: 'Search name, email or phone',
                initialValue: _query.value,
                onChanged: (v) => _query.value = v,
              ),
              child: controller.isLoading.value && total == 0
                  ? const LoadingState(label: 'Loading clients…')
                  : _table(context, list),
            ),
          ),
        ],
      );
    });
  }

  Widget _table(BuildContext context, List<ClientModel> list) {
    final c = context.colors;
    final t = context.text;
    return TableFrame(
      minWidth: 900,
      child: Column(
        children: [
          const TableHeaderRow(
            cells: [
              TCell(flex: 3, child: Text('Client')),
              TCell(flex: 3, child: Text('Email')),
              TCell(flex: 2, child: Text('Phone (WhatsApp)')),
              TCell(flex: 2, child: Text('Address')),
              TCell(width: 110, child: Text('Added')),
              TCell(width: 104, child: SizedBox()),
            ],
          ),
          Expanded(
            child: list.isEmpty
                ? (controller.clients.isEmpty
                      ? EmptyState(
                          icon: Icons.people_alt_outlined,
                          title: 'No clients yet',
                          message: 'Add a client before creating their first subscription.',
                          action: AppButton(
                            label: 'New client',
                            icon: Icons.add_rounded,
                            kind: ButtonKind.primary,
                            onPressed: () => _openDialog(context),
                          ),
                        )
                      : EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No client matches “${_query.value}”',
                          message: 'Search by name, email, phone or address.',
                        ))
                : Scrollbar(
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final client = list[index];
                        return HoverRow(
                          onTap: () => _openDialog(context, client),
                          onContextMenu: (pos) async {
                            final a = await showContextMenuAt(context, pos, _actions);
                            if (a != null && context.mounted) _run(context, client, a);
                          },
                          cells: [
                            TCell(
                              flex: 3,
                              child: Row(
                                children: [
                                  InitialsAvatar(name: client.name),
                                  const SizedBox(width: Space.x3),
                                  Expanded(child: Text(client.name, style: t.bodyStrong, overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                            ),
                            TCell(flex: 3, child: _text(context, client.email)),
                            TCell(flex: 2, child: _text(context, client.phone, numeric: true)),
                            TCell(flex: 2, child: _text(context, client.address)),
                            TCell(
                              width: 110,
                              child: Text(
                                DateFormat('dd MMM yyyy').format(client.createdAt),
                                style: t.numeric.copyWith(color: c.textSecondary),
                              ),
                            ),
                            TCell(
                              width: 104,
                              align: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIconButton(
                                    icon: Icons.cloud_outlined,
                                    tooltip: 'Cloudflare tunnels of this client',
                                    onPressed: () => _run(context, client, _ClientAction.tunnels),
                                  ),
                                  AppIconButton(
                                    icon: Icons.edit_outlined,
                                    tooltip: 'Edit',
                                    onPressed: () => _openDialog(context, client),
                                  ),
                                  AppIconButton(
                                    icon: Icons.delete_outline_rounded,
                                    tooltip: 'Delete',
                                    color: c.danger,
                                    onPressed: () => _run(context, client, _ClientAction.delete),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _text(BuildContext context, String value, {bool numeric = false}) {
    final t = context.text;
    if (value.trim().isEmpty) return Text('—', style: t.caption);
    return Padding(
      padding: const EdgeInsets.only(right: Space.x3),
      child: Text(
        value,
        overflow: TextOverflow.ellipsis,
        style: (numeric ? t.numeric : t.body).copyWith(color: context.colors.textSecondary),
      ),
    );
  }
}
