import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/widget/ui/ui.dart';
import 'package:softel_control/core/functions/cloudflare_validators.dart';

class CreateTunnelDialog extends StatefulWidget {
  final int? clientId;
  const CreateTunnelDialog({super.key, this.clientId});

  @override
  State<CreateTunnelDialog> createState() => _CreateTunnelDialogState();
}

class _CreateTunnelDialogState extends State<CreateTunnelDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  int? _clientId;
  int? _applicationId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _clientId = widget.clientId;
    _suggestName();
  }

  void _suggestName() {
    final client = Get.find<ClientController>().clients.firstWhereOrNull((c) => c.id == _clientId);
    if (client != null && _name.text.isEmpty) _name.text = suggestTunnelName(client.name);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await Get.find<CloudflareController>()
        .createTunnel(clientId: _clientId!, applicationId: _applicationId, name: _name.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final clients = Get.find<ClientController>().clients;
    final apps = Get.find<ApplicationController>().applications;
    return AppDialog(
      title: 'New Cloudflare tunnel',
      description: 'One tunnel per client PC. You add its public hostnames afterwards.',
      width: 480,
      onSubmit: _saving ? null : _submit,
      actions: [
        AppButton(
          label: 'Cancel',
          kind: ButtonKind.ghost,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        AppButton(label: 'Create tunnel', kind: ButtonKind.primary, loading: _saving, onPressed: _submit),
      ],
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledField(
              label: 'Client',
              child: DropdownButtonFormField<int>(
                style: context.text.body,
                isDense: true,
                initialValue: _clientId,
                hint: const Text('Choose a client'),
                isExpanded: true,
                borderRadius: Radii.mdAll,
                menuMaxHeight: 360,
                items: [for (final c in clients) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (v) => setState(() {
                  _clientId = v;
                  _suggestName();
                }),
                validator: (v) => v == null ? 'Choose a client' : null,
              ),
            ),
            const SizedBox(height: Space.x5),
            LabeledField(
              label: 'Application',
              optional: true,
              child: DropdownButtonFormField<int?>(
                style: context.text.body,
                isDense: true,
                initialValue: _applicationId,
                isExpanded: true,
                borderRadius: Radii.mdAll,
                menuMaxHeight: 360,
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('None')),
                  for (final a in apps) DropdownMenuItem<int?>(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => setState(() => _applicationId = v),
              ),
            ),
            const SizedBox(height: Space.x5),
            LabeledField(
              label: 'Tunnel name',
              hint: 'Unique, e.g. atlas-shop',
              child: TextFormField(
                controller: _name,
                style: context.text.mono,
                validator: validateTunnelName,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.x4),
              InlineAlert(message: _error!),
            ],
          ],
        ),
      ),
    );
  }
}
