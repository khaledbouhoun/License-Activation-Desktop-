import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:softel_control/widget/ui/ui.dart';

/// Picks a subscription length: preset durations or a custom number of months.
class DurationSelector extends StatefulWidget {
  final int? initialMonths;
  final Function(int months) onChanged;
  final bool isReadOnly;
  const DurationSelector({super.key, this.initialMonths, required this.onChanged, this.isReadOnly = false});

  @override
  State<DurationSelector> createState() => _DurationSelectorState();
}

class _DurationSelectorState extends State<DurationSelector> {
  final List<int> options = [3, 6, 12, 24, 60];

  RxString customLabel = "".obs;

  late int selected;
  TextEditingController customController = TextEditingController();
  @override
  void initState() {
    super.initState();
    selected = widget.initialMonths ?? 3;
  }

  @override
  void dispose() {
    customController.dispose();
    super.dispose();
  }

  String label(int months) {
    var years = months / 12;
    if (years == 1) {
      return "1 year";
    } else if (years < 1) {
      return "$months months";
    } else {
      String expersion = years % 1 == 0 ? years.toInt().toString() : years.toStringAsFixed(1);
      return "$expersion years";
    }
  }

  void _openCustom() {
    if (widget.isReadOnly) return;
    customLabel.value = customController.text.isEmpty ? '' : label(int.parse(customController.text));
    void apply(BuildContext ctx) {
      if (customController.text.isEmpty || int.parse(customController.text) == 0) {
        Navigator.pop(ctx);
        return;
      }
      setState(() => selected = int.parse(customController.text));
      widget.onChanged(int.parse(customController.text));
      Navigator.pop(ctx);
    }

    showDialog(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Custom duration',
        description: 'Enter the length of the subscription in months.',
        width: 400,
        onSubmit: () => apply(ctx),
        actions: [
          AppButton(label: 'Cancel', kind: ButtonKind.ghost, onPressed: () => Navigator.pop(ctx)),
          AppButton(label: 'Use duration', kind: ButtonKind.primary, onPressed: () => apply(ctx)),
        ],
        child: LabeledField(
          label: 'Months',
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: customController,
                  autofocus: true,
                  onChanged: (value) {
                    customLabel.value = value.isEmpty ? '' : label(int.parse(value));
                  },
                  onSubmitted: (_) => apply(ctx),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: ctx.text.body,
                  decoration: const InputDecoration(hintText: 'e.g. 18'),
                ),
              ),
              const SizedBox(width: Space.x4),
              SizedBox(
                width: 110,
                child: Obx(() => Text(customLabel.value, style: ctx.text.bodyStrong)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCustom = customController.text.isNotEmpty && !options.contains(selected);
    return LabeledField(
      label: 'Duration',
      child: Wrap(
        spacing: Space.x2,
        runSpacing: Space.x2,
        children: [
          for (final months in options)
            _DurationChip(
              label: label(months),
              selected: months == selected && !isCustom,
              enabled: !widget.isReadOnly,
              onTap: () {
                customController.clear();
                setState(() => selected = months);
                widget.onChanged(months);
              },
            ),
          _DurationChip(
            label: isCustom ? label(selected) : 'Custom…',
            icon: Icons.edit_calendar_outlined,
            selected: isCustom,
            enabled: !widget.isReadOnly,
            onTap: _openCustom,
          ),
        ],
      ),
    );
  }
}

class _DurationChip extends StatelessWidget {
  const _DurationChip({required this.label, required this.selected, required this.enabled, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Hoverable(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
      builder: (context, hovered) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: hoverDuration,
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: Space.x3),
          decoration: BoxDecoration(
            color: selected
                ? c.accentSoft
                : hovered && enabled
                ? c.hover
                : c.surface,
            borderRadius: Radii.smAll,
            border: Border.all(color: selected ? c.accent.withValues(alpha: 0.6) : c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: selected ? c.accent : c.textTertiary),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: context.text.label.copyWith(
                  color: !enabled && !selected
                      ? c.textTertiary
                      : selected
                      ? c.accent
                      : c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
