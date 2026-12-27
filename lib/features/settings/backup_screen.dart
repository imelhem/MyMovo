// Port of legacy-rn/src/app/backup.tsx: export, import and manage backup
// files. The engine is lib/data/backup/; this screen orchestrates it.
// Both password fields share one value, as in legacy.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import '../../app/app_version.dart';
import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/platform/purchases/provider.dart';
import '../../data/backup/backup.dart';
import '../../data/backup/confirm_restore.dart';
import '../../data/backup/store.dart';
import '../../data/backup/types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/hooks/dynamic_type.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/card_segments.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/tw.dart';

/// Legacy `formatBytes`.
String formatBackupBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

/// Legacy `backup.errors.<code>`, else `unknown`.
String backupErrorMessage(AppLocalizations l, Object error) {
  if (error is! BackupException) return l.backupErrorsUnknown;
  return switch (error.code) {
    'corrupt_file' => l.backupErrorsCorruptFile,
    'decrypt_failed' => l.backupErrorsDecryptFailed,
    'delete_failed' => l.backupErrorsDeleteFailed,
    'empty_password' => l.backupErrorsEmptyPassword,
    'file_missing' => l.backupErrorsFileMissing,
    'invalid_schema' => l.backupErrorsInvalidSchema,
    'password_required' => l.backupErrorsPasswordRequired,
    'restore_failed' => l.backupErrorsRestoreFailed,
    'share_unavailable' => l.backupErrorsShareUnavailable,
    'unsupported_version' => l.backupErrorsUnsupportedVersion,
    'validation_failed' => l.backupErrorsValidationFailed,
    'weak_iterations' => l.backupErrorsWeakIterations,
    _ => l.backupErrorsUnknown,
  };
}

