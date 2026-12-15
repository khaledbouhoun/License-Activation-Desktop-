import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/data/model/client_model.dart';
import 'package:softel_control/widget/textfeildform.dart';
import 'package:softel_control/widget/ui/ui.dart';

class AddEditClientDialog extends StatefulWidget {
  final ClientModel? client;

  const AddEditClientDialog({super.key, this.client});

  @override
  State<AddEditClientDialog> createState() => _AddEditClientDialogState();
}

class _AddEditClientDialogState extends State<AddEditClientDialog> {
  final ClientController controller = Get.find();
  late ClientModel editableClient;
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController clientNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // If editing, use existing client; otherwise create new one
    editableClient =
        widget.client ??
        ClientModel(
          id: 0,
          name: '',
          email: '',
          phone: '',
          address: '',
          createdAt: DateTime.now(),
        );

    // Populate text fields
    clientNameController.text = editableClient.name;
    emailController.text = editableClient.email;
    phoneController.text = editableClient.phone;
    addressController.text = editableClient.address;
  }

  void _submit() {
    if (formKey.currentState!.validate()) {
      final updatedClient = editableClient.copyWith(
        name: clientNameController.text,
        email: emailController.text,
        phone: phoneController.text,
        address: addressController.text,
      );

      if (widget.client == null) {
        controller.addClient(updatedClient);
      } else {
        controller.editClient(updatedClient);
      }

      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.client == null;
    return AppDialog(
      title: isNew ? 'New client' : 'Edit client',
      description: isNew ? 'Email and phone are used for activation emails and renewal reminders.' : null,
      width: 520,
      onSubmit: _submit,
      actions: [
        AppButton(label: 'Cancel', kind: ButtonKind.ghost, onPressed: () => Get.back()),
        AppButton(label: isNew ? 'Add client' : 'Save changes', kind: ButtonKind.primary, onPressed: _submit),
      ],
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFieldFormWidget(
              label: "Client name",
              ctrl: clientNameController,
              autofocus: true,
              validator: (value) {
                if (value!.isEmpty) {
                  return 'Client name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: Space.x5),
            TextFieldFormWidget(label: "Email", ctrl: emailController, hint: 'name@example.com'),
            const SizedBox(height: Space.x5),
            TextFieldFormWidget(
              label: "Phone (WhatsApp)",
              ctrl: phoneController,
              hint: 'Digits only, with country code',
              validator: (value) {
                if (value!.length > 15) {
                  return 'Phone number must be less than 15 characters';
                }
                return null;
              },
              isNumeric: true,
            ),
            const SizedBox(height: Space.x5),
            TextFieldFormWidget(label: "Address", ctrl: addressController),
          ],
        ),
      ),
    );
  }
}
