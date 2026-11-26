import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';
import 'package:window_size/window_size.dart' as window_size;

Rect fitSbsWindowBounds({
  required Rect workArea,
  required Rect currentFrame,
  required Size preferredSize,
  required double scaleFactor,
}) {
  final scale = scaleFactor > 0 ? scaleFactor : 1.0;
  final width = math.min(preferredSize.width * scale, workArea.width);
  final height = math.min(preferredSize.height * scale, workArea.height);
  final left =
      currentFrame.left.clamp(workArea.left, workArea.right - width).toDouble();
  final top =
      currentFrame.top.clamp(workArea.top, workArea.bottom - height).toDouble();
  return Rect.fromLTWH(left, top, width, height);
}

Future<void> resizeSbsWindowToCurrentMonitor({
  required Size preferredSize,
  required Size minimumSize,
}) async {
  try {
    final window = await window_size.getWindowInfo();
    final screen = window.screen;
    if (screen != null) {
      final bounds = fitSbsWindowBounds(
        workArea: screen.visibleFrame,
        currentFrame: window.frame,
        preferredSize: preferredSize,
        scaleFactor: window.scaleFactor,
      );
      final scale = window.scaleFactor > 0 ? window.scaleFactor : 1.0;
      final fittedSize = Size(bounds.width / scale, bounds.height / scale);
      await windowManager.setMinimumSize(Size(
        math.min(minimumSize.width, fittedSize.width),
        math.min(minimumSize.height, fittedSize.height),
      ));
      await windowManager.setBounds(bounds, ignoreDevicePixelRatio: true);
      return;
    }
  } catch (error) {
    debugPrint('Could not fit SBS Desk window to the current monitor: $error');
  }
  await windowManager.setMinimumSize(minimumSize);
  await windowManager.setSize(preferredSize);
}
