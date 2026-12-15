import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/subscription_controller.dart';
import 'package:softel_control/data/model/application_model.dart';
import 'package:softel_control/data/model/client_model.dart';
import 'package:softel_control/data/model/subscription_model.dart';
import 'package:softel_control/widget/durationselector.dart';
import 'package:softel_control/widget/text_area_form.dart';
import 'package:softel_control/widget/textfeildform.dart';
import 'package:softel_control/widget/ui/ui.dart';

class AddEditSubscriptionDialog extends StatefulWidget {
  const AddEditSubscriptionDialog({super.key});

  @override
  State<AddEditSubscriptionDialog> createState() => _AddEditSubscriptionDialogState();
}

class _AddEditSubscriptionDialogState extends State<AddEditSubscriptionDialog> {
  final SubscriptionController controller = Get.find();
  final ClientController clientController = Get.find();
  final ApplicationController applicationController = Get.find();
  SubscriptionModel? editableSubscription;
  ClientModel? selectedClient;
  ApplicationModel? selectedApplication;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController maxDevicesController = TextEditingController();
  final TextEditingController noteController = TextEditingController();
  int initialDurationMonths = 6;
  SubscriptionStatus status = SubscriptionStatus.current;
  SubscriptionActive isActive = SubscriptionActive.active;

  @override
  void initState() {
    super.initState();
    controller.selectedTypeApp.value = 1;

    editableSubscription = SubscriptionModel(
      id: 0,
      clientId: 0,
      clientName: '',
      clientEmail: '',
      clientPhone: '',
      applicationId: 0,
      applicationName: '',
      licenseKey: '',
      maxDevices: 0,
      duration: 0,
      startDate: DateTime.now(),
      expiryDate: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isActive: SubscriptionActive.active,
      typeApp: 0,
      licensesCount: 0.obs,
    );
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final subscription = editableSubscription!.copyWith(
        clientId: selectedClient!.id,
        applicationId: selectedApplication!.id,
        maxDevices: int.tryParse(maxDevicesController.text) ?? 5,
        duration: initialDurationMonths,
        isActive: isActive,
        typeApp: controller.selectedTypeApp.value,
        note: noteController.text.isNotEmpty ? noteController.text : null,
      );

      controller.addSubscription(subscription);
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'New subscription',
      description: 'A licence key is generated for the client when you create it.',
      width: 560,
      onSubmit: _submit,
      actions: [
        AppButton(label: 'Cancel', kind: ButtonKind.ghost, onPressed: () => Get.back()),
        AppButton(label: 'Create subscription', kind: ButtonKind.primary, onPressed: _submit),
      ],
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildClientDropdown()),
                const SizedBox(width: Space.x4),
                Expanded(child: _buildApplicationDropdown()),
              ],
            ),
            const SizedBox(height: Space.x5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildTypeAppDropdown()),
                const SizedBox(width: Space.x4),
                Expanded(
                  child: TextFieldFormWidget(
                    label: "Max devices",
                    ctrl: maxDevicesController,
                    isNumeric: true,
                    hint: 'Default 5',
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.x5),
            DurationSelector(
              initialMonths: initialDurationMonths,
              onChanged: (months) {
                initialDurationMonths = months;
              },
            ),
            const SizedBox(height: Space.x5),
            TextAreaFormWidget(label: "Note", ctrl: noteController, optional: true, minLines: 2, maxLines: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildClientDropdown() {
    return LabeledField(
      label: 'Client',
      child: DropdownButtonFormField<ClientModel>(
        style: context.text.body,
        isDense: true,
        hint: const Text('Choose a client'),
        validator: (v) => v == null ? 'Choose a client' : null,
        borderRadius: Radii.mdAll,
        menuMaxHeight: 360,
        isExpanded: true,
        items: clientController.clients.map((client) {
          return DropdownMenuItem(value: client, child: Text(client.name, overflow: TextOverflow.ellipsis));
        }).toList(),
        onChanged: (val) => setState(() => selectedClient = val!),
      ),
    );
  }

  Widget _buildApplicationDropdown() {
    return LabeledField(
      label: 'Application',
      child: DropdownButtonFormField<ApplicationModel>(
        style: context.text.body,
        isDense: true,
        hint: const Text('Choose an application'),
        validator: (v) => v == null ? 'Choose an application' : null,
        borderRadius: Radii.mdAll,
        menuMaxHeight: 360,
        isExpanded: true,
        items: applicationController.applications.map((app) {
          return DropdownMenuItem(value: app, child: Text(app.name, overflow: TextOverflow.ellipsis));
        }).toList(),
        onChanged: (val) => setState(() => selectedApplication = val!),
      ),
    );
  }

  Widget _buildTypeAppDropdown() {
    return LabeledField(
      label: 'Application type',
      child: DropdownButtonFormField<int>(
        style: context.text.body,
        isDense: true,
        initialValue: controller.selectedTypeApp.value,
        borderRadius: Radii.mdAll,
        isExpanded: true,
        items: controller.typeAppList.map<DropdownMenuItem<int>>((app) {
          return DropdownMenuItem<int>(value: app['id'] as int, child: Text(app['name'] as String));
        }).toList(),
        onChanged: (val) {
          setState(() {
            controller.selectedTypeApp.value = val!;
          });
        },
      ),
    );
  }
}
