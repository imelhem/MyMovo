// Port of legacy-rn/src/backup/store.ts: the backup folder, the share sheet
// and the file picker. The folder is legacy's own, `<Paths.document>/backups`,
// so backups the legacy app made are listed and restorable after the update.
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/utils/device_media.dart';
import '../db/legacy_location.dart';
import 'types.dart';

const backupFolder = 'backups';

abstract class BackupStore {
  /// Newest first.
  Future<List<StoredBackup>> list();

  /// Overwrites an existing file of the same name.
  Future<StoredBackup> write(String name, String contents);
  Future<String> read(String uri);
  Future<void> delete(String uri);

  /// Hands the file to the user (the share sheet). False when the device
  /// cannot share, so the UI can say the file is still in the folder.
  Future<bool> present(StoredBackup entry);

  /// The system picker. Null when the user cancels.
  Future<String?> pick();
}

class FileBackupStore implements BackupStore {
  FileBackupStore(this._root, this._media);

  /// The document root; the folder is created under it on first use.
  final Future<Directory> Function() _root;
  final DeviceMedia _media;

  Future<Directory> _dir() async {
    final dir = Directory(p.join((await _root()).path, backupFolder));
    await dir.create(recursive: true);
    return dir;
  }

  static StoredBackup _describe(File file) {
    final stat = file.statSync();
    return StoredBackup(
      uri: file.path,
      name: p.basename(file.path),
      sizeBytes: stat.type == FileSystemEntityType.notFound ? 0 : stat.size,
      modifiedAt: stat.type == FileSystemEntityType.notFound
          ? 0
          : stat.modified.millisecondsSinceEpoch,
    );
  }

  @override
  Future<List<StoredBackup>> list() async {
    final dir = await _dir();
    return [
      for (final entry in dir.listSync())
        if (entry is File && entry.path.endsWith('.$backupExtension'))
          _describe(entry),
    ]..sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
  }

  @override
  Future<StoredBackup> write(String name, String contents) async {
    final file = File(p.join((await _dir()).path, name));
    await file.writeAsString(contents, encoding: utf8, flush: true);
    return _describe(file);
  }

  @override
  Future<String> read(String uri) => File(_path(uri)).readAsString();

  @override
  Future<void> delete(String uri) => File(_path(uri)).delete();

  @override
  Future<bool> present(StoredBackup entry) async {
    if (!_media.canShare) return false;
    await _media.share(entry.uri, backupMimeType);
    return true;
  }

  @override
  Future<String?> pick() async {
    // `.mymovo` is JSON, but pickers report it under several MIME types, so
    // any file is accepted and the envelope check decides.
    final file = await FilePicker.pickFile();
    return file?.path;
  }

  /// Legacy rows and pickers may hand over `file://` URIs.
  static String _path(String uri) =>
      uri.startsWith('file://') ? Uri.parse(uri).toFilePath() : uri;
}

final backupStoreProvider = Provider<BackupStore>(
  (ref) => FileBackupStore(
    LegacyLocation.documentRoot,
    ref.watch(deviceMediaProvider),
  ),
);
