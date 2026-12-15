import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/data/model/subscription_model.dart';
import 'package:softel_control/widget/durationselector.dart';
import 'package:softel_control/widget/textfeildform.dart';
import 'package:softel_control/widget/text_area_form.dart';
import 'package:softel_control/widget/ui/ui.dart';

class EditSubscriptionDialog extends StatefulWidget {
  final SubscriptionModel subscription;
  final bool isDuplicate;

  const EditSubscriptionDialog({super.key, required this.subscription, required this.isDuplicate});

  @override
  State<EditSubscriptionDialog> createState() => _EditSubscriptionDialogState();
}

class _EditSubscriptionDialogState extends State<EditSubscriptionDialog> {
  final SubscriptionController controller = Get.find();
  final ClientController clientController = Get.find();
  final ApplicationController applicationController = Get.find();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController maxDevicesController = TextEditingController();
  final TextEditingController noteController = TextEditingController();
  int initialDurationMonths = 6;
  int selectedTypeApp = 0;
  SubscriptionStatus status = SubscriptionStatus.current;
  SubscriptionActive isActive = SubscriptionActive.active;

  @override
  void initState() {
    super.initState();
    selectedTypeApp = widget.subscription.typeApp;
    status = widget.subscription.status;
    isActive = widget.subscription.isActive;
    maxDevicesController.text = widget.subscription.maxDevices.toString();
    noteController.text = widget.subscription.note ?? '';
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final subscription = widget.subscription.copyWith(
        clientId: widget.subscription.clientId,
        applicationId: widget.subscription.applicationId,
        maxDevices: int.tryParse(maxDevicesController.text) ?? 1,
        duration: initialDurationMonths,
        isActive: isActive,
        note: noteController.text.isNotEmpty ? noteController.text : widget.subscription.note,
      );

      Get.back();
      if (widget.isDuplicate) {
        await controller.addSubscription(subscription);
      } else {
        await controller.editSubscription(subscription);
      }
    }
  }

  String get _typeName {
    final i = controller.typeAppList.indexWhere((map) => map['id'] == widget.subscription.typeApp);
    return i < 0 ? '—' : controller.typeAppList[i]['name'] as String;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final s = widget.subscription;
    return AppDialog(
      title: widget.isDuplicate ? 'Renew subscription' : 'Edit subscription',
      description: widget.isDuplicate
          ? 'Creates a new subscription with a new licence key for the same client and application.'
          : 'Only the note can be changed. To change devices or duration, renew the subscription.',
      width: 560,
      onSubmit: _submit,
      actions: [
        AppButton(label: 'Cancel', kind: ButtonKind.ghost, onPressed: () => Get.back()),
        AppButton(
          label: widget.isDuplicate ? 'Create renewal' : 'Save changes',
          kind: ButtonKind.primary,
          onPressed: _submit,
        ),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // What this subscription is for (cannot change)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x2),
              decoration: BoxDecoration(
                color: c.surfaceSunken,
                borderRadius: Radii.smAll,
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  KeyValueRow(label: 'Client', value: s.clientName),
                  KeyValueRow(label: 'Application', value: s.applicationName),
                  KeyValueRow(label: 'Application type', value: _typeName),
                  if (!widget.isDuplicate) KeyValueRow(label: 'Licence key', value: s.licenseKey, mono: true, selectable: true),
                ],
              ),
            ),
            const SizedBox(height: Space.x5),
            SizedBox(
              width: 240,
              child: TextFieldFormWidget(
                label: "Max devices",
                ctrl: maxDevicesController,
                isNumeric: true,
                isReadOnly: !widget.isDuplicate,
              ),
            ),
            const SizedBox(height: Space.x5),
            DurationSelector(
              initialMonths: initialDurationMonths,
              onChanged: (months) {
                initialDurationMonths = months;
              },
              isReadOnly: !widget.isDuplicate,
            ),
            const SizedBox(height: Space.x5),
            TextAreaFormWidget(label: "Note", ctrl: noteController, optional: true, minLines: 2, maxLines: 4),
            const SizedBox(height: Space.x4),
            Row(
              children: [
                Switch(
                  value: isActive == SubscriptionActive.active,
                  onChanged: widget.isDuplicate
                      ? (val) => setState(() => isActive = val ? SubscriptionActive.active : SubscriptionActive.inactive)
                      : null,
                ),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Enabled', style: t.bodyStrong),
                      Text(
                        widget.isDuplicate
                            ? 'Disabled subscriptions cannot activate devices.'
                            : 'Use the switch in the list to enable or disable it.',
                        style: t.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
