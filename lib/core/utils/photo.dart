// Port of legacy-rn/src/utils/photo.ts: photos are copied into the legacy
// document folders and stored as absolute `file://` URIs, as expo did.
import '../../data/legacy/legacy_files.dart';

import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import '../../data/db/legacy_location.dart';

final _random = Random();

Future<Directory> _folder(Directory root, String name) async =>
    Directory(p.join(root.path, name)).create(recursive: true);

Future<String> _copyInto(File source, File destination) async {
  try {
    await source.copy(destination.path);
  } catch (_) {
    if (destination.existsSync()) destination.deleteSync();
    await destination.writeAsBytes(await source.readAsBytes());
  }
  return Uri.file(destination.path).toString();
}

/// Legacy `saveVehiclePhoto`: `vehicle-photos/vehicle-<ms>.jpg`.
Future<String> saveVehiclePhoto(
  String sourcePath,
  Directory root, {
  DateTime? now,
}) async {
  final dir = await _folder(root, LegacyLocation.photosFolder);
  final ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
  return _copyInto(File(sourcePath), File(p.join(dir.path, 'vehicle-$ms.jpg')));
}

/// Legacy `saveAttachmentPhoto`: keeps a known image extension (else .jpg)
/// in `attachments/attachment-<ms>-<random>.<ext>`.
Future<String> saveAttachmentPhoto(
  String sourcePath,
  Directory root, {
  DateTime? now,
}) async {
  final extension =
      RegExp(
        r'\.(jpe?g|png|webp|heic|heif|gif|avif)$',
        caseSensitive: false,
      ).firstMatch(sourcePath.split(RegExp('[?#]')).first)?[0] ??
      '.jpg';
  final ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final tag = _random.nextInt(1 << 32).toRadixString(36);
  final dir = await _folder(root, LegacyLocation.attachmentsFolder);
  return _copyInto(
    File(sourcePath),
    File(p.join(dir.path, 'attachment-$ms-$tag$extension')),
  );
}

/// Legacy `removeVehiclePhoto` / `removeAttachmentPhoto`: deletes a local
/// `file:` URI, ignoring every error.
///
/// Deliberate change: with [documentRoot] the URI is resolved as for display
/// ([LegacyFiles.resolve]), so a photo stored under an old iOS container path
/// is deleted too instead of being left behind for good.
void removePhoto(String? uri, [Directory? documentRoot]) {
  if (uri == null || uri.isEmpty) return;
  try {
    final parsed = Uri.parse(uri);
    if (parsed.scheme != 'file') return;
    final file =
        (documentRoot == null
            ? null
            : LegacyFiles.resolve(uri, documentRoot)) ??
        File(parsed.toFilePath());
    if (file.existsSync()) file.deleteSync();
  } catch (_) {
    // ignore cleanup errors
  }
}
