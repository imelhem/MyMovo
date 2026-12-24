// Port of legacy-rn/src/utils/share-report-pdf.ts: print the report HTML to
// an A4 PDF in the cache folder, then hand it to the share sheet (or, where
// sharing is unavailable, the print dialog).
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../core/utils/device_media.dart';

/// A4 at 72 dpi (the default `PdfPageFormat.standard`), legacy's 595 x 842.
Future<Uint8List> _printA4(String html) =>
    // Deprecated upstream but still maintained (6.0.0 fixed an Android
    // hang). It renders through the platform WebView exactly as expo-print
    // did, which keeps the legacy HTML template the single source of layout.
    // ignore: deprecated_member_use
    Printing.convertHtml(html: html); // default format: A4

/// [convert] and [cacheDir] are seams for tests.
Future<void> shareReportPdf(
  DeviceMedia media,
  String html,
  String filename, {
  Future<Uint8List> Function(String html) convert = _printA4,
  Future<Directory> Function() cacheDir = getTemporaryDirectory,
}) async {
  final bytes = await convert(html);
  final file = File('${(await cacheDir()).path}/$filename');
  await file.writeAsBytes(bytes, flush: true);
  if (media.canShare) {
    await media.share(file.path, 'application/pdf');
  } else {
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: filename);
  }
}
