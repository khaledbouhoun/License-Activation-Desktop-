import 'package:flutter/material.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Multi-line text area for notes, label above.
class TextAreaFormWidget extends StatelessWidget {
  const TextAreaFormWidget({
    super.key,
    required this.label,
    required this.ctrl,
    this.maxLength,
    this.validator,
    this.maxLines = 5,
    this.minLines = 3,
    this.isReadOnly = false,
    this.hint,
    this.optional = false,
  });

  final String label;
  final TextEditingController ctrl;
  final int? maxLength;
  final String? Function(String?)? validator;
  final int maxLines;
  final int minLines;
  final bool isReadOnly;
  final String? hint;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      optional: optional,
      child: TextFormField(
        controller: ctrl,
        validator: validator,
        maxLength: maxLength,
        readOnly: isReadOnly,
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        maxLines: maxLines,
        minLines: minLines,
        expands: false,
        style: context.text.body,
        decoration: InputDecoration(hintText: hint),
      ),
    );
  }
}
