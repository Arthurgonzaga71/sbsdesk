import 'package:flutter_hbb/models/state_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps rendezvous server status codes to display states', () {
    expect(svcStatusFromServerCode(1), SvcStatus.ready);
    expect(svcStatusFromServerCode(0), SvcStatus.connecting);
    expect(svcStatusFromServerCode(-1), SvcStatus.notReady);
    expect(svcStatusFromServerCode(9), SvcStatus.notReady);
  });
}
