import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';
import 'package:softel_control/widget/ui/buttons.dart';

/// Compact search box for page toolbars. Esc clears it.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.onChanged, this.hint = 'Search', this.initialValue = '', this.width = 260});

  final ValueChanged<String> onChanged;
  final String hint;
  final String initialValue;
  final double width;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _clear() {
    _ctrl.clear();
    widget.onChanged('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: widget.width,
      height: Sizes.control,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clear},
        child: TextField(
          controller: _ctrl,
          onChanged: (v) {
            widget.onChanged(v);
            setState(() {});
          },
          style: context.text.body,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: widget.hint,
            fillColor: c.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: Space.x2),
            prefixIcon: const Icon(Icons.search_rounded, size: 17),
            suffixIcon: _ctrl.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    iconSize: 15,
                    style: const ButtonStyle(
                      fixedSize: WidgetStatePropertyAll(Size(24, 24)),
                      minimumSize: WidgetStatePropertyAll(Size(24, 24)),
                    ),
                    onPressed: _clear,
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [ToolbarSelect].
class SelectOption<T> {
  const SelectOption(this.value, this.label);
  final T value;
  final String label;
}

/// Compact dropdown for toolbars (filters, sorting).
class ToolbarSelect<T> extends StatelessWidget {
  const ToolbarSelect({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.tooltip,
    this.minWidth = 120,
  });

  final T value;
  final List<SelectOption<T>> options;
  final ValueChanged<T?> onChanged;
  final IconData? icon;
  final String? tooltip;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final hasValue = options.any((o) => o.value == value);
    Widget select = Hoverable(
      builder: (context, hovered) => AnimatedContainer(
        duration: hoverDuration,
        height: Sizes.control,
        constraints: BoxConstraints(minWidth: minWidth),
        padding: const EdgeInsets.only(left: Space.x3, right: Space.x2),
        decoration: BoxDecoration(
          color: hovered ? c.hover : c.surface,
          borderRadius: Radii.smAll,
          border: Border.all(color: hovered ? c.borderStrong : c.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: hasValue ? value : null,
            isDense: true,
            focusColor: Colors.transparent,
            borderRadius: Radii.mdAll,
            dropdownColor: c.surfaceRaised,
            elevation: 8,
            menuMaxHeight: 420,
            style: t.body,
            icon: Padding(
              padding: const EdgeInsets.only(left: Space.x2),
              child: Icon(Icons.unfold_more_rounded, size: 16, color: c.textTertiary),
            ),
            selectedItemBuilder: (context) => [
              for (final o in options)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 15, color: c.textTertiary), const SizedBox(width: Space.x2)],
                    Text(o.label, style: t.body),
                  ],
                ),
            ],
            items: [
              for (final o in options)
                DropdownMenuItem<T>(
                  value: o.value,
                  child: Text(o.label, style: t.body),
                ),
            ],
            onChanged: onChanged,
          ),
        ),
      ),
    );
    if (tooltip != null) select = Tooltip(message: tooltip!, child: select);
    return select;
  }
}

/// One choice of a [SegmentedTabs].
class Segment<T> {
  const Segment(this.value, this.label, {this.tone});
  final T value;
  final String label;

  /// Shows a status dot before the label.
  final Tone? tone;
}

/// Mutually exclusive filter buttons (e.g. All / Current / Warning / Expired).
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({super.key, required this.segments, required this.value, required this.onChanged});

  final List<Segment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: Sizes.control,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: Radii.smAll,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (final s in segments) _SegmentButton(segment: s, selected: s.value == value, onTap: () => onChanged(s.value))],
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({required this.segment, required this.selected, required this.onTap});
  final Segment<T> segment;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Hoverable(
      cursor: SystemMouseCursors.click,
      builder: (context, hovered) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.base,
          curve: Motion.curve,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? c.surfaceRaised
                : hovered
                ? c.hover
                : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.xs),
            border: Border.all(color: selected ? c.border : Colors.transparent),
            boxShadow: selected && !c.isDark
                ? [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (segment.tone != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: c.toneColor(segment.tone!), shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                segment.label,
                style: t.label.copyWith(color: selected ? c.textPrimary : c.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
