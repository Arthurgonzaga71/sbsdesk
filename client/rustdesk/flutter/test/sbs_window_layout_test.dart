import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/utils/sbs_window_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('expanded SBS window is reduced and kept inside a small work area', () {
    final bounds = fitSbsWindowBounds(
      workArea: const Rect.fromLTWH(0, 0, 960, 680),
      currentFrame: const Rect.fromLTWH(720, 520, 370, 650),
      preferredSize: const Size(1100, 720),
      scaleFactor: 1,
    );

    expect(bounds, const Rect.fromLTWH(0, 0, 960, 680));
  });

  test('window bounds respect monitor scaling and secondary coordinates', () {
    final bounds = fitSbsWindowBounds(
      workArea: const Rect.fromLTWH(1920, 0, 1920, 1008),
      currentFrame: const Rect.fromLTWH(3300, 700, 450, 975),
      preferredSize: const Size(1100, 720),
      scaleFactor: 1.5,
    );

    expect(bounds, const Rect.fromLTWH(2190, 0, 1650, 1008));
  });
}
