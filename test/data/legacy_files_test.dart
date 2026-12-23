import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/data/legacy/legacy_files.dart';

void main() {
  late Directory root;
  setUp(() {
    root = Directory.systemTemp.createTempSync('mymovo_docs_');
    File('${root.path}/vehicle-photos/vehicle-1.jpg')
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('a stale iOS container path resolves to the current document root', () {
    const stale =
        'file:///var/mobile/Containers/Data/Application/OLD-UUID/Documents/vehicle-photos/vehicle-1.jpg';
    final f = LegacyFiles.resolve(stale, root)!;
    expect(f.path, '${root.path}/vehicle-photos/vehicle-1.jpg');
    expect(f.existsSync(), isTrue);
  });

  test('an unchanged path is used as stored', () {
    final uri = Uri.file('${root.path}/vehicle-photos/vehicle-1.jpg')
        .toString();
    expect(LegacyFiles.resolve(uri, root)!.existsSync(), isTrue);
  });

  test('non-legacy URIs are not resolved', () {
    expect(LegacyFiles.resolve('https://example.com/a.jpg', root), isNull);
    expect(LegacyFiles.resolve('file:///tmp/elsewhere/a.jpg', root), isNull);
  });
}
