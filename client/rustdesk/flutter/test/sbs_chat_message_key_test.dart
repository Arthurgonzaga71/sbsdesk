import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/models/chat_model.dart';

void main() {
  test('conexões do mesmo computador mantêm conversas separadas', () {
    final first = MessageKey('computador', 1);
    final second = MessageKey('computador', 2);
    final conversations = {first: 'primeira', second: 'segunda'};

    expect(conversations, hasLength(2));
    expect(conversations[MessageKey('computador', 1)], 'primeira');
    expect(conversations[MessageKey('computador', 2)], 'segunda');
  });
}
