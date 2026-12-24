// Port of legacy-rn/src/components/attachment-field.tsx: photo receipts stay
// local; removing one changes the draft, not the saved file.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../core/utils/attachment_export.dart';
import '../../core/utils/device_media.dart';
import '../../core/utils/photo.dart';
import '../../data/legacy/legacy_files.dart';
import '../../l10n/gen/app_localizations.dart';
import '../alert.dart';
import 'tw.dart';
import 'vehicle_dropdown.dart' show DashedBorderPainter, documentRootProvider;

/// Legacy `parseAttachments`: JSON arrays, a JSON string, or an old plain
/// URI; empty and duplicate entries dropped.
List<String> parseAttachments(String? raw) {
  if (raw == null || raw.trim().isEmpty) return [];
  Object? parsed;
  try {
    parsed = jsonDecode(raw);
  } on FormatException {
    return [raw];
  }
  final values = parsed is List
      ? parsed
      : parsed is String
      ? [parsed]
      : const [];
  return {
    for (final v in values)
      if (v is String && v.trim().isNotEmpty) v,
  }.toList();
}

class AttachmentField extends ConsumerStatefulWidget {
  const AttachmentField({
    super.key,
    this.label,
    required this.value,
    this.onChanged,
    this.readOnly = false,
    this.onBusyChanged,
  });

  final String? label;
  final List<String> value;
  final ValueChanged<List<String>>? onChanged;
  final bool readOnly;
  final ValueChanged<bool>? onBusyChanged;

  @override
  ConsumerState<AttachmentField> createState() => _AttachmentFieldState();
}

class _AttachmentFieldState extends ConsumerState<AttachmentField> {
  var _busy = false;
  var _failed = false;
  var _exporting = false;
  var _exportMessage = '';
  final _broken = <String>{};
  late List<String> _latest = widget.value;

  @override
  void didUpdateWidget(AttachmentField old) {
    super.didUpdateWidget(old);
    _latest = widget.value;
  }

  void _setWorking(bool next) {
    if (!mounted) return;
    setState(() => _busy = next);
    widget.onBusyChanged?.call(next);
  }

  void _emit(List<String> next) {
    _latest = next;
    widget.onChanged?.call(next);
  }

