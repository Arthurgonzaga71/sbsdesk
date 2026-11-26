import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class SbsSessionRecord {
  final String sessionId;
  final String peerId;
  final String peerName;
  final DateTime startedAt;
  final DateTime? endedAt;

  const SbsSessionRecord({
    required this.sessionId,
    required this.peerId,
    required this.peerName,
    required this.startedAt,
    this.endedAt,
  });

  Duration durationAt(DateTime now) => (endedAt ?? now).difference(startedAt);

  Map<String, dynamic> toJson() => {
        'session_id': sessionId,
        'peer_id': peerId,
        'peer_name': peerName,
        'started_at': startedAt.toUtc().toIso8601String(),
        'ended_at': endedAt?.toUtc().toIso8601String(),
      };

  factory SbsSessionRecord.fromJson(Map<String, dynamic> json) =>
      SbsSessionRecord(
        sessionId: json['session_id'] as String,
        peerId: json['peer_id'] as String,
        peerName: json['peer_name'] as String,
        startedAt: DateTime.parse(json['started_at'] as String).toUtc(),
        endedAt: (json['ended_at'] as String?) == null
            ? null
            : DateTime.parse(json['ended_at'] as String).toUtc(),
      );

  SbsSessionRecord endAt(DateTime time) => SbsSessionRecord(
        sessionId: sessionId,
        peerId: peerId,
        peerName: peerName,
        startedAt: startedAt,
        endedAt: time.toUtc(),
      );
}

class SbsSessionHistory {
  static const int maxCompletedRecords = 200;

  final File file;
  final File _lockFile;

  SbsSessionHistory(this.file) : _lockFile = File('${file.path}.lock');

  static Future<SbsSessionHistory> forCurrentUser() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final directory =
        Directory('${supportDirectory.path}${Platform.pathSeparator}sbsdesk');
    return SbsSessionHistory(
        File('${directory.path}${Platform.pathSeparator}session-history.json'));
  }

  Future<List<SbsSessionRecord>> completed() => _withLock(() async {
        final records = await _readUnlocked();
        final result = records
            .where((record) => record.endedAt != null)
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return result;
      });

  Future<void> clearCompleted() => _withLock(() async {
        final records = await _readUnlocked();
        await _writeUnlocked(
            records.where((record) => record.endedAt == null).toList());
      });

  Future<void> recordStarted({
    required String sessionId,
    required String peerId,
    required String peerName,
    required DateTime startedAt,
  }) =>
      _withLock(() async {
        final records = await _readUnlocked();
        final index = records.indexWhere((record) =>
            record.sessionId == sessionId && record.endedAt == null);
        if (index >= 0) {
          // A remote view can be re-created while the session itself remains
          // open. Keep one record and preserve the earliest observed start.
          if (startedAt.toUtc().isBefore(records[index].startedAt)) {
            records[index] = SbsSessionRecord(
              sessionId: records[index].sessionId,
              peerId: records[index].peerId,
              peerName: records[index].peerName,
              startedAt: startedAt.toUtc(),
            );
            await _writeUnlocked(_limit(records));
          }
          return;
        }
        records.add(SbsSessionRecord(
          sessionId: sessionId,
          peerId: peerId,
          peerName: peerName,
          startedAt: startedAt.toUtc(),
        ));
        await _writeUnlocked(_limit(records));
      });

  Future<void> recordEnded({
    required String sessionId,
    required DateTime endedAt,
  }) =>
      _withLock(() async {
        final records = await _readUnlocked();
        final index = records.indexWhere((record) =>
            record.sessionId == sessionId && record.endedAt == null);
        if (index < 0) return;
        records[index] = records[index].endAt(endedAt);
        await _writeUnlocked(_limit(records));
      });

  Future<T> _withLock<T>(Future<T> Function() action) async {
    await file.parent.create(recursive: true);
    final lock = await _lockFile.open(mode: FileMode.append);
    var locked = false;
    try {
      while (!locked) {
        try {
          await lock.lock(FileLock.exclusive);
          locked = true;
        } on FileSystemException catch (error) {
          // Windows reports a sharing violation instead of waiting when a
          // different window currently owns the lock range.
          if (error.osError?.errorCode != 33) rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }
      return await action();
    } finally {
      if (locked) await lock.unlock();
      await lock.close();
    }
  }

  Future<List<SbsSessionRecord>> _readUnlocked() async {
    if (!await file.exists()) return [];
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! List) {
      throw const FormatException('Invalid SBS Desk session history.');
    }
    return decoded
        .whereType<Map>()
        .map((record) =>
            SbsSessionRecord.fromJson(Map<String, dynamic>.from(record)))
        .toList();
  }

  Future<void> _writeUnlocked(List<SbsSessionRecord> records) =>
      file.writeAsString(
        jsonEncode(records.map((record) => record.toJson()).toList()),
        flush: true,
      );

  List<SbsSessionRecord> _limit(List<SbsSessionRecord> records) {
    final active = records.where((record) => record.endedAt == null).toList();
    final completed = records.where((record) => record.endedAt != null).toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return [
      ...active,
      ...completed.take(maxCompletedRecords > active.length
          ? maxCompletedRecords - active.length
          : 0),
    ];
  }
}
