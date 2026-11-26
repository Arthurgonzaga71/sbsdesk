import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_design_system.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_responsive_setting_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildSubject(double width) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: width,
          child: SbsResponsiveSettingActions(
            setting: const CheckboxListTile(
              value: true,
              onChanged: null,
              title: Text('Enable trusted devices'),
            ),
            action: ElevatedButton(
              onPressed: null,
              child: const Text('Manage trusted devices'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('stacks setting actions in a narrow pane without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(380, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildSubject(360));

    expect(find.byKey(const ValueKey('sbs-setting-actions-stacked')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps setting actions inline when the pane has room',
      (tester) async {
    tester.view.physicalSize = const Size(720, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildSubject(700));

    expect(find.byKey(const ValueKey('sbs-setting-actions-inline')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings cards fit a narrow resizable pane', (tester) async {
    tester.view.physicalSize = const Size(380, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: SbsResponsiveSettingCard(
            child: const SizedBox.expand(
              key: ValueKey('responsive-settings-card-content'),
            ),
          ),
        ),
      ),
    ));

    expect(
      tester
          .getSize(
              find.byKey(const ValueKey('responsive-settings-card-content')))
          .width,
      360,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings cards keep their max width in a wide pane',
      (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 850,
          child: SbsResponsiveSettingCard(
            child: const SizedBox.expand(
              key: ValueKey('responsive-settings-card-content'),
            ),
          ),
        ),
      ),
    ));

    expect(
      tester
          .getSize(
              find.byKey(const ValueKey('responsive-settings-card-content')))
          .width,
      600,
    );
    expect(tester.takeException(), isNull);
  });
}
