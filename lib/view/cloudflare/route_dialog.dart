import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/cloudflare_controller.dart';
import 'package:softel_control/widget/ui/ui.dart';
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
    final c = context.colors;
    final t = context.text;
    return AppDialog(
      title: widget.route == null ? 'Add public hostname' : 'Edit public hostname',
      description: 'Visitors of this address reach the service running on the client PC.',
      width: 540,
      onSubmit: _saving ? null : _submit,
      actions: [
        AppButton(
          label: 'Cancel',
          kind: ButtonKind.ghost,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: widget.route == null ? 'Add hostname' : 'Save changes',
          kind: ButtonKind.primary,
          loading: _saving,
          onPressed: _submit,
        ),
      ],
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LabeledField(
                    label: 'Subdomain',
                    hint: 'e.g. shop',
                    child: TextFormField(
                      controller: _subdomain,
                      autofocus: widget.route == null,
                      style: t.mono,
                      validator: validateSubdomain,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 30, left: Space.x2, right: Space.x2),
                  child: Text('.', style: t.sectionTitle),
                ),
                Expanded(
                  child: LabeledField(
                    label: 'Domain',
                    child: Obx(
                      () => DropdownButtonFormField<String>(
                        style: context.text.body,
                        isDense: true,
                        initialValue: controller.zones.any((z) => z.id == _zoneId) ? _zoneId : null,
                        hint: Text(controller.zones.isEmpty ? 'Loading domains…' : 'Choose a domain'),
                        isExpanded: true,
                        borderRadius: Radii.mdAll,
                        items: [
                          for (final z in controller.zones) DropdownMenuItem(value: z.id, child: Text(z.name)),
                        ],
                        onChanged: (v) => setState(() => _zoneId = v),
                        validator: (v) => v == null ? 'Choose a domain' : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.x5),
            LabeledField(
              label: 'Local service on the client PC',
              hint: 'e.g. http://localhost:8080',
              child: TextFormField(controller: _service, style: t.mono, validator: validateServiceUrl),
            ),
            const SizedBox(height: Space.x5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 10),
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: Radii.smAll,
              ),
              child: Row(
                children: [
                  Icon(Icons.public_rounded, size: 16, color: c.accent),
                  const SizedBox(width: Space.x2),
                  Text('Public address  ', style: t.bodySecondary),
                  Expanded(
                    child: Text(_preview, style: t.mono.copyWith(color: c.accent), overflow: TextOverflow.ellipsis),
                  ),
                ],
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
