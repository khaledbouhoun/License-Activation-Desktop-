import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/data/model/application_model.dart';
import 'package:softel_control/widget/textfeildform.dart';
import 'package:softel_control/widget/ui/ui.dart';

class AddEditApplicationDialog extends StatefulWidget {
  final ApplicationModel? application;

  const AddEditApplicationDialog({super.key, this.application});

  @override
  State<AddEditApplicationDialog> createState() =>
      _AddEditApplicationDialogState();
}

class _AddEditApplicationDialogState extends State<AddEditApplicationDialog> {
  final ApplicationController controller = Get.find();
  late ApplicationModel editableApplication;
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    editableApplication =
        widget.application ??
        ApplicationModel(id: 0, name: '', createdAt: DateTime.now());

    nameController.text = editableApplication.name;
  }

  void _submit() {
    if (formKey.currentState!.validate()) {
      final updatedApplication = editableApplication.copyWith(name: nameController.text);

      if (widget.application == null) {
        controller.addApplication(updatedApplication);
      } else {
        controller.editApplication(updatedApplication);
      }
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.application == null;
    return AppDialog(
      title: isNew ? 'New application' : 'Rename application',
      width: 440,
      onSubmit: _submit,
      actions: [
        AppButton(label: 'Cancel', kind: ButtonKind.ghost, onPressed: () => Get.back()),
        AppButton(label: isNew ? 'Add application' : 'Save changes', kind: ButtonKind.primary, onPressed: _submit),
      ],
      child: Form(
        key: formKey,
        child: TextFieldFormWidget(
          label: "Application name",
          ctrl: nameController,
          autofocus: true,
          validator: (value) {
            if (value!.isEmpty) {
              return 'Application name is required';
            }
            return null;
          },
        ),
      ),
    );
  }
}
