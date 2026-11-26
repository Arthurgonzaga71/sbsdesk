import 'package:flutter_hbb/desktop/widgets/sbs_request_reason_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('approval reason uses the local Rust login-method channel', () {
    expect(
      sbsRequestApprovalLoginMethod('  Trocar impressora 3  '),
      'request-approval:VHJvY2FyIGltcHJlc3NvcmEgMw',
    );
  });

  test('empty approval reason keeps the existing approval mode', () {
    expect(
      sbsRequestApprovalLoginMethod(' \n '),
      'request-approval',
    );
  });

  test('the approval reason has an explicit short length limit', () {
    expect(sbsRequestReasonMaxLength, 240);
  });
}
