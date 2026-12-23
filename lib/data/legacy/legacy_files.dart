import 'dart:io';

import 'package:path/path.dart' as p;

import '../db/legacy_location.dart';

/// Resolves photo and attachment URIs stored by the legacy app (plan §4.4).
///
/// The legacy app saved absolute `file://` URIs (expo-file-system
/// `File.uri`), e.g. `file:///…/Application/<UUID>/Documents/vehicle-photos/x.jpg`.
/// On iOS the container path can change (reinstall, restore to a new phone,
/// OS migration), which leaves those URIs pointing nowhere. The file itself
/// lives in a known folder under the document root, so resolve by that.
abstract final class LegacyFiles {
  static const folders = [
    LegacyLocation.photosFolder,
    LegacyLocation.attachmentsFolder,
  ];

  /// The file for [uri] under [documentRoot], or null if [uri] isn't a legacy
  /// photo/attachment URI. The stored URI is tried first, so an unchanged
  /// path costs one `exists` check.
  static File? resolve(String uri, Directory documentRoot) {
    final parsed = Uri.tryParse(uri);
    if (parsed == null || (parsed.scheme != 'file' && parsed.scheme != '')) {
      return null;
    }
    final stored = File(parsed.toFilePath());
    if (stored.existsSync()) return stored;
    final segments = parsed.pathSegments;
    for (var i = segments.length - 2; i >= 0; i--) {
      if (folders.contains(segments[i])) {
        return File(p.joinAll([documentRoot.path, ...segments.sublist(i)]));
      }
    }
    return null;
  }
}
