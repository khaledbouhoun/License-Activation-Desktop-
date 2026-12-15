import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/application_controller.dart';
import 'package:softel_control/controller/client_controller.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/core/constant/app_theme.dart';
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
    return AlertDialog(
      title: const Text('New Cloudflare tunnel'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _clientId,
                decoration: const InputDecoration(labelText: 'Client'),
                items: [for (final c in clients) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (v) => setState(() {
                  _clientId = v;
                  _suggestName();
                }),
                validator: (v) => v == null ? 'Choose a client' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _applicationId,
                decoration: const InputDecoration(labelText: 'Application (optional)'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('None')),
                  for (final a in apps) DropdownMenuItem<int?>(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => setState(() => _applicationId = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Tunnel name', helperText: 'Unique, e.g. atlas-shop'),
                validator: validateTunnelName,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppTheme.errorRed)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Create'),
        ),
      ],
    );
  }
}
