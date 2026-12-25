// A copy of vehico.db taken before a schema step runs on existing data, as
// Milleem's `openLocalDatabase` does. The first Flutter launch over the RN
// app is such a step (user_version 0 → 1); so is every later onUpgrade.
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Launches that must open the database cleanly before the copy goes.
const snapshotLaunches = 3;

class DatabaseSnapshot {
  DatabaseSnapshot(this.file);

  /// The live database. Its `-wal` file is copied with it.
  final File file;

  static const _parts = ['', '-wal'];
  String get _launches => '${file.path}.snapshot-launches';
  String _path(int from) => '${file.path}.pre-v$from';

  /// The on-disk schema version when the database holds app data and is
  /// older than [latest], else null (a fresh install has nothing to lose).
  int? versionNeedingSnapshot(int latest) {
    if (!file.existsSync()) return null;
    // Fast path on every normal launch: user_version is bytes 60–63 of the
    // file header (big-endian). A header the WAL has not caught up with can
    // only read older, which falls through to the full check below.
    final header = _header();
    if (header != null && header >= latest) return null;
    final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      final hasData = db
          .select(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'vehicles'",
          )
          .isNotEmpty;
      final version =
          db.select('PRAGMA user_version').single.values.first! as int;
      return hasData && version < latest ? version : null;
    } finally {
      db.close();
    }
  }

  int? _header() {
    final raf = file.openSync();
    try {
      final bytes = raf.readSync(100);
      if (bytes.length < 100 ||
          String.fromCharCodes(bytes.sublist(0, 15)) != 'SQLite format 3') {
        return null;
      }
      return (bytes[60] << 24) |
          (bytes[61] << 16) |
          (bytes[62] << 8) |
          bytes[63];
    } finally {
      raf.closeSync();
    }
  }

  /// The version the current copy was taken at, or null.
  int? get version {
    final name = RegExp(
      '^${RegExp.escape(file.uri.pathSegments.last)}\\.pre-v(\\d+)\$',
    );
    for (final e in file.parent.listSync()) {
      final m = name.firstMatch(e.uri.pathSegments.last);
      if (m != null) return int.parse(m[1]!);
    }
    return null;
  }

  /// Copies the database, replacing any older copy. No connection may be
  /// open.
  void take(int from) {
    discard();
    for (final s in _parts) {
      final f = File('${file.path}$s');
      if (f.existsSync()) f.copySync('${_path(from)}$s');
    }
    File(_launches).writeAsStringSync('0', flush: true);
  }

  /// Puts the copy back over a database a failed step may have half
  /// changed. No connection may be open. False, changing nothing, when there
  /// is no copy.
  bool restore() {
    final from = version;
    if (from == null) return false;
    for (final s in [..._parts, '-shm']) {
      _deleteIfExists('${file.path}$s');
    }
    for (final s in _parts) {
      final f = File('${_path(from)}$s');
      if (f.existsSync()) f.renameSync('${file.path}$s');
    }
    _deleteIfExists(_launches);
    return true;
  }

  /// Counts a clean launch; deletes the copy after [snapshotLaunches].
  void noteCleanLaunch() {
    if (version == null) return;
    final f = File(_launches);
    final n =
        (f.existsSync() ? int.tryParse(f.readAsStringSync().trim()) ?? 0 : 0) +
        1;
    if (n >= snapshotLaunches) return discard();
    f.writeAsStringSync('$n', flush: true);
  }

  void discard() {
    final from = version;
    if (from != null) {
      for (final s in _parts) {
        _deleteIfExists('${_path(from)}$s');
      }
    }
    _deleteIfExists(_launches);
  }

  void _deleteIfExists(String path) {
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  }
}
