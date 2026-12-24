// Port of legacy-rn/test/unit/utils/share-report-pdf.test.ts.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/shared/share_report_pdf.dart';

import '../support/fake_media.dart';

void main() {
  test(
    'creates the PDF and shares the named PDF file instead of text',
    () async {
      final dir = await Directory.systemTemp.createTemp('pdf');
      addTearDown(() => dir.delete(recursive: true));
      final media = FakeMedia();
      final printed = <String>[];
      await shareReportPdf(
        media,
        '<html>Current report</html>',
        'MyMovo-report.pdf',
        convert: (html) async {
          printed.add(html);
          return Uint8List.fromList([37, 80, 68, 70]); // %PDF
        },
        cacheDir: () async => dir,
      );
      expect(printed, ['<html>Current report</html>']);
      final path = '${dir.path}/MyMovo-report.pdf';
      expect(File(path).readAsBytesSync(), [37, 80, 68, 70]);
      expect(media.shared, [(path, 'application/pdf')]);
      expect(media.sharedTexts, isEmpty);
    },
  );
}