  Future<void> _pick(bool fromCamera) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final media = ref.read(deviceMediaProvider);
    final saved = <String>[];
    setState(() => _failed = false);
    _setWorking(true);
    try {
      final List<String> picked;
      try {
        picked = fromCamera
            ? [?await media.takePhoto()]
            : await media.pickImages();
      } on MediaAccessDenied {
        if (mounted) {
          await showAlert(
            context,
            l.commonPermissionsRequired,
            fromCamera
                ? l.commonPermissionsCameraAccess
                : l.commonPermissionsPhotoAccess,
          );
        }
        return;
      }
      if (picked.isEmpty || !mounted) return;
      final root = await ref.read(documentRootProvider.future);
      for (final path in picked) {
        saved.add(await saveAttachmentPhoto(path, root));
      }
      if (!mounted) {
        saved.forEach(removePhoto);
        return;
      }
      _emit({..._latest, ...saved}.toList());
    } catch (_) {
      saved.forEach(removePhoto);
      if (mounted) {
        setState(() => _failed = true);
        await showAlert(
          context,
          l.commonPermissionsCouldNotAddPhoto,
          l.commonPermissionsTryAnother,
        );
      }
    } finally {
      _setWorking(false);
    }
  }

  File? _file(String uri) {
    final root = ref.read(documentRootProvider).value;
    return root == null ? null : LegacyFiles.resolve(uri, root);
  }

  Future<void> _export(String uri, bool share, [StateSetter? also]) async {
    if (_exporting) return;
    final l = AppLocalizations.of(context);
    final media = ref.read(deviceMediaProvider);
    void update(VoidCallback fn) {
      if (!mounted) return;
      setState(fn);
      also?.call(() {});
    }

    update(() {
      _exporting = true;
      _exportMessage = '';
    });
    try {
      final file = _file(uri);
      if (file == null) throw StateError('Attachment unavailable');
      final result = share
          ? await shareAttachment(media, file)
          : await downloadAttachment(media, file);
      if (result != AttachmentExport.cancelled) {
        update(
          () => _exportMessage = switch (result) {
            AttachmentExport.unavailable => l.commonAttachmentsShareUnavailable,
            AttachmentExport.saved => l.commonAttachmentsDownloaded,
            _ when !share && media.savesThroughShareSheet =>
              l.commonAttachmentsSaveWithFiles,
            _ => l.commonAttachmentsShared,
          },
        );
      }
    } catch (_) {
      update(() => _exportMessage = l.commonAttachmentsExportFailed);
    } finally {
      update(() => _exporting = false);
    }
  }

  Widget _actions(String uri, [StateSetter? also]) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget action(String label, IconData icon, bool share) => Pressed(
      semanticLabel: label,
      onTap: _exporting ? null : () => _export(uri, share, also),
      child: Container(
        constraints: BoxConstraints(minHeight: sp(10)),
        padding: EdgeInsets.all(sp(2)),
        decoration: BoxDecoration(
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(radiusLg),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: sp(1),
            children: [
              Icon(icon, size: 16, color: p.brand),
              Text(label, style: tw(TwSize.xs, TwWeight.semibold, p.brand)),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: sp(2)),
      child: Wrap(
        spacing: sp(2),
        runSpacing: sp(2),
        children: [
          action(l.commonAttachmentsDownload, Ionicons.downloadOutline, false),
          action(l.commonAttachmentsShare, Ionicons.shareSocialOutline, true),
        ],
      ),
    );
  }

  Widget _thumb(String uri) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final width = widget.readOnly ? 160.0 : 72.0;
    final height = widget.readOnly ? 120.0 : 72.0;
    final file = _file(uri);
    final unavailable = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radiusXl),
      ),
      // RN lets the label spill past the 72px tile; the image clips it.
      child: OverflowBox(
        maxHeight: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: sp(2),
          children: [
            Icon(Ionicons.imageOutline, size: 28, color: p.foregroundMuted),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(2)),
              child: Text(
                l.commonAttachmentsUnavailable,
                textAlign: TextAlign.center,
                style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
              ),
            ),
          ],
        ),
      ),
    );
    return Container(
      width: width,
      height: height,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          file ?? File(''),
          width: width,
          height: height,
          fit: BoxFit.cover,
          cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (_, _, _) {
            if (!_broken.contains(uri)) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => mounted ? setState(() => _broken.add(uri)) : null,
              );
            }
            return unavailable;
          },
        ),
      ),
    );
  }

  Future<void> _preview(String uri) async {
    final file = _file(uri);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => StatefulBuilder(
          builder: (context, setPreview) {
            final p = context.palette;
            final l = AppLocalizations.of(context);
            return Material(
              color: p.background,
              child: Padding(
                padding: EdgeInsets.all(sp(6)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Padding(
                        padding: EdgeInsets.only(top: sp(8)),
                        child: Pressed(
                          semanticLabel: l.commonClose,
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: sp(12),
                            height: sp(12),
                            decoration: BoxDecoration(
                              color: p.card,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Ionicons.close,
                              size: 26,
                              color: p.foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Image.file(
                        file ?? File(''),
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Center(
                          child: Text(
                            l.commonAttachmentsUnavailable,
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foregroundMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.readOnly) _actions(uri, setPreview),
                    if (_exportMessage.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: sp(2)),
                        child: Text(
                          _exportMessage,
                          style: tw(
                            TwSize.sm,
                            TwWeight.regular,
                            p.foregroundMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Widget _addButton(IconData icon, Color color, String label, bool camera) {
    final p = context.palette;
    return Semantics(
      enabled: !_busy,
      child: Pressed(
        semanticLabel: label,
        onTap: _busy ? null : () => _pick(camera),
        child: CustomPaint(
          foregroundPainter: DashedBorderPainter(p.border, radius: radiusXl),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(radiusXl),
            ),
            child: Icon(icon, size: 25, color: color),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    ref.watch(documentRootProvider);
    final value = widget.value;
    final title =
        widget.label ??
        (value.isNotEmpty
            ? l.commonAttachmentsTitle(value.length)
            : l.commonAttachmentsNone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(2),
      children: [
        Text(title, style: tw(TwSize.sm, TwWeight.medium, p.foreground)),
        Wrap(
          spacing: sp(3),
          runSpacing: sp(3),
          children: [
            for (final uri in value)
              SizedBox(
                width: widget.readOnly ? 160 : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Pressed(
                          opacity: 1,
                          semanticLabel: l.commonAttachmentsPreview,
                          onTap: () => _preview(uri),
                          child: ExcludeSemantics(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _thumb(uri),
                                if (widget.readOnly)
                                  Padding(
                                    padding: EdgeInsets.only(top: sp(1)),
                                    child: Text(
                                      l.commonAttachmentsPreview,
                                      style: tw(
                                        TwSize.xs,
                                        TwWeight.regular,
                                        p.foregroundMuted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (widget.readOnly) _actions(uri),
                      ],
                    ),
                    if (!widget.readOnly)
                      PositionedDirectional(
                        top: -sp(1),
                        end: -sp(1),
                        child: Pressed(
                          semanticLabel: l.commonAttachmentsRemove,
                          onTap: _busy
                              ? null
                              : () => _emit([
                                  for (final u in _latest)
                                    if (u != uri) u,
                                ]),
                          child: Container(
                            width: sp(7),
                            height: sp(7),
                            decoration: BoxDecoration(
                              color: p.danger,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Ionicons.close,
                              size: 14,
                              color: p.onBrand,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (!widget.readOnly) ...[
              _addButton(
                _busy ? Ionicons.hourglassOutline : Ionicons.imageOutline,
                p.brand,
                l.commonAttachmentsAdd,
                false,
              ),
              _addButton(
                Ionicons.cameraOutline,
                p.foregroundMuted,
                l.commonAttachmentsTakePhoto,
                true,
              ),
            ],
          ],
        ),
        if (_exportMessage.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              _exportMessage,
              style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
            ),
          ),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(
              l.commonPermissionsTryAnother,
              style: tw(TwSize.xs, TwWeight.regular, p.danger),
            ),
          ),
        if (_busy)
          Text(
            l.commonSaving,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
      ],
    );
  }
}
