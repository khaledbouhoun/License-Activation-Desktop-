import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';

/// Title row of a page: optional back button, title, subtitle, and actions on
/// the right. Actions wrap below the title when the window is narrow.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.leading,
    this.titleTrailing,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;

  /// Usually a back button.
  final Widget? leading;

  /// Shown right after the title (status badge, spinner).
  final Widget? titleTrailing;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final titleBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[
          Padding(padding: const EdgeInsets.only(top: 1), child: leading!),
          const SizedBox(width: Space.x2),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(title, style: t.pageTitle, overflow: TextOverflow.ellipsis),
                  ),
                  if (titleTrailing != null) ...[const SizedBox(width: Space.x3), titleTrailing!],
                ],
              ),
              if (subtitleWidget != null || subtitle != null) ...[
                const SizedBox(height: 3),
                subtitleWidget ?? Text(subtitle!, style: t.bodySecondary),
              ],
            ],
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) {
        final actionsRow = Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        );
        if (actions.isEmpty) return titleBlock;
        if (box.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [titleBlock, const SizedBox(height: Space.x3), actionsRow],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: Space.x4),
            actionsRow,
          ],
        );
      },
    );
  }
}

/// Standard page body: page padding, header, then content.
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.header, required this.child, this.toolbar, this.scrollable = false});

  final Widget header;
  final Widget? toolbar;
  final Widget child;

  /// When true the whole page scrolls; otherwise [child] fills the height.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(Space.page, Space.x6, Space.page, Space.x6);
    if (scrollable) {
      return Scrollbar(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              if (toolbar != null) ...[const SizedBox(height: Space.x5), toolbar!],
              const SizedBox(height: Space.x5),
              child,
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          if (toolbar != null) ...[const SizedBox(height: Space.x5), toolbar!],
          const SizedBox(height: Space.x4),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// A bordered surface with an optional header. Panels group related content;
/// they are not used as decoration around single values.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(Space.x5),
    this.headerPadding = const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x4, 0),
    this.clip = false,
  });

  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry headerPadding;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Container(
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: headerPadding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title!, style: t.sectionTitle),
                        if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: t.caption)],
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Label above a form control.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child, this.hint, this.optional = false});

  final String label;
  final Widget child;
  final String? hint;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(label, style: t.label),
            if (optional) ...[const SizedBox(width: Space.x1), Text('(optional)', style: t.caption)],
          ],
        ),
        const SizedBox(height: 6),
        child,
        if (hint != null) ...[const SizedBox(height: 5), Text(hint!, style: t.caption)],
      ],
    );
  }
}

/// Label and value on one line (details panels).
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({super.key, required this.label, required this.value, this.selectable = false, this.mono = false});

  final String label;
  final String value;
  final bool selectable;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final style = mono ? t.mono : t.body;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: t.bodySecondary)),
          Expanded(child: selectable ? SelectableText(value, style: style) : Text(value, style: style)),
        ],
      ),
    );
  }
}

/// Small rounded square with the first letter of a name. The tint is derived
/// from the name so the same client keeps the same colour.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 30});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const tones = [Tone.accent, Tone.info, Tone.success, Tone.warning];
    final trimmed = name.trim();
    final tone = tones[trimmed.isEmpty ? 0 : trimmed.codeUnits.fold<int>(0, (a, b) => a + b) % tones.length];
    final letter = trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.toneSoft(tone), borderRadius: BorderRadius.circular(Radii.sm)),
      child: Text(
        letter,
        style: context.text.bodyStrong.copyWith(color: c.toneColor(tone), fontSize: size * 0.43, height: 1),
      ),
    );
  }
}

/// Status label with a coloured dot. Sentence case, no capitals shouting.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone, this.dot = true});

  final String label;
  final Tone tone;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = tone == Tone.neutral ? c.textSecondary : c.toneColor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.toneSoft(tone), borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: context.text.label.copyWith(color: color, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dashboard-style brand mark: an accent tile with a key, the object this app
/// manages.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(size * 0.26)),
      child: Icon(Icons.key_rounded, size: size * 0.6, color: c.textOnAccent),
    );
  }
}
