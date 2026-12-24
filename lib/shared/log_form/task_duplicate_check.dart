// Port of legacy-rn/src/hooks/useTaskDuplicateCheck.tsx: before creating a
// reminder or schedule, offers the existing task with the same name.
import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/reminders/task_duplicates.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/inline_modal.dart';
import '../widgets/tw.dart';

enum DuplicateAction { open, create, cancel }

class TaskDuplicateCheck extends ChangeNotifier {
  TaskDuplicateCheck({required this.db});
  final AppDatabase db;

  ({String title, String location, Completer<bool> done})? _pending;
  var _active = true;

  String? get title => _pending?.title;
  bool get visible => _pending != null;

  /// True to go ahead and create; false when the user cancels or opens the
  /// existing task (see [DuplicateCheckDialog.onOpen]).
  Future<bool> check(int vehicleId, String title) async {
    final location = await findTaskDuplicate(db, vehicleId, title);
    if (location == null) return true;
    final done = Completer<bool>();
    _pending = (title: title, location: location, done: done);
    if (_active) notifyListeners();
    return done.future;
  }

  /// Returns the existing task's location for [DuplicateAction.open].
  String? finish(DuplicateAction action) {
    final pending = _pending;
    if (pending == null) return null;
    _pending = null;
    pending.done.complete(action == DuplicateAction.create);
    if (_active) notifyListeners();
    return action == DuplicateAction.open ? pending.location : null;
  }

  @override
  void dispose() {
    if (!_active) return;
    _active = false;
    _pending?.done.complete(false);
    super.dispose();
  }
}

class DuplicateCheckDialog extends StatelessWidget {
  const DuplicateCheckDialog({super.key, required this.check, this.onOpen});
  final TaskDuplicateCheck check;

  /// Shows the existing task in place of the form (legacy `router.replace`).
  final void Function(BuildContext context, String location)? onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: check,
    builder: (context, _) => InlineModal(
      visible: check.visible,
      barrier: const Color(0x80000000),
      onRequestClose: () => check.finish(DuplicateAction.cancel),
      child: check.visible ? _body(context) : const SizedBox.shrink(),
    ),
  );

  void _finish(BuildContext context, DuplicateAction action) {
    final location = check.finish(action);
    if (location != null) {
      (onOpen ?? (c, loc) => c.pushReplacement(loc))(context, location);
    }
  }

  Widget _body(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    Widget button(DuplicateAction action) {
      final primary = action == DuplicateAction.open;
      return Pressed(
        opacity: 0.8,
        onTap: () => _finish(context, action),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(vertical: sp(3)),
          decoration: BoxDecoration(
            color: primary ? p.brand : null,
            border: primary ? null : Border.all(color: p.border),
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          child: Text(
            switch (action) {
              DuplicateAction.open => l.maintenanceUnifiedOpenExisting,
              DuplicateAction.create => l.maintenanceUnifiedCreateAnyway,
              DuplicateAction.cancel => l.commonCancel,
            },
            style: tw(
              TwSize.base,
              TwWeight.semibold,
              primary ? p.onBrand : p.foreground,
            ),
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: sp(6)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(sp(6)),
            decoration: BoxDecoration(
              color: p.card,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(radius3xl),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: sp(4),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l.maintenanceUnifiedDuplicateTitle,
                    style: tw(TwSize.lg, TwWeight.bold, p.foreground),
                  ),
                ),
                Text(
                  l.maintenanceUnifiedDuplicateMessage(check.title ?? ''),
                  style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
                ),
                for (final action in DuplicateAction.values) button(action),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
