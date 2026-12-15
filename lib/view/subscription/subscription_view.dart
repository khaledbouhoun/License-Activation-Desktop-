import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/data/model/application_model.dart';
import 'package:softel_control/data/model/client_model.dart';
import 'package:softel_control/data/model/subscription_model.dart';
import 'package:softel_control/view/subscription/add_subscription_dialog.dart';
import 'package:softel_control/view/subscription/edit_subscription_dialog.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Colour meaning of a subscription status, shared with other screens.
Tone subscriptionTone(SubscriptionStatus status) => switch (status) {
  SubscriptionStatus.current => Tone.success,
  SubscriptionStatus.warning => Tone.warning,
  SubscriptionStatus.expired => Tone.danger,
};

String subscriptionStatusLabel(SubscriptionStatus status) => switch (status) {
  SubscriptionStatus.current => 'Current',
  SubscriptionStatus.warning => 'Expiring soon',
  SubscriptionStatus.expired => 'Expired',
};

enum _RowAction { edit, renew, copyKey, activationEmail, emailReminder, whatsappReminder, licences, delete }

class SubscriptionView extends GetView<SubscriptionController> {
  const SubscriptionView({super.key});

  static const double _tableMinWidth = 1040;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value && controller.subscriptions.isEmpty) {
        return const LoadingState(label: 'Loading subscriptions…');
      }

      return Column(
        children: [
          RefreshBar(active: controller.isLoading.value),
          Expanded(
            child: PageScaffold(
              header: _buildHeader(context),
              toolbar: _buildToolbar(context),
              child: Column(
                children: [
                  _buildSelectionBar(context),
                  Expanded(child: _buildTable(context)),
                  const SizedBox(height: Space.x3),
                  _buildPagination(),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  // ─── Header ─────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    final count = controller.filteredSubscriptions.length;
    final selected = controller.selectedIds.length;
    final target = selected > 0
        ? 'Sends to the $selected selected subscription${selected == 1 ? '' : 's'}'
        : 'Sends to every expiring or expired subscription in this list';
    return PageHeader(
      title: 'Subscriptions',
      subtitle: '$count subscription${count == 1 ? '' : 's'} in this view',
      actions: [
        AppButton(
          label: 'Email reminders',
          icon: Icons.mail_outline_rounded,
          tooltip: target,
          loading: controller.isLoadingSend.value,
          onPressed: controller.sendBulkEmail,
        ),
        AppButton(
          label: 'WhatsApp reminders',
          leading: const FaIcon(FontAwesomeIcons.whatsapp, size: 15),
          tooltip: target,
          onPressed: controller.sendBulkWhatsApp,
        ),
        AppButton(
          label: 'New subscription',
          icon: Icons.add_rounded,
          kind: ButtonKind.primary,
          onPressed: () => Get.dialog(const AddEditSubscriptionDialog()),
        ),
      ],
    );
  }

  // ─── Toolbar ────────────────────────────────────────────────────────────────

  Widget _buildToolbar(BuildContext context) {
    final years = controller.years.toList();
    if (!years.contains(controller.selectedYear.value)) years.insert(0, controller.selectedYear.value);
    final clients = controller.clientController.clients;
    final apps = controller.applicationController.applications;

    return Wrap(
      spacing: Space.x2,
      runSpacing: Space.x2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedTabs<String>(
          value: controller.filterStatus.value,
          onChanged: controller.changeFilterStatus,
          segments: const [
            Segment('All', 'All'),
            Segment('current', 'Current', tone: Tone.success),
            Segment('warning', 'Expiring soon', tone: Tone.warning),
            Segment('expired', 'Expired', tone: Tone.danger),
          ],
        ),
        SearchField(
          hint: 'Search client, key, app or note',
          width: 240,
          initialValue: controller.searchQuery.value,
          onChanged: controller.changeSearch,
        ),
        ToolbarSelect<int>(
          value: controller.selectedYear.value,
          icon: Icons.calendar_today_outlined,
          tooltip: 'Year the subscription was created',
          minWidth: 100,
          options: [for (final y in years) SelectOption(y, '$y')],
          onChanged: (value) {
            if (value == null) return;
            controller.selectedYear.value = value;
            controller.applyFilters();
          },
        ),
        ToolbarSelect<ClientModel?>(
          value: clients.contains(controller.clientSelcted.value) ? controller.clientSelcted.value : null,
          icon: Icons.person_outline_rounded,
          options: [
            const SelectOption<ClientModel?>(null, 'All clients'),
            for (final c in clients) SelectOption<ClientModel?>(c, c.name),
          ],
          onChanged: (value) => controller.clientSelcted.value = value,
        ),
        ToolbarSelect<ApplicationModel?>(
          value: apps.contains(controller.applicationSelcted.value) ? controller.applicationSelcted.value : null,
          icon: Icons.widgets_outlined,
          options: [
            const SelectOption<ApplicationModel?>(null, 'All applications'),
            for (final a in apps) SelectOption<ApplicationModel?>(a, a.name),
          ],
          onChanged: (value) => controller.applicationSelcted.value = value,
        ),
        ToolbarSelect<String>(
          value: controller.sortBy.value,
          icon: Icons.sort_rounded,
          options: const [
            SelectOption('date', 'Newest first'),
            SelectOption('expiry', 'Expiring first'),
            SelectOption('name', 'Client name'),
          ],
          onChanged: (value) {
            if (value != null) controller.changeSortBy(value);
          },
        ),
      ],
    );
  }

  Widget _buildSelectionBar(BuildContext context) {
    final c = context.colors;
    final n = controller.selectedIds.length;
    return AnimatedSize(
      duration: Motion.base,
      curve: Motion.curve,
      alignment: Alignment.topCenter,
      child: n == 0
          ? const SizedBox(width: double.infinity)
          : Container(
              margin: const EdgeInsets.only(bottom: Space.x3),
              padding: const EdgeInsets.only(left: Space.x4, right: Space.x2),
              height: 40,
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: Radii.smAll,
                border: Border.all(color: c.accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_box_rounded, size: 16, color: c.accent),
                  const SizedBox(width: Space.x2),
                  Text('$n selected', style: context.text.bodyStrong),
                  const SizedBox(width: Space.x3),
                  Expanded(
                    child: Text(
                      'Email and WhatsApp reminders go to the selected subscriptions only.',
                      style: context.text.bodySecondary,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  AppButton(
                    label: 'Clear selection',
                    kind: ButtonKind.ghost,
                    onPressed: () => controller.selectAll(false),
                  ),
                ],
              ),
            ),
    );
  }

  // ─── Table ──────────────────────────────────────────────────────────────────

  Widget _buildTable(BuildContext context) {
    final subscriptions = controller.getPaginatedSubscriptions();
    final allSelected = controller.selectedIds.length == subscriptions.length && controller.selectedIds.isNotEmpty;

    return TableFrame(
      minWidth: _tableMinWidth,
      child: Column(
        children: [
          TableHeaderRow(
            cells: [
              TCell(
                width: 36,
                child: Tooltip(
                  message: allSelected ? 'Unselect this page' : 'Select this page',
                  child: Checkbox(
                    value: allSelected,
                    onChanged: subscriptions.isEmpty ? null : (val) => controller.selectAll(val ?? false),
                  ),
                ),
              ),
              const TCell(flex: 3, child: Text('Client')),
              const TCell(width: 226, child: Text('Licence key')),
              const TCell(width: 66, child: Text('Devices')),
              const TCell(width: 150, child: Text('Expires')),
              const TCell(flex: 2, child: Text('Note')),
              const TCell(width: 70, child: Text('Enabled')),
              const TCell(width: 122, child: Text('Status')),
              const TCell(width: 100, child: SizedBox()),
            ],
          ),
          Expanded(
            child: subscriptions.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: controller.subscriptions.isEmpty ? 'No subscriptions yet' : 'No subscriptions match these filters',
                    message: controller.subscriptions.isEmpty
                        ? 'Create a subscription to generate a licence key for a client.'
                        : 'Try another status, year, client or search.',
                    action: controller.subscriptions.isEmpty
                        ? AppButton(
                            label: 'New subscription',
                            icon: Icons.add_rounded,
                            kind: ButtonKind.primary,
                            onPressed: () => Get.dialog(const AddEditSubscriptionDialog()),
                          )
                        : null,
                  )
                : Scrollbar(
                    child: ListView.builder(
                      itemCount: subscriptions.length,
                      itemBuilder: (context, index) => _SubscriptionRow(
                        key: ValueKey(subscriptions[index].id),
                        subscription: subscriptions[index],
                        controller: controller,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination() {
    return TablePager(
      page: controller.currentPage.value,
      pageCount: controller.totalPages.value,
      totalItems: controller.filteredSubscriptions.length,
      perPage: controller.itemsPerPage,
      onPage: controller.changePage,
    );
  }
}

class _SubscriptionRow extends StatelessWidget {
  const _SubscriptionRow({super.key, required this.subscription, required this.controller});

  final SubscriptionModel subscription;
  final SubscriptionController controller;

  String get _typeName =>
      (controller.typeAppList.firstWhereOrNull((m) => m['id'] == subscription.typeApp)?['name'] as String?) ?? '';

  List<MenuAction<_RowAction>?> get _actions => [
    const MenuAction(_RowAction.edit, 'Edit', Icons.edit_outlined),
    const MenuAction(_RowAction.renew, 'Renew (duplicate)', Icons.autorenew_rounded),
    const MenuAction(_RowAction.copyKey, 'Copy licence key', Icons.copy_rounded),
    const MenuAction(_RowAction.activationEmail, 'Send activation email', Icons.forward_to_inbox_outlined),
    MenuAction.divider,
    const MenuAction(_RowAction.emailReminder, 'Send email reminder', Icons.mail_outline_rounded),
    const MenuAction(
      _RowAction.whatsappReminder,
      'Send WhatsApp reminder',
      Icons.chat_outlined,
      iconWidget: FaIcon(FontAwesomeIcons.whatsapp, size: 15),
    ),
    MenuAction.divider,
    MenuAction(
      _RowAction.licences,
      'Open licences',
      Icons.devices_outlined,
      enabled: subscription.licensesCount.value != 0,
    ),
    MenuAction.divider,
    const MenuAction(_RowAction.delete, 'Delete', Icons.delete_outline_rounded, danger: true),
  ];

  void _run(_RowAction action) {
    switch (action) {
      case _RowAction.edit:
        Get.dialog(EditSubscriptionDialog(subscription: subscription, isDuplicate: false));
      case _RowAction.renew:
        Get.dialog(EditSubscriptionDialog(subscription: subscription, isDuplicate: true));
      case _RowAction.copyKey:
        controller.copyLicenseKey(subscription.licenseKey);
      case _RowAction.activationEmail:
        controller.sendEmailCreationSubscribe(subscription);
      case _RowAction.emailReminder:
        controller.sendEmailReminder(subscription);
      case _RowAction.whatsappReminder:
        controller.sendWhatsAppReminder(subscription);
      case _RowAction.licences:
        if (subscription.licensesCount.value != 0) controller.openLicenses(subscription);
      case _RowAction.delete:
        showConfirmDialog(
          title: 'Delete this subscription?',
          message:
              'The licence key ${subscription.licenseKey} of ${subscription.clientName} stops working on every device. '
              'This cannot be undone.',
          confirmLabel: 'Delete subscription',
          onConfirm: () => controller.deleteSubscription(subscription),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final tone = subscriptionTone(subscription.status);

    return Obx(() {
      final selected = controller.isSelected(subscription.id);
      final hasLicences = subscription.licensesCount.value != 0;
      return HoverRow(
        selected: selected,
        minHeight: 60,
        onContextMenu: (pos) async {
          final action = await showContextMenuAt(context, pos, _actions);
          if (action != null) _run(action);
        },
        cells: [
          TCell(
            width: 36,
            child: Checkbox(value: selected, onChanged: (_) => controller.toggleSelection(subscription.id)),
          ),
          // Client
          TCell(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(right: Space.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(subscription.clientName, style: t.bodyStrong, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(subscription.applicationName, style: t.caption, overflow: TextOverflow.ellipsis),
                      ),
                      if (_typeName.isNotEmpty && _typeName != 'None') ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            border: Border.all(color: c.border),
                            borderRadius: BorderRadius.circular(Radii.xs),
                          ),
                          child: Text(_typeName, style: t.caption.copyWith(fontSize: 11)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Licence key
          TCell(
            width: 226,
            child: Row(
              children: [
                Flexible(
                  child: SelectableText(subscription.licenseKey, style: t.mono, maxLines: 1),
                ),
                const SizedBox(width: Space.x1),
                AppIconButton(
                  icon: Icons.copy_rounded,
                  size: 15,
                  tooltip: 'Copy licence key',
                  onPressed: () => controller.copyLicenseKey(subscription.licenseKey),
                ),
                AppIconButton(
                  icon: Icons.forward_to_inbox_outlined,
                  size: 16,
                  tooltip: 'Send activation email',
                  onPressed: () => controller.sendEmailCreationSubscribe(subscription),
                ),
              ],
            ),
          ),
          // Devices
          TCell(
            width: 66,
            child: Text(
              '${subscription.licensesCount.value} / ${subscription.maxDevices}',
              style: t.numeric.copyWith(color: hasLicences ? c.textPrimary : c.textSecondary),
            ),
          ),
          // Expiry
          TCell(
            width: 150,
            child: Padding(padding: const EdgeInsets.only(right: Space.x3), child: _ExpiryCell(subscription: subscription, tone: tone)),
          ),
          // Note
          TCell(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: Space.x3),
              child: (subscription.note ?? '').isEmpty
                  ? Text('—', style: t.caption)
                  : Tooltip(
                      message: subscription.note!,
                      waitDuration: const Duration(milliseconds: 600),
                      child: Text(
                        subscription.note!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySecondary.copyWith(fontSize: 13),
                      ),
                    ),
            ),
          ),
          // Enabled
          TCell(width: 70, child: _ActiveSwitch(subscription: subscription, controller: controller)),
          // Status
          TCell(
            width: 122,
            child: StatusBadge(label: subscriptionStatusLabel(subscription.status), tone: tone),
          ),
          // Actions
          TCell(
            width: 100,
            align: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIconButton(
                  icon: Icons.autorenew_rounded,
                  tooltip: 'Renew (duplicate)',
                  onPressed: () => _run(_RowAction.renew),
                ),
                MoreMenuButton<_RowAction>(actions: _actions, onSelected: _run),
                AppIconButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: hasLicences ? 'Open licences' : 'No device activated yet',
                  color: hasLicences ? c.accent : null,
                  onPressed: hasLicences ? () => controller.openLicenses(subscription) : null,
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// Expiry date with a thin meter of the time left in the subscription period.
class _ExpiryCell extends StatelessWidget {
  const _ExpiryCell({required this.subscription, required this.tone});
  final SubscriptionModel subscription;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final expiry = subscription.expiryDate;
    if (expiry == null) {
      return Text('Not activated yet', style: t.bodySecondary);
    }

    double? fraction;
    final start = subscription.startDate;
    if (start != null) {
      final total = expiry.difference(start).inDays;
      if (total > 0) fraction = (subscription.daysUntilExpiry / total).clamp(0.0, 1.0);
    }
    final days = subscription.daysUntilExpiry;
    final left = days > 0 ? '$days day${days == 1 ? '' : 's'} left' : 'Expired';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(DateFormat('dd MMM yyyy').format(expiry), style: t.numeric),
        const SizedBox(height: 5),
        Row(
          children: [
            if (fraction != null) ...[
              SizedBox(
                width: 56,
                height: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Stack(
                    children: [
                      Container(color: c.border),
                      FractionallySizedBox(
                        widthFactor: fraction,
                        child: Container(color: c.toneColor(tone)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.x2),
            ],
            Flexible(
              child: Text(
                left,
                overflow: TextOverflow.ellipsis,
                style: t.caption.copyWith(color: c.toneColor(tone), fontFeatures: Fonts.tabular),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Enables or disables a subscription in place (no reload of the list).
class _ActiveSwitch extends StatelessWidget {
  const _ActiveSwitch({required this.subscription, required this.controller});
  final SubscriptionModel subscription;
  final SubscriptionController controller;

  @override
  Widget build(BuildContext context) {
    RxBool isActive = (subscription.isActive == SubscriptionActive.active).obs;
    return Obx(
      () => Tooltip(
        message: isActive.value ? 'Disable this subscription' : 'Enable this subscription',
        child: SizedBox(
          width: 40,
          height: 24,
          child: FittedBox(
            fit: BoxFit.contain,
            child: Switch(
              value: isActive.value,
              onChanged: (value) {
                isActive.value = !isActive.value;
                controller.editSubscription(
                  subscription.copyWith(isActive: value ? SubscriptionActive.active : SubscriptionActive.inactive),
                  loadSubscription: false,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
