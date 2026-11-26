import 'package:flutter/material.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_my_computer_page.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _TestServerModel extends ChangeNotifier implements ServerModel {
  @override
  final serverId = TextEditingController(text: '123 456 789');
  @override
  final serverPasswd = TextEditingController(text: 'A1B2C3');
  @override
  String approveMode = 'password';
  @override
  String verificationMethod = kUseTemporaryPassword;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _TestServerModel model;
  late int refreshCalls;
  late int securityCalls;

  setUp(() {
    model = _TestServerModel();
    refreshCalls = 0;
    securityCalls = 0;
  });

  tearDown(() {
    model.serverId.dispose();
    model.serverPasswd.dispose();
    model.dispose();
  });

  Widget buildSubject(double width) => MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: ChangeNotifierProvider<ServerModel>.value(
              value: model,
              child: SbsMyComputerPage(
                serviceStatus: const Text('Servidor disponível'),
                onRefreshPassword: () => refreshCalls++,
                onOpenSecurity: () => securityCalls++,
              ),
            ),
          ),
        ),
      );

  testWidgets('shows the real device ID and masks the temporary password',
      (tester) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildSubject(400));

    expect(find.text('123 456 789'), findsOneWidget);
    expect(find.text('••••••••'), findsOneWidget);
    expect(find.text('A1B2C3'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reveals password and preserves refresh and security actions',
      (tester) async {
    await tester.pumpWidget(buildSubject(900));

    await tester.tap(find.byTooltip('Mostrar senha'));
    await tester.pump();
    expect(find.text('A1B2C3'), findsOneWidget);

    await tester.tap(find.byTooltip('Renovar senha temporária'));
    await tester.tap(find.text('Configurar autorização e senhas'));

    expect(refreshCalls, 1);
    expect(securityCalls, 1);
    expect(tester.takeException(), isNull);
  });
}
