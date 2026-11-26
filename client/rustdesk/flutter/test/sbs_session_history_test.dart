import 'dart:io';

import 'package:flutter_hbb/desktop/models/sbs_session_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late SbsSessionHistory history;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('sbs-history-test-');
    history = SbsSessionHistory(File('${directory.path}/history.json'));
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('persists only a session that received an end event', () async {
    final start = DateTime.utc(2026, 11, 13, 12);
    await history.recordStarted(
      sessionId: 'session-1',
      peerId: '123456',
      peerName: 'Finance PC',
      startedAt: start,
    );
    expect(await history.completed(), isEmpty);

    await history.recordEnded(
      sessionId: 'session-1',
      endedAt: start.add(const Duration(minutes: 4, seconds: 20)),
    );

    final restored = SbsSessionHistory(history.file);
    final records = await restored.completed();
    expect(records, hasLength(1));
    expect(records.single.peerName, 'Finance PC');
    expect(records.single.durationAt(start),
        const Duration(minutes: 4, seconds: 20));
  });

  test('deduplicates a session when its view moves to another window',
      () async {
    final start = DateTime.utc(2026, 11, 13, 12);
    await history.recordStarted(
      sessionId: 'session-2',
      peerId: '789',
      peerName: 'Server',
      startedAt: start,
    );
    await history.recordStarted(
      sessionId: 'session-2',
      peerId: '789',
      peerName: 'Server',
      startedAt: start.add(const Duration(minutes: 1)),
    );
    await history.recordEnded(
      sessionId: 'session-2',
      endedAt: start.add(const Duration(minutes: 2)),
    );

    final records = await history.completed();
    expect(records, hasLength(1));
    expect(records.single.startedAt, start);
    expect(records.single.durationAt(start), const Duration(minutes: 2));
  });

  test('serializes concurrent writes without dropping sessions', () async {
    final start = DateTime.utc(2026, 11, 13, 12);
    await Future.wait(List.generate(12, (index) async {
      final id = 'session-$index';
      await history.recordStarted(
        sessionId: id,
        peerId: 'peer-$index',
        peerName: 'Peer $index',
        startedAt: start.add(Duration(seconds: index)),
      );
      await history.recordEnded(
        sessionId: id,
        endedAt: start.add(Duration(minutes: 1, seconds: index)),
      );
    }));

    expect(await history.completed(), hasLength(12));
  });

  test('clears completed records while preserving an open session', () async {
    final start = DateTime.utc(2026, 11, 13, 12);
    await history.recordStarted(
      sessionId: 'completed',
      peerId: 'peer-a',
      peerName: 'Peer A',
      startedAt: start,
    );
    await history.recordEnded(
      sessionId: 'completed',
      endedAt: start.add(const Duration(minutes: 1)),
    );
    await history.recordStarted(
      sessionId: 'open',
      peerId: 'peer-b',
      peerName: 'Peer B',
      startedAt: start,
    );

    await history.clearCompleted();
    expect(await history.completed(), isEmpty);

    await history.recordEnded(
      sessionId: 'open',
      endedAt: start.add(const Duration(minutes: 2)),
    );
    final records = await history.completed();
    expect(records, hasLength(1));
    expect(records.single.sessionId, 'open');
  });
}
