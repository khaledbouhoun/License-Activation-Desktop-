import 'package:flutter/material.dart';
import 'package:softel_control/core/theme/app_colors.dart';
import 'package:softel_control/core/theme/app_tokens.dart';
import 'package:window_manager/window_manager.dart';

/// The window's own title bar (the native one is hidden): drag to move,
/// double-click to maximise, and the three Windows caption buttons.
class AppTitleBar extends StatefulWidget {
  const AppTitleBar({super.key, this.showTitle = true});
  final bool showTitle;

  @override
  State<AppTitleBar> createState() => _AppTitleBarState();
}

class _AppTitleBarState extends State<AppTitleBar> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    windowManager.isMaximized().then((v) {
      if (mounted) setState(() => _maximized = v);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: Sizes.titleBar,
      child: Row(
        children: [
          Expanded(
            child: DragToMoveArea(
              child: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: Space.x4),
                child: widget.showTitle
                    ? Text('Softel Control', style: context.text.caption.copyWith(color: c.textSecondary))
                    : const SizedBox.expand(),
              ),
            ),
          ),
          WindowCaptionButton.minimize(brightness: c.brightness, onPressed: () => windowManager.minimize()),
          _maximized
              ? WindowCaptionButton.unmaximize(brightness: c.brightness, onPressed: () => windowManager.unmaximize())
              : WindowCaptionButton.maximize(brightness: c.brightness, onPressed: () => windowManager.maximize()),
          WindowCaptionButton.close(brightness: c.brightness, onPressed: () => windowManager.close()),
        ],
      ),
    );
  }
}

/// Every top-level screen sits in this frame, so each one has the title bar.
class AppWindowFrame extends StatelessWidget {
  const AppWindowFrame({super.key, required this.child, this.titleBarColor, this.showTitle = true});

  final Widget child;
  final Color? titleBarColor;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.canvas,
      body: Column(
        children: [
          ColoredBox(color: titleBarColor ?? c.sidebar, child: AppTitleBar(showTitle: showTitle)),
          Expanded(child: child),
        ],
      ),
    );
  }
}
