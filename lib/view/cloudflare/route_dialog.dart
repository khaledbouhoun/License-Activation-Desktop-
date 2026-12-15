import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/core/constant/app_theme.dart';
import 'package:softel_control/core/functions/cloudflare_validators.dart';
import 'package:softel_control/data/model/cloudflare_models.dart';

/// Add a public hostname to the tunnel, or edit one ([route] given).
class RouteDialog extends StatefulWidget {
  final TunnelRoute? route;
  const RouteDialog({super.key, this.route});

  @override
  State<RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends State<RouteDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _subdomain;
  late final TextEditingController _service;
  String? _zoneId;
  bool _saving = false;
  String? _error;
  final controller = Get.find<CloudflareController>();

  @override
  void initState() {
    super.initState();
    _subdomain = TextEditingController(text: widget.route?.subdomain ?? '');
    _service = TextEditingController(text: widget.route?.serviceUrl ?? 'http://localhost:');
    _zoneId = widget.route?.zoneId;
    controller.loadZones().then((_) {
      if (mounted && _zoneId == null && controller.zones.length == 1) {
        setState(() => _zoneId = controller.zones.first.id);
      }
    });
    _subdomain.addListener(() => setState(() {}));
  }

  String get _preview {
    final zone = controller.zones.firstWhereOrNull((z) => z.id == _zoneId)?.name ?? 'domain';
    final sub = _subdomain.text.trim().toLowerCase();
    return 'https://${sub.isEmpty ? '…' : sub}.$zone';
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await controller.saveRoute(
      route: widget.route,
      subdomain: _subdomain.text,
      zoneId: _zoneId!,
      serviceUrl: _service.text,
    );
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
    return AlertDialog(
      title: Text(widget.route == null ? 'Add public hostname' : 'Edit public hostname'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _subdomain,
                      decoration: const InputDecoration(labelText: 'Subdomain', helperText: 'e.g. shop'),
                      validator: validateSubdomain,
                    ),
                  ),
                  const Padding(padding: EdgeInsets.only(top: 20, left: 6, right: 6), child: Text('.')),
                  Expanded(
                    child: Obx(
                      () => DropdownButtonFormField<String>(
                        initialValue: controller.zones.any((z) => z.id == _zoneId) ? _zoneId : null,
                        decoration: const InputDecoration(labelText: 'Domain'),
                        items: [
                          for (final z in controller.zones) DropdownMenuItem(value: z.id, child: Text(z.name)),
                        ],
                        onChanged: (v) => setState(() => _zoneId = v),
                        validator: (v) => v == null ? 'Choose a domain' : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _service,
                decoration: const InputDecoration(
                  labelText: 'Local service on the client PC',
                  helperText: 'e.g. http://localhost:8080',
                ),
                validator: validateServiceUrl,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Public address: $_preview', style: const TextStyle(color: AppTheme.primaryBlue)),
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
              : const Text('Save'),
        ),
      ],
    );
  }
}
