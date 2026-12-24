// Port of legacy-rn/src/hooks/useLogSubmission.tsx.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../data/db/database.dart' show AppDatabase;
import '../../data/log_save.dart';
import '../../data/users/users.dart';
import '../../l10n/gen/app_localizations.dart';
import '../widgets/tw.dart';

/// One form's save lifecycle: a synchronous double-submit lock and a
/// permission check that reads the live session at every step.
class LogSubmission extends ChangeNotifier {
  LogSubmission({required this.editing, required this.session});

  final bool editing;

  /// The current session (`ref.read(sessionProvider)`).
  final SessionState Function() session;

  var _active = true;
  var _busy = false;
  var _saving = false;

  UserAction get _action => editing ? UserAction.edit : UserAction.create;
  bool get saving => _saving;
  bool get allowed => session().can(_action);
  bool isCurrent() => _active;
  bool _authorize() => _active && session().can(_action);

  /// False while another save runs or when not permitted.
  bool begin() {
    if (_busy || !_authorize()) return false;
    _busy = true;
    _saving = true;
    notifyListeners();
    return true;
  }

  void end() {
    _busy = false;
    if (_active) {
      _saving = false;
      notifyListeners();
    }
  }

  Future<T> commit<T>(AppDatabase db, Future<T> Function() work) =>
      saveAuthorizedLog(db, _authorize, work);

  @override
  void dispose() {
    _active = false;
    super.dispose();
  }
}

/// Legacy `LogPermissionDenied`: shown instead of a form the role can't use.
class LogPermissionDeniedView extends StatelessWidget {
  const LogPermissionDeniedView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return ColoredBox(
      color: p.background,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(sp(6)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: sp(4),
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  l.maintenanceUsersReadOnlyHint,
                  textAlign: TextAlign.center,
                  style: tw(TwSize.base, TwWeight.regular, p.foreground),
                ),
              ),
              Pressed(
                onTap: () => context.pop(),
                child: Container(
                  padding: EdgeInsets.all(sp(4)),
                  decoration: BoxDecoration(
                    color: p.brand,
                    borderRadius: BorderRadius.circular(radiusXl),
                  ),
                  child: Text(
                    l.commonClose,
                    // No size class: RN's default 14px, which is text-base.
                    style: tw(TwSize.base, TwWeight.semibold, p.onBrand),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
