import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the drawer when a horizontal drag starts on empty space.
///
/// The drawer sits on the side the language reads from, so the drag that
/// opens it follows the same side: rightwards in English, leftwards in
/// Arabic. That comes from [Directionality], the same thing that places the
/// drawer, so the gesture and the drawer cannot disagree.
///
/// The screen is shared with everything else by these rules:
///
/// * A pointer that goes down inside [MediaQueryData.systemGestureInsets] is
///   not ours. Android's gesture navigation reads a swipe from the edge as
///   "back", and an app that claims those pixels loses the gesture anyway, so
///   they are left to the system.
/// * A drag that starts on a task row, in a text field or in any other control
///   that takes horizontal drags is claimed by that control first. This area
///   sits above the content and the gesture arena gives the innermost
///   recogniser the win, so a row's swipe action stays the row's. A drag that
///   starts on a plain button is still a swipe, because no button takes a
///   horizontal drag: the drawer opens and the button's tap is cancelled, not
///   fired.
/// * Everything else - the gaps between rows, the list's padding, the space
///   under the last task, the header background - is empty space, and a
///   deliberate swipe there opens the drawer.
///
/// The drawer does not follow the finger: its position belongs to the
/// Scaffold's drawer controller, which has no handle an app can drag, and
/// rebuilding that animation here would mean giving up the real drawer. So a
/// swipe that has travelled [openDistance] towards the drawer opens it and the
/// drawer animates in, which is a short, deliberate flick rather than a sweep
/// across the screen.
class DrawerSwipeArea extends StatefulWidget {
  const DrawerSwipeArea({super.key, required this.onOpen, required this.child});

  /// Called once per gesture, when a drag has travelled far enough towards the
  /// drawer.
  final VoidCallback onOpen;

  final Widget child;

  @override
  State<DrawerSwipeArea> createState() => _DrawerSwipeAreaState();
}

class _DrawerSwipeAreaState extends State<DrawerSwipeArea> {
  /// How far the finger travels towards the drawer before it opens: one
  /// deliberate flick, not a sweep across the screen. A row's swipe action
  /// needs 28% of the row's width, which on a phone is more than twice this,
  /// so the two gestures never feel the same. See [DrawerSwipeArea].
  static const double openDistance = 48;

  double _travelled = 0;
  bool _ours = false;
  bool _opened = false;

  @override
  Widget build(BuildContext context) {
    // The direction the drawer is on: +1 to the right in English, -1 to the
    // left in Arabic. Read from the same Directionality that places the
    // drawer, never from the locale string.
    final towards = Directionality.of(context) == TextDirection.ltr ? 1.0 : -1.0;
    return GestureDetector(
      // Translucent, not opaque: the content keeps its own gestures, and this
      // one only wins where nothing deeper wants the drag.
      behavior: HitTestBehavior.translucent,
      // Measured from the finger going down, not from where the drag is
      // recognised, so the edge rule below sees the real starting pixel.
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (DragStartDetails details) =>
          _start(context, details.globalPosition),
      onHorizontalDragUpdate: (DragUpdateDetails details) =>
          _update(details.primaryDelta ?? 0, towards),
      onHorizontalDragEnd: (DragEndDetails details) => _end(),
      onHorizontalDragCancel: _end,
      child: widget.child,
    );
  }

  void _start(BuildContext context, Offset down) {
    _travelled = 0;
    _opened = false;
    _ours = _notAtTheEdge(context, down);
  }

  void _update(double dx, double towards) {
    if (!_ours || _opened) return;
    _travelled += dx * towards;
    if (_travelled < openDistance) return;
    _opened = true;
    widget.onOpen();
  }

  void _end() {
    _travelled = 0;
    _opened = false;
    _ours = false;
  }

  /// False inside the pixels the operating system keeps for its own gestures.
  bool _notAtTheEdge(BuildContext context, Offset down) {
    final EdgeInsets insets = MediaQuery.systemGestureInsetsOf(context);
    final double width = MediaQuery.sizeOf(context).width;
    return down.dx >= insets.left && down.dx <= width - insets.right;
  }
}
