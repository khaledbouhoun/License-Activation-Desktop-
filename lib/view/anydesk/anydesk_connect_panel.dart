import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:softel_control/controller/anydesk_controller.dart';
import 'package:softel_control/view/anydesk/anydesk_config_dialog.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Label and tone for each AnyDesk state.
(String, Tone, IconData) anyDeskStateStyle(AnyDeskState s) => switch (s) {
      AnyDeskState.ready => ('Ready', Tone.neutral, Icons.check_circle_outline_rounded),
      AnyDeskState.configuring => ('Configuring', Tone.info, Icons.tune_rounded),
      AnyDeskState.opening => ('Opening AnyDesk', Tone.accent, Icons.open_in_new_rounded),
      AnyDeskState.waitingForAuthorization => ('Waiting for user authorization', Tone.warning, Icons.hourglass_top_rounded),
      AnyDeskState.error => ('Error', Tone.danger, Icons.error_outline_rounded),
    };

/// AnyDesk ID field, Connect and Configure buttons, and the status line.
/// Used on the Remote support page and in the client's Connect dialog.
class AnyDeskConnectPanel extends StatelessWidget {
  const AnyDeskConnectPanel({super.key, this.showRecent = true, this.autofocus = false});

  final bool showRecent;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AnyDeskController>();
    final c = context.colors;
    final t = context.text;

    final field = Obx(
      () => TextField(
        controller: ctrl.idController,
        autofocus: autofocus,
        enabled: !ctrl.busy,
        style: t.mono.copyWith(fontSize: 15, letterSpacing: 0.5),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9 \-]')),
          LengthLimitingTextInputFormatter(16),
        ],
        onChanged: (_) => ctrl.clearIdError(),
        onSubmitted: (_) => ctrl.connect(),
        decoration: InputDecoration(
          hintText: '123 456 789',
          hintStyle: t.mono.copyWith(fontSize: 15, color: c.textTertiary),
          prefixIcon: const Icon(Icons.desktop_windows_outlined, size: 17),
          errorText: ctrl.idError.value,
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 12),
        ),
      ),
    );

    final connect = Obx(
      () => AppButton(
        label: 'Connect via AnyDesk',
        icon: Icons.cast_connected_outlined,
        kind: ButtonKind.primary,
        loading: ctrl.busy,
        onPressed: ctrl.busy ? null : () => ctrl.connect(),
      ),
    );
    final configure = AppButton(
      label: 'Configure AnyDesk',
      icon: Icons.settings_outlined,
      onPressed: () => showAnyDeskConfigDialog(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LabeledField(
          label: 'AnyDesk ID',
          hint: 'The number shown in AnyDesk on the client PC, under "This desk".',
          child: field,
        ),
        const SizedBox(height: Space.x4),
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 420
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [connect, const SizedBox(height: Space.x2), configure],
                )
              : Row(children: [connect, const SizedBox(width: Space.x2), configure]),
        ),
        const SizedBox(height: Space.x5),
        const AnyDeskStatusLine(),
        if (showRecent)
          Obx(() {
            if (ctrl.recentIds.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: Space.x5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Recent', style: t.label),
                  const SizedBox(height: Space.x2),
                  Wrap(
                    spacing: Space.x2,
                    runSpacing: Space.x2,
                    children: [
                      for (final id in ctrl.recentIds) _RecentChip(id: id, ctrl: ctrl),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

/// Status badge plus a sentence on what is happening.
class AnyDeskStatusLine extends StatelessWidget {
  const AnyDeskStatusLine({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AnyDeskController>();
    final c = context.colors;
    final t = context.text;
    return Obx(() {
      final (label, tone, _) = anyDeskStateStyle(ctrl.state.value);
      final reg = ctrl.registration.value;
      final idle = ctrl.state.value == AnyDeskState.ready;
      final detail = idle
          ? (reg.isUsable
              ? 'AnyDesk is set up. Connect opens it directly.'
              : 'AnyDesk will be set up automatically on the first connect.')
          : ctrl.message.value;
      return Container(
        padding: const EdgeInsets.all(Space.x3),
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: c.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            StatusBadge(label: label, tone: tone),
            const SizedBox(width: Space.x3),
            Expanded(child: Text(detail, style: t.bodySecondary)),
            if (ctrl.state.value == AnyDeskState.waitingForAuthorization || ctrl.state.value == AnyDeskState.error)
              AppButton(label: 'Done', kind: ButtonKind.ghost, onPressed: ctrl.reset),
          ],
        ),
      );
    });
  }
}

class _RecentChip extends StatelessWidget {
  const _RecentChip({required this.id, required this.ctrl});
  final String id;
  final AnyDeskController ctrl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => GestureDetector(
        onTap: () => ctrl.idController.text = id,
        onDoubleTap: () => ctrl.connect(id),
        onSecondaryTapUp: (d) async {
          final v = await showContextMenuAt<int>(context, d.globalPosition, const [
            MenuAction(0, 'Connect', Icons.cast_connected_outlined),
            MenuAction(1, 'Remove from recent', Icons.close_rounded),
          ]);
          if (v == 0) ctrl.connect(id);
          if (v == 1) ctrl.forgetRecent(id);
        },
        child: Tooltip(
          message: 'Click to fill, double-click to connect',
          child: AnimatedContainer(
            duration: hoverDuration,
            padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: 6),
            decoration: BoxDecoration(
              color: hovered ? c.hover : c.surface,
              borderRadius: BorderRadius.circular(Radii.sm),
              border: Border.all(color: c.border),
            ),
            child: Text(groupAnyDeskId(id), style: t.mono),
          ),
        ),
      ),
    );
  }
}
