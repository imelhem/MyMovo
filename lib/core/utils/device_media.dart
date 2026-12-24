// The device's photo picker, camera, share sheet and save dialog, behind one
// interface so the fields that use them can be tested.
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

/// The user refused camera (or photo library) access.
class MediaAccessDenied implements Exception {}

abstract class DeviceMedia {
  /// Library paths, or an empty list if the user cancelled.
  Future<List<String>> pickImages();

  /// A photo path, or null if the user cancelled. Throws [MediaAccessDenied].
  Future<String?> takePhoto();

  bool get canShare;

  /// Opens the share sheet; false when the user dismissed it.
  Future<bool> share(String path, String mimeType);

  /// Shares [text] through the share sheet; false when dismissed.
  Future<bool> shareText(String text, {String? title});

  /// Asks where to save a copy; false when the user cancelled.
  Future<bool> saveCopy(String fileName, Uint8List bytes, String mimeType);

  /// iOS saves through the share sheet ("Save to Files").
  bool get savesThroughShareSheet;
}

class PlatformDeviceMedia implements DeviceMedia {
  final _picker = ImagePicker();

  static bool _denied(PlatformException e) =>
      e.code.contains('access_denied') || e.code.contains('permission');

  @override
  Future<List<String>> pickImages() async {
    try {
      final files = await _picker.pickMultiImage(imageQuality: 80);
      return [for (final f in files) f.path];
    } on PlatformException catch (e) {
      if (_denied(e)) throw MediaAccessDenied();
      rethrow;
    }
  }

  @override
  Future<String?> takePhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      return file?.path;
    } on PlatformException catch (e) {
      if (_denied(e)) throw MediaAccessDenied();
      rethrow;
    }
  }

  @override
  bool get canShare => Platform.isAndroid || Platform.isIOS;

  @override
  Future<bool> share(String path, String mimeType) async {
    final result = await SharePlus.instance.share(
      ShareParams(files: [XFile(path, mimeType: mimeType)]),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<bool> shareText(String text, {String? title}) async {
    final result = await SharePlus.instance.share(
      ShareParams(text: text, title: title),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<bool> saveCopy(
    String fileName,
    Uint8List bytes,
    String mimeType,
  ) async =>
      await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: mimeType,
      ) !=
      null;

  @override
  bool get savesThroughShareSheet => Platform.isIOS;
}

final deviceMediaProvider = Provider<DeviceMedia>(
  (ref) => PlatformDeviceMedia(),
);