enum _Operation { export, restore, share, delete }

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen>
    with FocusTask<BackupScreen> {
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  List<StoredBackup> _backups = const [];
  var _listed = false;
  var _encrypted = false;
  var _passwordError = false;
  _Operation? _operation;
  var _operating = false;

  bool get _busy => _operation != null;

  @override
  String get focusPath => '/backup';

  @override
  void dispose() {
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  BackupService get _service => BackupService(
    ref.read(databaseProvider),
    ref.read(backupStoreProvider),
    appVersion: ref.read(appVersionProvider).value ?? '0.0.0',
  );

  @override
  Future<void> load(bool Function() isCurrent) async {
    try {
      final list = await ref.read(backupStoreProvider).list();
      if (isCurrent()) setState(() => _backups = list);
    } catch (error) {
      debugPrint('Backup list failed: $error');
    } finally {
      if (mounted) setState(() => _listed = true);
    }
  }

  Future<void> _refreshList() async {
    final list = await ref.read(backupStoreProvider).list();
    if (mounted) setState(() => _backups = list);
  }

  bool _requiresPro() {
    final purchases = ref.read(purchasesProvider);
    if (purchases.supported && (!purchases.ready || !purchases.hasPro)) {
      context.push('/pro');
      return true;
    }
    return false;
  }

  bool _begin(_Operation kind) {
    if (_operating) return false;
    _operating = true;
    setState(() => _operation = kind);
    return true;
  }

  void _finish() {
    _operating = false;
    if (mounted) setState(() => _operation = null);
  }

  Future<void> _export() async {
    if (_requiresPro()) return;
    if (_encrypted && _password.text.trim().isEmpty) {
      setState(() => _passwordError = true);
      _passwordFocus.requestFocus();
      return;
    }
    if (!_begin(_Operation.export)) return;
    final l = AppLocalizations.of(context);
    try {
      final result = await _service.exportBackup(
        encrypt: _encrypted,
        password: _encrypted ? _password.text : null,
      );
      await _refreshList();
      if (!mounted) return;
      await showAlert(
        context,
        l.backupExportTitle,
        l.backupStatusExportedSaved(
          formatBackupBytes(result.stored.sizeBytes),
          result.stored.name,
        ),
      );
    } catch (error) {
      if (mounted) {
        await showAlert(context, l.commonError, backupErrorMessage(l, error));
      }
    } finally {
      _finish();
    }
  }

  Future<void> _share(StoredBackup entry) async {
    if (!_begin(_Operation.share)) return;
    final l = AppLocalizations.of(context);
    try {
      final shared = await ref.read(backupStoreProvider).present(entry);
      if (!shared && mounted) {
        await showAlert(context, l.commonError, l.backupErrorsShareUnavailable);
      }
    } catch (error) {
      if (mounted) {
        await showAlert(context, l.commonError, backupErrorMessage(l, error));
      }
    } finally {
      _finish();
    }
  }

  Future<void> _delete(StoredBackup entry) async {
    if (!_begin(_Operation.delete)) return;
    final l = AppLocalizations.of(context);
    try {
      final confirmed = await showAlertButtons<bool>(
        context,
        l.backupSavedDeleteTitle,
        l.backupSavedDeleteMessage(entry.name),
        [
          AlertButton(l.commonCancel, false, style: AlertButtonStyle.cancel),
          AlertButton(
            l.commonDelete,
            true,
            style: AlertButtonStyle.destructive,
          ),
        ],
      );
      if (confirmed != true) return;
      await ref.read(backupStoreProvider).delete(entry.uri);
      await _refreshList();
    } catch (_) {
      if (mounted) {
        await showAlert(context, l.commonError, l.backupErrorsDeleteFailed);
      }
    } finally {
      _finish();
    }
  }

  Future<void> _import([String? storedUri]) async {
    if (_requiresPro()) return;
    if (!_begin(_Operation.restore)) return;
    final l = AppLocalizations.of(context);
    final service = _service;
    try {
      final uri = storedUri ?? await ref.read(backupStoreProvider).pick();
      if (uri == null) return;
      final inspected = await service.inspectBackup(uri);
      final password = _password.text;
      if (!mounted) return;
      if (inspected.encrypted && password.trim().isEmpty) {
        await showAlert(
          context,
          l.backupPasswordTitle,
          l.backupStatusPasswordRequired,
        );
        return;
      }
      final name =
          _backups.where((e) => e.uri == uri).firstOrNull?.name ??
          path.basename(uri);
      final mode = await confirmBackupRestore(context, name);
      if (mode == null) return;
      final outcome = await service.restoreBackup(
        uri,
        mode: mode,
        password: password.trim().isEmpty ? null : password,
      );
      var refreshFailed = false;
      try {
        await ref.read(settingsProvider.notifier).reload();
        await ref.read(sessionProvider.notifier).reload();
        await _refreshList();
      } catch (_) {
        refreshFailed = true;
      }
      if (!mounted) return;
      await showAlert(
        context,
        l.backupImportTitle,
        l.backupStatusImported(outcome.insertedTotal, outcome.skippedTotal) +
            (refreshFailed ? '\n${l.backupStatusRestartRequired}' : ''),
      );
    } catch (error) {
      if (mounted) {
        await showAlert(context, l.commonError, backupErrorMessage(l, error));
      }
    } finally {
      _finish();
    }
  }

  String _formatDate(int epochMs) {
    if (epochMs == 0) return '—';
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMd(locale)
        .add_jms()
        .format(DateTime.fromMillisecondsSinceEpoch(epochMs));
  }

  /// App UI design: the newest backup on this device, on the brand fill.
  Widget _status(AppPalette p, AppLocalizations l) {
    StoredBackup? newest;
    for (final b in _backups) {
      if (newest == null || b.modifiedAt > newest.modifiedAt) newest = b;
    }
    return Container(
      padding: EdgeInsets.all(sp(5)),
      decoration: BoxDecoration(
        color: p.brand,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        spacing: sp(4),
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: p.onBrand.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              newest == null
                  ? Ionicons.cloudUploadOutline
                  : Ionicons.lockClosedOutline,
              size: 22,
              color: p.onBrand,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  newest == null
                      ? l.backupNoneYet
                      : l.backupLastBackup(_formatDate(newest.modifiedAt)),
                  style: tw(
                    TwSize.base,
                    TwWeight.bold,
                    p.onBrand,
                  ).copyWith(fontSize: 17),
                ),
                if (newest != null)
                  Text(
                    formatBackupBytes(newest.sizeBytes),
                    style: tw(TwSize.sm, TwWeight.regular, p.onBrand),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final body = scaledFontSize(context, 14, max: 17);
    final caption = scaledFontSize(context, 12, max: 15);
    TextStyle text(double size, TwWeight weight, Color color) =>
        tw(TwSize.px13, weight, color).copyWith(fontSize: size);

    if (!_listed) {
      return Scaffold(
        backgroundColor: p.background,
        body: Center(
          child: SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(color: p.brand),
          ),
        ),
      );
    }

    // App UI design: borderless cards, section headings, rows with hairlines.
    Widget heading(String title) => Padding(
      padding: EdgeInsets.only(top: sp(2)),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: tw(
            TwSize.lg,
            TwWeight.bold,
            p.foreground,
          ).copyWith(fontSize: 20),
        ),
      ),
    );

    Widget card({required List<Widget> children}) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (n, child) in children.indexed) ...[
            if (n > 0) Container(height: 1, color: p.border),
            child,
          ],
        ],
      ),
    );

    Widget passwordField({
      required String label,
      required String placeholder,
      bool editable = true,
      FocusNode? focusNode,
      ValueChanged<String>? onChanged,
      String? hint,
      String? note,
    }) => Semantics(
      label: label,
      hint: hint,
      textField: true,
      child: Padding(
        padding: EdgeInsets.fromLTRB(sp(4), sp(3), sp(4), sp(3)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            ExcludeSemantics(
              child: Text(
                label,
                style: text(caption, TwWeight.regular, p.foregroundMuted),
              ),
            ),
            TextField(
              controller: _password,
              focusNode: focusNode,
              readOnly: !editable,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: onChanged,
              cursorColor: p.brand,
              style: text(body, TwWeight.regular, p.foreground),
              decoration: InputDecoration.collapsed(
                hintText: placeholder,
                hintStyle: text(body, TwWeight.regular, p.foregroundMuted),
              ),
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  note,
                  style: text(caption, TwWeight.regular, p.foreground),
                ),
              ),
          ],
        ),
      ),
    );

    Widget iconButton(
      String label,
      IconData icon,
      Color color,
      VoidCallback onTap,
    ) => Opacity(
      opacity: _busy ? 0.5 : 1,
      child: Pressed(
        onTap: _busy ? null : onTap,
        semanticLabel: label,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 21, color: color),
        ),
      ),
    );

    final version = ref.watch(appVersionProvider).value ?? '0.0.0';

    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sp(4)),
              child: ScreenHeader(title: l.backupTitle, backTo: '/settings'),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(sp(4), sp(1), sp(4), sp(24)),
                children: [
                  _status(p, l),
                  SizedBox(height: sp(5)),
                  heading(l.backupExportTitle),
                  SizedBox(height: sp(3)),
                  CardSegments(
                    semanticLabel: l.backupExportTitle,
                    options: [
                      (false, l.backupExportPlain),
                      (true, l.backupExportEncrypted),
                    ],
                    selected: _encrypted,
                    onSelect: (v) => setState(() => _encrypted = v),
                  ),
                  SizedBox(height: sp(3)),
                  card(
                    children: [
                      if (_encrypted)
                        passwordField(
                          label: l.backupPasswordLabel,
                          placeholder: l.backupPasswordPlaceholder,
                          editable: !_busy,
                          focusNode: _passwordFocus,
                          note: l.backupExportEncryptedHint,
                          hint: _passwordError
                              ? l.backupErrorsEmptyPassword
                              : null,
                          onChanged: (_) {
                            if (_passwordError) {
                              setState(() => _passwordError = false);
                            }
                          },
                        )
                      else
                        Padding(
                          padding: EdgeInsets.all(sp(4)),
                          child: Text(
                            l.backupExportPlainHint,
                            style: text(body, TwWeight.regular, p.foreground),
                          ),
                        ),
                    ],
                  ),
                  if (_encrypted && _passwordError)
                    Padding(
                      padding: EdgeInsets.only(top: sp(2)),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l.backupErrorsEmptyPassword,
                          style: tw(TwSize.sm, TwWeight.regular, p.danger),
                        ),
                      ),
                    ),
                  SizedBox(height: sp(3)),
                  Opacity(
                    opacity: _busy ? 0.5 : 1,
                    child: Pressed(
                      onTap: _busy ? null : _export,
                      opacity: 0.9,
                      semanticLabel: l.backupExportAction,
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: ExcludeSemantics(
                          child: Text(
                            _operation == _Operation.export
                                ? l.backupStatusExporting
                                : l.backupExportAction,
                            style: text(
                              body,
                              TwWeight.semibold,
                              p.onBrand,
                            ).copyWith(fontSize: 17),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: sp(5)),
                  heading(l.backupImportTitle),
                  SizedBox(height: sp(3)),
                  card(
                    children: [
                      passwordField(
                        label: l.backupPasswordImportLabel,
                        placeholder: l.backupPasswordImportPlaceholder,
                      ),
                      Opacity(
                        opacity: _busy ? 0.5 : 1,
                        child: Pressed(
                          onTap: _busy ? null : _import,
                          opacity: 0.8,
                          semanticLabel: l.backupImportAction,
                          child: Padding(
                            padding: EdgeInsets.all(sp(4)),
                            child: ExcludeSemantics(
                              child: Row(
                                spacing: sp(3),
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: p.backgroundElevated,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Ionicons.documentTextOutline,
                                      size: 21,
                                      color: p.brand,
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _operation == _Operation.restore
                                              ? l.backupStatusImporting
                                              : l.backupImportAction,
                                          style: text(
                                            body,
                                            TwWeight.semibold,
                                            p.foreground,
                                          ).copyWith(fontSize: 17),
                                        ),
                                        Text(
                                          l.backupImportMergeHint,
                                          style: text(
                                            body,
                                            TwWeight.regular,
                                            p.foreground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Ionicons.chevronForward,
                                    size: 18,
                                    color: p.foregroundMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: sp(5)),
                  heading(l.backupSavedTitle),
                  SizedBox(height: sp(3)),
                  if (_backups.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: sp(8),
                        vertical: sp(10),
                      ),
                      child: Column(
                        spacing: sp(2),
                        children: [
                          Icon(
                            Ionicons.archiveOutline,
                            size: 40,
                            color: p.foregroundMuted,
                          ),
                          // Legacy shows the section title here too.
                          Text(
                            l.backupSavedTitle,
                            textAlign: TextAlign.center,
                            style: text(
                              caption,
                              TwWeight.regular,
                              p.foregroundMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    card(
                      children: [
                        for (final entry in _backups)
                          Padding(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              sp(4),
                              sp(3),
                              sp(1),
                              sp(3),
                            ),
                            child: Row(
                              spacing: sp(1),
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text(
                                          body,
                                          TwWeight.semibold,
                                          p.foreground,
                                        ),
                                      ),
                                      Text(
                                        '${formatBackupBytes(entry.sizeBytes)}'
                                        ' · ${_formatDate(entry.modifiedAt)}',
                                        style: text(
                                          caption,
                                          TwWeight.regular,
                                          p.foreground,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                iconButton(
                                  l.backupSavedRestoreFile(entry.name),
                                  Ionicons.refreshOutline,
                                  p.brand,
                                  () => _import(entry.uri),
                                ),
                                iconButton(
                                  l.backupExportShareTitle,
                                  Ionicons.shareOutline,
                                  p.foreground,
                                  () => _share(entry),
                                ),
                                iconButton(
                                  l.backupSavedDeleteFile(entry.name),
                                  Ionicons.trashOutline,
                                  p.foreground,
                                  () => _delete(entry),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(sp(4), sp(6), sp(4), sp(16)),
                    child: Column(
                      children: [
                        Container(height: 1, color: p.border),
                        Padding(
                          padding: EdgeInsets.fromLTRB(sp(4), sp(6), sp(4), 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: sp(4),
                            children: [
                              BrandText(
                                l.commonAppName,
                                style: text(
                                  caption,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                              Text(
                                appVersionLabel(version),
                                style: text(
                                  caption,
                                  TwWeight.regular,
                                  p.foregroundMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
