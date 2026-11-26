import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_subpage_header.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildSubject(double width, List<String> actions) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: width,
          child: SbsSubpageHeader(
            title: 'Atalhos de teclado',
            onBack: () => actions.add('back'),
            onAction: () => actions.add('reset'),
            actionLabel: 'Restaurar padrões',
            actionTooltip: 'Restaurar padrões',
            actionIcon: Icons.restore_rounded,
          ),
        ),
      ),
    );
  }

  testWidgets('compact settings header keeps actions usable without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final actions = <String>[];

    await tester.pumpWidget(buildSubject(380, actions));

    expect(find.text('Atalhos de teclado'), findsOneWidget);
    expect(find.byTooltip('Restaurar padrões'), findsOneWidget);
    await tester.tap(find.byTooltip('Restaurar padrões'));
    expect(actions, ['reset']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide settings header shows the reset action label',
      (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildSubject(880, []));

    expect(find.text('Restaurar padrões'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
