import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Single-line form field with its label above the input.
class TextFieldFormWidget extends StatelessWidget {
  const TextFieldFormWidget({
    super.key,
    required this.label,
    required this.ctrl,
    this.isNumeric = false,
    this.validator,
    this.maxLength,
    this.isReadOnly = false,
    this.hint,
    this.autofocus = false,
  });
  final String label;
  final TextEditingController ctrl;
  final bool isNumeric;
  final String? Function(String?)? validator;
  final int? maxLength;
  final bool isReadOnly;
  final String? hint;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LabeledField(
      label: label,
      child: TextFormField(
        controller: ctrl,
        validator: validator,
        maxLength: maxLength,
        readOnly: isReadOnly,
        autofocus: autofocus,
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          isNumeric
              ? FilteringTextInputFormatter.digitsOnly
              : FilteringTextInputFormatter.deny(RegExp(r'[^a-zA-Z0-9@. ]')),
        ],
        style: context.text.body.copyWith(color: isReadOnly ? c.textSecondary : c.textPrimary),
        mouseCursor: isReadOnly ? SystemMouseCursors.basic : null,
        decoration: InputDecoration(
          hintText: hint,
          fillColor: isReadOnly ? c.canvas : null,
          suffixIcon: isReadOnly ? const Icon(Icons.lock_outline_rounded, size: 15) : null,
        ),
      ),
    );
  }
}
