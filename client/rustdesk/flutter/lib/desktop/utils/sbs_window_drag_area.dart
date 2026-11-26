import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// Starts native window movement from any non-interactive SBS title area.
class SbsWindowDragArea extends StatelessWidget {
  const SbsWindowDragArea({
    super.key,
    required this.child,
    this.tooltip = 'Arraste para mover a janela',
    this.cursor = SystemMouseCursors.move,
  });

  final Widget child;
  final String? tooltip;
  final MouseCursor cursor;

  @override
  Widget build(BuildContext context) {
    Offset? pointerDownPosition;
    int? activePointer;
    var dragStarted = false;
    Widget area = MouseRegion(
      cursor: cursor,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          if ((event.buttons & kPrimaryMouseButton) == 0) return;
          activePointer = event.pointer;
          pointerDownPosition = event.position;
          dragStarted = false;
        },
        onPointerMove: (event) {
          if (event.pointer != activePointer ||
              dragStarted ||
              (event.buttons & kPrimaryMouseButton) == 0) {
            return;
          }
          final downPosition = pointerDownPosition;
          if (downPosition == null ||
              (event.position - downPosition).distance < 3) {
            return;
          }
          // Start as soon as the pointer clearly moves. Waiting for Flutter's
          // full pan slop makes a narrow custom title bar feel unresponsive.
          dragStarted = true;
          unawaited(windowManager.startDragging());
        },
        onPointerUp: (_) {
          activePointer = null;
          pointerDownPosition = null;
        },
        onPointerCancel: (_) {
          activePointer = null;
          pointerDownPosition = null;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          child: child,
        ),
      ),
    );
    if (tooltip != null) {
      area = Tooltip(message: tooltip!, child: area);
    }
    return area;
  }
}
