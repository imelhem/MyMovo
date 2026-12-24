// Ports legacy-rn/test/unit/components/attachment-field.test.tsx.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mymovo/core/utils/device_media.dart';
import 'package:mymovo/shared/widgets/attachment_field.dart';
import 'package:mymovo/shared/widgets/vehicle_dropdown.dart'
    show documentRootProvider;
import 'package:path/path.dart' as p;

import '../support/fake_media.dart';
import '../support/pump_app.dart';

void main() {
  late Directory root;
  late FakeMedia media;
  setUp(() {
    root = Directory.systemTemp.createTempSync('attachments');
    media = FakeMedia();
  });
  tearDown(() => root.deleteSync(recursive: true));

  File source(String name) =>
      File(p.join(root.path, name))..writeAsBytesSync([1, 2, 3]);

  Future<void> pumpField(
    WidgetTester tester, {
    required List<String> value,
    ValueChanged<List<String>>? onChanged,
    ValueChanged<bool>? onBusy,
    bool readOnly = false,
  }) => pumpInApp(
    tester,
    AttachmentField(
      value: value,
      onChanged: onChanged,
      onBusyChanged: onBusy,
      readOnly: readOnly,
    ),
    overrides: [
      deviceMediaProvider.overrideWithValue(media),
      documentRootProvider.overrideWith((_) async => root),
    ],
  );

  /// Lets real file IO finish, then renders the result.
  Future<void> drain(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('adds every selected photo and keeps existing attachments', (
    tester,
  ) async {
    final one = source('one.jpg'), two = source('two.png');
    media.onPick = () async => [one.path, two.path];
    final changes = <List<String>>[];
    final busy = <bool>[];
    await pumpField(
      tester,
      value: ['existing'],
      onChanged: changes.add,
      onBusy: busy.add,
    );
    await tester.tap(find.bySemanticsLabel('Add attachment'));
    await drain(tester);
    final next = changes.single;
    expect(next, hasLength(3));
    expect(next.first, 'existing');
    expect(next[1], matches(r'/attachments/attachment-\d+-\w+\.jpg$'));
    expect(next[2], endsWith('.png'));
    expect(File(Uri.parse(next[1]).toFilePath()).existsSync(), isTrue);
    expect(busy.first, isTrue);
    expect(busy.last, isFalse);
  });

  testWidgets('cancellation leaves the draft unchanged', (tester) async {
    final changes = <List<String>>[];
    await pumpField(tester, value: [], onChanged: changes.add);
    await tester.tap(find.bySemanticsLabel('Add attachment'));
    await drain(tester);
    expect(changes, isEmpty);
    expect(Directory(p.join(root.path, 'attachments')).existsSync(), isFalse);
  });

  testWidgets(
    'removing a photo does not delete a saved record file before save',
    (tester) async {
      final saved = source('saved-receipt.jpg');
      final changes = <List<String>>[];
      await pumpField(
        tester,
        value: [Uri.file(saved.path).toString()],
        onChanged: changes.add,
      );
      await tester.tap(find.bySemanticsLabel('Remove attachment'));
      expect(changes.single, isEmpty);
      expect(saved.existsSync(), isTrue);
    },
  );

  testWidgets('camera denial is handled and clears busy state', (tester) async {
    media.onCamera = () async => throw MediaAccessDenied();
    final busy = <bool>[];
    await pumpField(tester, value: [], onChanged: (_) {}, onBusy: busy.add);
    await tester.tap(find.bySemanticsLabel('Take photo'));
    await tester.pumpAndSettle();
    expect(find.text('Permission required'), findsOneWidget);
    expect(find.textContaining('camera access'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(busy.last, isFalse);
  });

  testWidgets(
    'a copy failure reports an error and does not save broken attachment references',
    (tester) async {
      media.onPick = () async => [p.join(root.path, 'missing.jpg')];
      final changes = <List<String>>[];
      await pumpField(tester, value: [], onChanged: changes.add);
      await tester.tap(find.bySemanticsLabel('Add attachment'));
      await drain(tester);
      expect(changes, isEmpty);
      expect(find.text('Could not add photo'), findsOneWidget);
    },
  );

  testWidgets('opens a full-size image preview', (tester) async {
    await pumpField(tester, value: ['receipt'], onChanged: (_) {});
    await tester.tap(find.bySemanticsLabel('View attachment'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
  });

  test(
    'reads JSON arrays, old plain URIs and quoted URIs without duplicates',
    () {
      expect(parseAttachments('["a","",null,"a","b"]'), ['a', 'b']);
      expect(parseAttachments('file:///old.jpg'), ['file:///old.jpg']);
      expect(parseAttachments('"file:///quoted.jpg"'), ['file:///quoted.jpg']);
      expect(parseAttachments(null), isEmpty);
    },
  );

  testWidgets('saved-record galleries allow preview without editing controls', (
    tester,
  ) async {
    await pumpField(tester, value: ['receipt'], readOnly: true);
    expect(find.bySemanticsLabel('View attachment'), findsOneWidget);
    expect(find.bySemanticsLabel('Add attachment'), findsNothing);
    expect(find.bySemanticsLabel('Remove attachment'), findsNothing);
  });

  testWidgets('offers download and sharing in read-only attachment views', (
    tester,
  ) async {
    final receipt = source('receipt.jpg');
    await pumpField(
      tester,
      value: [Uri.file(receipt.path).toString()],
      readOnly: true,
    );
    await tester.tap(find.bySemanticsLabel('Download'));
    await drain(tester);
    expect(media.savedCopies, hasLength(1));
    expect(find.text('Attachment saved.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Share'));
    await drain(tester);
    expect(media.shared, hasLength(1));
    expect(find.bySemanticsLabel('Remove attachment'), findsNothing);
  });
}
