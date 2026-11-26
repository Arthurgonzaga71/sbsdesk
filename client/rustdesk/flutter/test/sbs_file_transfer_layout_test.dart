import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_file_transfer_layout.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _pane(String label, Key key, VoidCallback onPressed) => Center(
      child: ElevatedButton(key: key, onPressed: onPressed, child: Text(label)),
    );

void main() {
  testWidgets(
      'switches between file panes and transfer queue in a narrow window',
      (tester) async {
    tester.view.physicalSize = const Size(760, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var remoteActions = 0;
    var transferActions = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 700,
          height: 500,
          child: SbsFileTransferLayout(
            localFiles:
                _pane('Local action', const ValueKey('local-action'), () {}),
            remoteFiles: _pane('Remote action', const ValueKey('remote-action'),
                () => remoteActions++),
            transfers: _pane('Transfer action',
                const ValueKey('transfer-action'), () => transferActions++),
          ),
        ),
      ),
    ));

    expect(find.text('Este computador'), findsOneWidget);
    await tester.tap(find.text('Remoto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('remote-action')));
    expect(remoteActions, 1);

    await tester.tap(find.text('Transferências'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transfer-action')));
    expect(transferActions, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps all three panes side by side in a wide window',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var localActions = 0;
    var remoteActions = 0;
    var transferActions = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 1100,
          height: 600,
          child: SbsFileTransferLayout(
            localFiles: _pane('Local action', const ValueKey('local-action'),
                () => localActions++),
            remoteFiles: _pane('Remote action', const ValueKey('remote-action'),
                () => remoteActions++),
            transfers: _pane('Transfer action',
                const ValueKey('transfer-action'), () => transferActions++),
          ),
        ),
      ),
    ));

    await tester.tap(find.byKey(const ValueKey('local-action')));
    await tester.tap(find.byKey(const ValueKey('remote-action')));
    await tester.tap(find.byKey(const ValueKey('transfer-action')));
    expect(localActions, 1);
    expect(remoteActions, 1);
    expect(transferActions, 1);
    expect(find.text('Remoto'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('omits the local pane when the platform has no local browser',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 700,
          height: 500,
          child: SbsFileTransferLayout(
            remoteFiles:
                _pane('Remote action', const ValueKey('remote-action'), () {}),
            transfers: _pane(
                'Transfer action', const ValueKey('transfer-action'), () {}),
          ),
        ),
      ),
    ));

    expect(find.text('Este computador'), findsNothing);
    expect(find.text('Remoto'), findsOneWidget);
    expect(find.text('Transferências'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
