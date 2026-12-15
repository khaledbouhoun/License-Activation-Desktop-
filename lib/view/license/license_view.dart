import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/license_controller.dart';
import 'package:softel_control/data/model/license_model.dart';
import 'package:softel_control/view/subscription/subscription_view.dart' show subscriptionTone;
import 'package:softel_control/widget/ui/ui.dart';

/// Devices activated with one subscription's licence key.
class LicensesView extends StatelessWidget {
  const LicensesView({super.key});

  @override
  Widget build(BuildContext context) {
    // We use Get.put here because this view might be opened via Get.to
    final controller = Get.put(LicenseController());
    void back() => Get.back(result: controller.licenses.length);

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): back},
      child: Focus(
        autofocus: true,
        child: AppWindowFrame(
          child: Obx(() {
            final t = context.text;
            return Column(
              children: [
                RefreshBar(active: controller.isLoading.value && controller.licenses.isNotEmpty),
                Expanded(
                  child: PageScaffold(
                    header: PageHeader(
                      leading: AppIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back to subscriptions (Esc)',
                        onPressed: back,
                      ),
                      title: 'Licences of ${controller.subscription.clientName}',
                      subtitleWidget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Devices activated with ', style: t.bodySecondary),
                          SelectableText(controller.subscription.licenseKey, style: t.mono.copyWith(fontSize: 12.5)),
                        ],
                      ),
                      actions: [
                        AppIconButton(
                          icon: Icons.refresh_rounded,
                          tooltip: 'Refresh',
                          onPressed: controller.isLoading.value ? null : () => controller.loadLicenses(),
                        ),
                      ],
                    ),
                    toolbar: _buildStats(context, controller),
                    child: controller.isLoading.value && controller.licenses.isEmpty
                        ? const LoadingState(label: 'Loading devices…')
                        : _buildLicensesTable(context, controller),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildStats(BuildContext context, LicenseController controller) {
    final c = context.colors;
    final t = context.text;
    final sub = controller.subscription;
    final online = controller.licenses.where((e) => e.isOnline).length;
    final used = controller.licenses.length;
    final days = sub.daysUntilExpiry;

    Widget cell(String label, String value, String note, {Tone? tone, bool last = false}) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x4, Space.x4),
        decoration: BoxDecoration(
          border: last ? null : Border(right: BorderSide(color: c.border)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (tone != null) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(color: c.toneColor(tone), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: Space.x2),
                ],
                Text(label, style: t.label),
              ],
            ),
            const SizedBox(height: Space.x2),
            Text(value, style: t.stat.copyWith(fontSize: 22)),
            const SizedBox(height: 2),
            Text(note, style: t.caption),
          ],
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: Radii.mdAll, border: Border.all(color: c.border)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cell('Online now', '$online', 'Devices that synced recently', tone: Tone.success),
            cell(
              'Devices used',
              '$used / ${sub.maxDevices}',
              used >= sub.maxDevices ? 'No free device slot left' : '${sub.maxDevices - used} free slot${sub.maxDevices - used == 1 ? '' : 's'}',
            ),
            cell(
              'Expires',
              sub.formattedExpiryDate,
              sub.expiryDate == null ? 'Starts at the first activation' : (days > 0 ? '$days days left' : 'Expired'),
              tone: subscriptionTone(sub.status),
              last: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLicensesTable(BuildContext context, LicenseController controller) {
    return TableFrame(
      minWidth: 860,
      child: Column(
        children: [
          const TableHeaderRow(
            cells: [
              TCell(flex: 3, child: Text('Device')),
              TCell(flex: 2, child: Text('Model')),
              TCell(flex: 2, child: Text('Last sync')),
              TCell(flex: 2, child: Text('Activated')),
              TCell(width: 110, child: Text('Status')),
              TCell(width: 48, child: SizedBox()),
            ],
          ),
          Expanded(
            child: controller.licenses.isEmpty
                ? const EmptyState(
                    icon: Icons.devices_other_outlined,
                    title: 'No device uses this licence yet',
                    message: 'Devices appear here once they activate with the licence key.',
                  )
                : Scrollbar(
                    child: ListView.builder(
                      itemCount: controller.licenses.length,
                      itemBuilder: (context, index) => _buildTableRow(context, controller.licenses[index], controller),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(BuildContext context, LicenseModel license, LicenseController controller) {
    final c = context.colors;
    final t = context.text;
    void remove() => showConfirmDialog(
      title: 'Remove this device?',
      message: 'The device ${license.deviceModel ?? license.deviceId ?? ''} will no longer be able to sync. '
          'It frees one device slot of the subscription.',
      confirmLabel: 'Remove device',
      onConfirm: () => controller.removeLicense(license),
    );

    return HoverRow(
      onContextMenu: (pos) async {
        final action = await showContextMenuAt<String>(context, pos, [
          const MenuAction('copy', 'Copy device ID', Icons.copy_rounded),
          MenuAction.divider,
          const MenuAction('remove', 'Remove device', Icons.delete_outline_rounded, danger: true),
        ]);
        if (action == 'copy') {
          await Clipboard.setData(ClipboardData(text: license.deviceId ?? ''));
          AppNotify.show('Copied', 'Device ID copied to the clipboard', tone: Tone.success);
        } else if (action == 'remove') {
          remove();
        }
      },
      cells: [
        TCell(
          flex: 3,
          child: Row(
            children: [
              Icon(Icons.smartphone_rounded, size: 18, color: c.textTertiary),
              const SizedBox(width: Space.x3),
              Expanded(
                child: SelectableText(license.deviceId ?? 'Unknown', maxLines: 1, style: t.mono),
              ),
              const SizedBox(width: Space.x4),
            ],
          ),
        ),
        TCell(flex: 2, child: Text(license.deviceModel ?? '—', style: t.body, overflow: TextOverflow.ellipsis)),
        TCell(flex: 2, child: Text(license.formattedSyncDate, style: t.numeric.copyWith(color: c.textSecondary))),
        TCell(flex: 2, child: Text(license.formattedStartDate, style: t.numeric.copyWith(color: c.textSecondary))),
        TCell(
          width: 110,
          child: StatusBadge(
            label: license.isOnline ? 'Online' : 'Offline',
            tone: license.isOnline ? Tone.success : Tone.neutral,
          ),
        ),
        TCell(
          width: 48,
          align: Alignment.centerRight,
          child: AppIconButton(
            icon: Icons.delete_outline_rounded,
            tooltip: 'Remove device',
            color: c.danger,
            onPressed: remove,
          ),
        ),
      ],
    );
  }
}
