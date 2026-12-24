// Port of legacy-rn/src/utils/attachment-export.ts.
import 'dart:io';

import 'package:path/path.dart' as p;

import 'device_media.dart';

enum AttachmentExport { saved, shared, cancelled, unavailable }

/// Legacy `attachmentMime`: from the extension, defaulting to JPEG.
String attachmentMime(String uri) {
  final ext = uri.split(RegExp('[?#]')).first.split('.').last.toLowerCase();
  return const {
        'png': 'image/png',
        'webp': 'image/webp',
        'gif': 'image/gif',
        'heic': 'image/heic',
        'heif': 'image/heif',
        'avif': 'image/avif',
        'pdf': 'application/pdf',
      }[ext] ??
      'image/jpeg';
}

/// Legacy `downloadAttachment`. On iOS the share sheet saves it; elsewhere
/// the user picks where a separate, uniquely named copy goes.
Future<AttachmentExport> downloadAttachment(
  DeviceMedia media,
  File source, {
  DateTime? now,
}) async {
  if (!source.existsSync()) throw StateError('Attachment unavailable');
  final mime = attachmentMime(source.path);
  if (media.savesThroughShareSheet) {
    if (!media.canShare) throw StateError('Sharing unavailable');
    await media.share(source.path, mime);
    return AttachmentExport.shared;
  }
  final ext = p.extension(source.path).isEmpty
      ? '.jpg'
      : p.extension(source.path);
  final ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final saved = await media.saveCopy(
    'mymovo-attachment-$ms$ext',
    await source.readAsBytes(),
    mime,
  );
  return saved ? AttachmentExport.saved : AttachmentExport.cancelled;
}

/// Legacy `shareAttachment`.
Future<AttachmentExport> shareAttachment(DeviceMedia media, File source) async {
  if (!media.canShare) return AttachmentExport.unavailable;
  if (!source.existsSync()) throw StateError('Attachment unavailable');
  return await media.share(source.path, attachmentMime(source.path))
      ? AttachmentExport.shared
      : AttachmentExport.cancelled;
}
