import 'package:mymovo/data/backup/store.dart';
import 'package:mymovo/data/backup/types.dart';

/// An in-memory backup folder that records what was asked of it.
class FakeBackupStore implements BackupStore {
  final files = <String, String>{};
  final modified = <String, int>{};
  final shared = <String>[];
  final deleted = <String>[];
  bool shareable = true;
  String? picked;
  var picks = 0;
  var _clock = 1000;

  static String uriOf(String name) => '/backups/$name';

  @override
  Future<List<StoredBackup>> list() async => [
    for (final e in files.entries)
      StoredBackup(
        uri: e.key,
        name: e.key.split('/').last,
        sizeBytes: e.value.length,
        modifiedAt: modified[e.key]!,
      ),
  ]..sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));

  @override
  Future<StoredBackup> write(String name, String contents) async {
    final uri = uriOf(name);
    files[uri] = contents;
    modified[uri] = _clock += 1000;
    return (await list()).firstWhere((b) => b.uri == uri);
  }

  @override
  Future<String> read(String uri) async =>
      files[uri] ?? (throw StateError('missing $uri'));

  @override
  Future<void> delete(String uri) async {
    deleted.add(uri);
    files.remove(uri);
  }

  @override
  Future<bool> present(StoredBackup entry) async {
    if (!shareable) return false;
    shared.add(entry.uri);
    return true;
  }

  @override
  Future<String?> pick() async {
    picks++;
    return picked;
  }
}
