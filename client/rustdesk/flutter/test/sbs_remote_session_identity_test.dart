import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the connected remote ID in the horizontal toolbar',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsRemoteSessionIdentity(
          remoteId: '123 456 789',
          isHorizontal: true,
        ),
      ),
    ));

    expect(find.text('SBS DESK | REMOTE SESSION'), findsOneWidget);
    expect(find.text('ID 123 456 789'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps a vertical toolbar identifiable with a tooltip',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SbsRemoteSessionIdentity(
          remoteId: '123 456 789',
          isHorizontal: false,
        ),
      ),
    ));

    expect(find.byType(Image), findsOneWidget);
    expect(find.byTooltip('Remote session: 123 456 789'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
