import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_device_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows real device details and runs the connect action',
      (tester) async {
    var connects = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 280,
            height: 176,
            child: SbsDeviceCard(
              name: 'Finance-PC',
              id: '123 456 789',
              platform: 'Windows',
              online: true,
              onConnect: () => connects++,
              actions: IconButton(
                onPressed: () {},
                icon: const Icon(Icons.more_vert),
              ),
            ),
          ),
        ),
      ),
    ));

    expect(find.text('Finance-PC'), findsOneWidget);
    expect(find.text('123 456 789'), findsOneWidget);
    expect(find.text('Windows'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    await tester.tap(find.text('Conectar'));
    expect(connects, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not claim a device is offline without presence data',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 280,
          height: 176,
          child: SbsDeviceCard(
            name: 'Support-PC',
            id: '555 000 333',
            platform: 'Windows',
            online: false,
            onConnect: _noop,
            actions: Icon(Icons.more_vert),
          ),
        ),
      ),
    ));

    expect(find.text('Sem presença'), findsOneWidget);
    expect(find.text('Offline'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
