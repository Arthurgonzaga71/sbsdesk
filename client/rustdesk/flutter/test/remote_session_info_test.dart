import 'package:flutter_hbb/utils/multi_window_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses session IDs returned by a remote window', () {
    final sessions = RemoteSessionInfo.parse(
      42,
      'peer-a,session-1;peer-b,session-2',
    );

    expect(sessions, hasLength(2));
    expect(sessions.first.windowId, 42);
    expect(sessions.first.peerId, 'peer-a');
    expect(sessions.first.sessionId, 'session-1');
    expect(sessions.last.key, '42:session-2');
  });

  test('ignores malformed and empty entries from a remote window', () {
    final sessions = RemoteSessionInfo.parse(
      7,
      'peer-a,session-1;broken; ,session-2;peer-b, ;peer-c,session-3',
    );

    expect(sessions.map((session) => session.peerId), ['peer-a', 'peer-c']);
  });

  test('handles an empty response', () {
    expect(RemoteSessionInfo.parse(1, null), isEmpty);
    expect(RemoteSessionInfo.parse(1, ''), isEmpty);
  });
}
