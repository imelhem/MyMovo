// Ports legacy-rn/test/unit/utils/attachment-export.test.ts.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/utils/attachment_export.dart';
import 'package:mymovo/core/utils/photo.dart';
import 'package:path/path.dart' as p;

import '../../support/fake_media.dart';

void main() {
  late Directory dir;
  late File receipt;
  late FakeMedia media;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('export');
    receipt = File(p.join(dir.path, 'receipt.png'))..writeAsBytesSync([1, 2]);
    media = FakeMedia();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'exports a separate Android copy in the user-selected location',
    () async {
      expect(await downloadAttachment(media, receipt), AttachmentExport.saved);
      expect(
        media.savedCopies.single.$1,
        matches(r'^mymovo-attachment-\d+\.png$'),
      );
      expect(media.savedCopies.single.$2, 'image/png');
      expect(receipt.existsSync(), isTrue);
    },
  );

  test('cancelling the save dialog reports cancelled', () async {
    media.saveAccepted = false;
    expect(
      await downloadAttachment(media, receipt),
      AttachmentExport.cancelled,
    );
  });

  test('shares the attachment itself with its MIME type', () async {
    expect(await shareAttachment(media, receipt), AttachmentExport.shared);
    expect(media.shared.single, (receipt.path, 'image/png'));
  });

  test('reports unavailable sharing and uses Save to Files through the iOS share sheet', () async {
    media.shareable = false;
    expect(await shareAttachment(media, receipt), AttachmentExport.unavailable);
    expect(media.shared, isEmpty);
    media
      ..shareable = true
      ..iosStyle = true;
    expect(await downloadAttachment(media, receipt), AttachmentExport.shared);
    expect(media.shared, hasLength(1));
    expect(media.savedCopies, isEmpty);
  });

  test('a missing file fails instead of exporting', () async {
    receipt.deleteSync();
    expect(downloadAttachment(media, receipt), throwsStateError);
    expect(media.savedCopies, isEmpty);
  });

  test('attachment MIME types follow the extension, defaulting to JPEG', () {
    expect(attachmentMime('file:///a/b.HEIC?x=1'), 'image/heic');
    expect(attachmentMime('file:///a/b'), 'image/jpeg');
    expect(attachmentMime('x.pdf'), 'application/pdf');
  });

  test(
    'attachment photos keep a known extension in the attachments folder',
    () async {
      final uri = await saveAttachmentPhoto(receipt.path, dir);
      expect(
        uri,
        matches(
          RegExp(r'^file:///.*/attachments/attachment-\d+-[0-9a-z]+\.png$'),
        ),
      );
      final copy = File(Uri.parse(uri).toFilePath());
      expect(copy.readAsBytesSync(), [1, 2]);
      removePhoto(uri);
      expect(copy.existsSync(), isFalse);
      final other = File(p.join(dir.path, 'photo.bin'))..writeAsBytesSync([3]);
      expect(await saveAttachmentPhoto(other.path, dir), endsWith('.jpg'));
    },
  );
}
