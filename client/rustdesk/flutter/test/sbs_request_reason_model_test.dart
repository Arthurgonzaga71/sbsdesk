import 'package:flutter_hbb/models/server_model.dart' as server_model;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('request reason survives the connection-manager JSON model', () {
    final original = server_model.Client(
      1,
      false,
      false,
      false,
      'Solicitante',
      '123456789',
      false,
      false,
      false,
    )..requestReason = 'Configurar a impressora do setor';

    final decoded = server_model.Client.fromJson(original.toJson());

    expect(decoded.requestReason, 'Configurar a impressora do setor');
  });
}
