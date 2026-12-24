import 'dart:typed_data';

import 'package:mymovo/core/utils/device_media.dart';

/// A scripted [DeviceMedia] that records what was asked of it.
class FakeMedia implements DeviceMedia {
  Future<List<String>> Function() onPick = () async => [];
  Future<String?> Function() onCamera = () async => null;
  bool shareable = true;
  bool iosStyle = false;
  bool saveAccepted = true;
  final shared = <(String, String)>[];
  final savedCopies = <(String, String)>[];
  final sharedTexts = <String>[];
  Future<bool> Function(String text)? onShareText;

  @override
  Future<List<String>> pickImages() => onPick();
  @override
  Future<String?> takePhoto() => onCamera();
  @override
  bool get canShare => shareable;
  @override
  bool get savesThroughShareSheet => iosStyle;
  @override
  Future<bool> share(String path, String mimeType) async {
    shared.add((path, mimeType));
    return true;
  }

  @override
  Future<bool> shareText(String text, {String? title}) async {
    sharedTexts.add(text);
    return onShareText?.call(text) ?? true;
  }

  @override
  Future<bool> saveCopy(
    String fileName,
    Uint8List bytes,
    String mimeType,
  ) async {
    if (saveAccepted) savedCopies.add((fileName, mimeType));
    return saveAccepted;
  }
}
