import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/core/services/anydesk/anydesk_service.dart';
import 'package:softel_control/widget/ui/ui.dart';

Future<void> showAnyDeskConfigDialog() {
  final ctrl = Get.find<AnyDeskController>();
  ctrl.refreshRegistration();
  ctrl.configMessage.value = '';
  ctrl.checks.clear();
  return Get.dialog(const AnyDeskConfigDialog());
}

/// AnyDesk program path, detection, protocol registration and a test.
class AnyDeskConfigDialog extends StatefulWidget {
  const AnyDeskConfigDialog({super.key});

  @override
  State<AnyDeskConfigDialog> createState() => _AnyDeskConfigDialogState();
}

class _AnyDeskConfigDialogState extends State<AnyDeskConfigDialog> {
  final ctrl = Get.find<AnyDeskController>();
  late final TextEditingController pathField = TextEditingController(text: ctrl.executablePath.value);
  late final Worker _sync;

  @override
  void initState() {
    super.initState();
    // Browse and Detect change the saved path: show it in the field.
    _sync = ever<String>(ctrl.executablePath, (p) {
      if (pathField.text != p) pathField.text = p;
    });
  }

  @override
  void dispose() {
    _sync.dispose();
    pathField.dispose();
    super.dispose();
  }

  /// Saves a typed path before acting on it.
  bool _applyTypedPath() {
    final typed = pathField.text.trim();
    if (typed.isEmpty || typed == ctrl.executablePath.value) return true;
    return ctrl.setExecutablePath(typed);
  }

  Future<void> _register() async {
    if (!_applyTypedPath()) return;
    final result = ctrl.register();
    if (result?.status != RegisterStatus.conflict) return;
    await showConfirmDialog(
      title: 'Replace the AnyDesk link?',
      message: 'anydesk:// links open ${result!.existingPath} now. Change them to open ${ctrl.preferredPath}?',
      confirmLabel: 'Replace',
      onConfirm: () => ctrl.register(replace: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return AppDialog(
      title: 'Configure AnyDesk',
      description: 'Choose the AnyDesk program. anydesk:// links are registered for your Windows user only, '
          'without administrator rights.',
      width: 600,
      actions: [
        AppButton(label: 'Test integration', icon: Icons.fact_check_outlined, onPressed: () {
          if (_applyTypedPath()) ctrl.testIntegration();
        }),
        const Spacer(),
        AppButton(label: 'Close', kind: ButtonKind.ghost, onPressed: () => Get.back()),
        Obx(
          () => AppButton(
            label: 'Register protocol',
            icon: Icons.link_rounded,
            kind: ButtonKind.primary,
            loading: ctrl.configBusy.value,
            onPressed: _register,
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LabeledField(
            label: 'AnyDesk program',
            hint: 'Searched in this app\'s folder, Downloads, Desktop and Program Files.',
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: pathField,
                    style: t.mono.copyWith(fontSize: 12.5),
                    onSubmitted: (v) => ctrl.setExecutablePath(v),
                    decoration: InputDecoration(
                      hintText: r'C:\Users\you\Downloads\AnyDesk.exe',
                      hintStyle: t.mono.copyWith(fontSize: 12.5, color: c.textTertiary),
                      contentPadding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: Space.x2),
                AppButton(label: 'Browse…', icon: Icons.folder_open_outlined, onPressed: ctrl.browse),
                const SizedBox(width: Space.x2),
                AppButton(label: 'Detect', icon: Icons.search_rounded, onPressed: ctrl.detect),
              ],
            ),
          ),
          const SizedBox(height: Space.x5),
          Text('Registration', style: t.label),
          const SizedBox(height: Space.x2),
          Obx(() {
            final reg = ctrl.registration.value;
            final (label, tone) = switch (reg.scope) {
              RegistrationScope.currentUser => ('Registered for this user', Tone.success),
              RegistrationScope.machine => ('Registered for all users', Tone.success),
              RegistrationScope.none => ('Not registered', Tone.neutral),
            };
            return Container(
              padding: const EdgeInsets.all(Space.x4),
              decoration: BoxDecoration(
                color: c.surfaceSunken,
                borderRadius: BorderRadius.circular(Radii.md),
                border: Border.all(color: c.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusBadge(label: label, tone: tone),
                      if (reg.isRegistered && !reg.executableExists) ...[
                        const SizedBox(width: Space.x2),
                        const StatusBadge(label: 'Program missing', tone: Tone.warning),
                      ],
                    ],
                  ),
                  const SizedBox(height: Space.x3),
                  KeyValueRow(
                    label: 'Opens',
                    value: reg.executablePath ?? 'Nothing yet',
                    mono: reg.executablePath != null,
                    selectable: true,
                  ),
                ],
              ),
            );
          }),
          Obx(() {
            if (ctrl.checks.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: Space.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Test results', style: t.label),
                  const SizedBox(height: Space.x2),
                  for (final check in ctrl.checks)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            check.ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
                            size: 16,
                            color: check.ok ? c.success : c.danger,
                          ),
                          const SizedBox(width: Space.x2),
                          SizedBox(width: 220, child: Text(check.label, style: t.bodyStrong)),
                          Expanded(child: Text(check.detail, style: t.bodySecondary)),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }),
          Obx(() {
            if (ctrl.configMessage.value.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: Space.x4),
              child: InlineAlert(
                message: ctrl.configMessage.value,
                tone: ctrl.configOk.value ? Tone.success : Tone.danger,
              ),
            );
          }),
        ],
      ),
    );
  }
}
