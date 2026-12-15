import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';
import 'package:softel_control/widget/ui/buttons.dart';

/// A table cell: fixed [width], or a share of the free space ([flex]).
/// Header and rows use the same cells so columns line up.
class TCell extends StatelessWidget {
  const TCell({super.key, this.flex = 1, this.width, required this.child, this.align = Alignment.centerLeft});

  final int flex;
  final double? width;
  final Widget child;
  final Alignment align;

  @override
  Widget build(BuildContext context) {
    final aligned = Align(alignment: align, child: child);
    if (width != null) return SizedBox(width: width, child: aligned);
    return Expanded(flex: flex, child: aligned);
  }
}

/// Bordered container for a table. When the window is narrower than
/// [minWidth], the table scrolls sideways instead of squashing columns.
class TableFrame extends StatelessWidget {
  const TableFrame({super.key, required this.child, this.minWidth = 900});

  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: c.border),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= minWidth) return child;
          return Scrollbar(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: minWidth, height: box.maxHeight, child: child),
            ),
          );
        },
      ),
    );
  }
}

/// Column titles of a table.
class TableHeaderRow extends StatelessWidget {
  const TableHeaderRow({super.key, required this.cells});
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: Space.x4),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: DefaultTextStyle(
        style: context.text.label,
        child: Row(children: cells),
      ),
    );
  }
}

/// A table row with hover and selection states, click and right-click.
class HoverRow extends StatefulWidget {
  const HoverRow({
    super.key,
    required this.cells,
    this.onTap,
    this.onContextMenu,
    this.selected = false,
    this.minHeight = Sizes.tableRow,
    this.showDivider = true,
  });

  final List<Widget> cells;
  final VoidCallback? onTap;

  /// Right-click, with the pointer position (to open a context menu there).
  final void Function(Offset globalPosition)? onContextMenu;
  final bool selected;
  final double minHeight;
  final bool showDivider;

  @override
  State<HoverRow> createState() => _HoverRowState();
}

class _HoverRowState extends State<HoverRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = widget.selected
        ? c.selected
        : _hovered
        ? c.hover
        : Colors.transparent;
    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onSecondaryTapUp: widget.onContextMenu == null ? null : (d) => widget.onContextMenu!(d.globalPosition),
        child: AnimatedContainer(
          duration: hoverDuration,
          constraints: BoxConstraints(minHeight: widget.minHeight),
          padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x2),
          decoration: BoxDecoration(
            color: bg,
            border: widget.showDivider ? Border(bottom: BorderSide(color: c.border)) : null,
          ),
          child: Row(children: widget.cells),
        ),
      ),
    );
  }
}

/// "Showing 11–20 of 42" and page buttons.
class TablePager extends StatelessWidget {
  const TablePager({
    super.key,
    required this.page,
    required this.pageCount,
    required this.totalItems,
    required this.perPage,
    required this.onPage,
  });

  final int page;
  final int pageCount;
  final int totalItems;
  final int perPage;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final first = totalItems == 0 ? 0 : (page - 1) * perPage + 1;
    final last = math.min(page * perPage, totalItems);

    // Window of at most 7 page buttons around the current page.
    final pages = <int>[];
    if (pageCount <= 7) {
      pages.addAll(List.generate(pageCount, (i) => i + 1));
    } else {
      final start = math.max(1, math.min(page - 3, pageCount - 6));
      pages.addAll(List.generate(7, (i) => start + i));
    }

    return Row(
      children: [
        Text('Showing $first–$last of $totalItems', style: t.caption.copyWith(fontFeatures: Fonts.tabular)),
        const Spacer(),
        if (pageCount > 1) ...[
          AppIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous page',
            onPressed: page > 1 ? () => onPage(page - 1) : null,
          ),
          const SizedBox(width: Space.x1),
          for (final p in pages) _PageButton(number: p, selected: p == page, onTap: () => onPage(p)),
          const SizedBox(width: Space.x1),
          AppIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next page',
            onPressed: page < pageCount ? () => onPage(page + 1) : null,
          ),
        ],
      ],
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({required this.number, required this.selected, required this.onTap});
  final int number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Hoverable(
        cursor: SystemMouseCursors.click,
        builder: (context, hovered) => GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: hoverDuration,
            width: Sizes.iconButton,
            height: Sizes.iconButton,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? c.accentSoft
                  : hovered
                  ? c.hover
                  : Colors.transparent,
              borderRadius: Radii.smAll,
            ),
            child: Text(
              '$number',
              style: context.text.label.copyWith(
                color: selected ? c.accent : c.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                fontFeatures: Fonts.tabular,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
