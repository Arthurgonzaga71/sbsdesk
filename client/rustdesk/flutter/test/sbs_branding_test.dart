import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SBS design tokens use a red background and white foreground', () {
    expect(SbsPalette.background, const Color(0xFFC62828));
    expect(SbsPalette.primary, const Color(0xFFFEFEFD));
    expect(SbsPalette.accent, const Color(0xFFFEFEFD));
    expect(SbsPalette.text, const Color(0xFFFEFEFD));
  });

  testWidgets('brand logo uses the official SBS Group image asset',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: SbsBrandLogo())),
    ));

    expect(find.bySemanticsLabel('Grupo SBS'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/sbs_grupo_logo.png'),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
