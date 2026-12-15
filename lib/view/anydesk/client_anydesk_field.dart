import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/view/anydesk/anydesk_connect_panel.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// The client's AnyDesk ID (remembered on this PC) and an Open AnyDesk
/// button. Used in the tunnel install steps.
class ClientAnyDeskField extends StatefulWidget {
  const ClientAnyDeskField({super.key, required this.clientId});
  final int clientId;

  @override
  State<ClientAnyDeskField> createState() => _ClientAnyDeskFieldState();
}

class _ClientAnyDeskFieldState extends State<ClientAnyDeskField> {
  final ctrl = Get.find<AnyDeskController>();
  late final TextEditingController field =
      TextEditingController(text: groupAnyDeskId(ctrl.clientAnyDeskId(widget.clientId)));
  String? error;

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final invalid = ctrl.saveClientAnyDeskId(widget.clientId, field.text);
    if (field.text.trim().isEmpty) {
      setState(() => error = 'Enter the AnyDesk ID of the client PC');
      return;
    }
    setState(() => error = invalid);
    if (invalid != null) return;
    await ctrl.connect(field.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                key: const Key('client-anydesk-id'),
                controller: field,
                style: t.mono,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9 \-]')),
                  LengthLimitingTextInputFormatter(16),
                ],
                onChanged: (_) {
                  if (error != null) setState(() => error = null);
                },
                onSubmitted: (_) => _open(),
                decoration: InputDecoration(
                  hintText: 'Client AnyDesk ID',
                  hintStyle: t.body.copyWith(color: c.textTertiary),
                  errorText: error,
                  isDense: true,
                  prefixIcon: const Icon(Icons.desktop_windows_outlined, size: 16),
                  contentPadding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: Space.x2),
            Obx(
              () => AppButton(
                key: const Key('client-anydesk-open'),
                label: 'Open AnyDesk',
                icon: Icons.support_agent_outlined,
                loading: ctrl.busy,
                onPressed: ctrl.busy ? null : _open,
              ),
            ),
          ],
        ),
        Obx(() {
          final s = ctrl.state.value;
          if (s == AnyDeskState.ready) {
            return Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Text('The ID is remembered for this client on this PC.', style: t.caption),
            );
          }
          final (label, tone, _) = anyDeskStateStyle(s);
          return Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: Row(
              children: [
                StatusBadge(label: label, tone: tone),
                const SizedBox(width: Space.x2),
                Expanded(child: Text(ctrl.message.value, style: t.caption)),
              ],
            ),
          );
        }),
      ],
    );
  }
}
