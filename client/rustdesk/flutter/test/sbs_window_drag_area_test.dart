import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/desktop/utils/sbs_window_drag_area.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('window_manager');
  final calls = <String>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'isFullScreen') return false;
      if (call.method == 'isMaximized') return false;
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('starts native movement after dragging the SBS title area',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsWindowDragArea(child: SizedBox.expand()),
      ),
    ));

    final gesture = await tester.startGesture(
      const Offset(40, 30),
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();

    expect(calls, ['isFullScreen', 'startDragging']);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('starts moving after a short intentional pointer movement',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsWindowDragArea(child: SizedBox.expand()),
      ),
    ));

    final gesture = await tester.startGesture(
      const Offset(40, 30),
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    await gesture.moveBy(const Offset(4, 0));
    await tester.pump();

    expect(calls, ['isFullScreen', 'startDragging']);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('does not start movement for a secondary click', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsWindowDragArea(child: SizedBox.expand()),
      ),
    ));

    final gesture = await tester.startGesture(
      const Offset(40, 30),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();

    expect(calls, isEmpty);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('supports dragging the SBS title area with touch',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsWindowDragArea(child: SizedBox.expand()),
      ),
    ));

    final gesture = await tester.startGesture(const Offset(40, 30));
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();

    expect(calls, ['isFullScreen', 'startDragging']);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('double-clicking the SBS title area keeps the compact window',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsWindowDragArea(child: SizedBox.expand()),
      ),
    ));

    await tester.tapAt(const Offset(40, 30));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(40, 30));
    await tester.pump(const Duration(milliseconds: 500));

    expect(calls, isEmpty);
  });
}
