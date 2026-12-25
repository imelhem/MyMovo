// Port of legacy-rn/src/app/widget.tsx: where an Android home-screen widget
// tap lands. It runs only after the router's App Lock redirect, checks the
// link against the closed destination set, selects the widget's car and
// opens the action. Legacy `router.replace` left the tabs' initial route
// underneath, so this goes home first and pushes the destination: Back and a
// form's save both return to the Garage.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../app/shell.dart' show addRecordRoutes;
import '../../app/theme.dart';
import '../../core/widget_navigation.dart';
import '../../data/users/users.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/alert.dart';
import '../../shared/focus_task.dart';
import '../../shared/widgets/brand_text.dart';
import '../../shared/widgets/empty_screen.dart';
import '../../shared/widgets/tw.dart';

const _widgetDestinations = {
  ...addRecordRoutes,
  'reminders': '/maintenance/reminders',
};

class WidgetEntryScreen extends ConsumerStatefulWidget {
  const WidgetEntryScreen({super.key, this.vehicleId, this.action});

  final String? vehicleId;
  final String? action;

  @override
  ConsumerState<WidgetEntryScreen> createState() => _WidgetEntryScreenState();
}

class _WidgetEntryScreenState extends ConsumerState<WidgetEntryScreen>
    with FocusTask<WidgetEntryScreen> {
  bool _missing = false;

  @override
  String get focusPath => '/widget';

  @override
  Future<void> load(bool Function() isCurrent) async {
    if (widgetReturnPath(widget.vehicleId, widget.action) == null) {
      if (isCurrent()) setState(() => _missing = true);
      return;
    }
    final id = int.parse(widget.vehicleId!);
    final db = ref.read(databaseProvider);
    final car = await VehicleRepository(db).byId(id);
    if (!isCurrent()) return;
    if (car == null || !car.isActive) {
      setState(() => _missing = true);
      return;
    }
    await ref.read(settingsRepositoryProvider).setLastVehicleId(id);
    if (!isCurrent() || !mounted) return;
    final l = AppLocalizations.of(context);
    final mayAdd = ref.read(sessionProvider).can(UserAction.create);
    final action = widget.action!;
    final destination = _widgetDestinations[action];
    final readOnly = destination != null && action != 'reminders' && !mayAdd;
    final router = GoRouter.of(context);
    final target = destination != null && (mayAdd || action == 'reminders')
        ? Uri(path: destination, queryParameters: {'vehicleId': '$id'})
        : Uri(path: '/vehicle/$id', queryParameters: {'source': 'widget'});
    // A tab destination (Reminders) switches tabs; anything else opens over
    // the Garage.
    final tab = legacyRoutes.any(
      (r) => r.path == target.path && r.presentation == Presentation.tab,
    );
    if (tab) {
      router.go(target.toString());
    } else {
      router.go('/');
      router.push(target.toString());
    }
    if (readOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = router.routerDelegate.navigatorKey.currentContext;
        if (ctx != null) {
          unawaited(showAlert(ctx, l.maintenanceUsersReadOnlyHint));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: failed
            ? LoadError(onRetry: retry)
            : _missing
            ? Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: sp(6)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: sp(4),
                    children: [
                      BrandText(
                        l.vehiclesWidgetUnavailable,
                        textAlign: TextAlign.center,
                        style: tw(TwSize.base, TwWeight.regular, p.foreground),
                      ),
                      Pressed(
                        onTap: () => context.go('/garage'),
                        semanticLabel: l.commonClose,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: sp(6),
                            vertical: sp(3),
                          ),
                          decoration: BoxDecoration(
                            color: p.brand,
                            borderRadius: BorderRadius.circular(radius2xl),
                          ),
                          child: BrandText(
                            l.commonClose,
                            style: tw(
                              TwSize.base,
                              TwWeight.semibold,
                              p.onBrand,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : loading
            ? Center(child: CircularProgressIndicator(color: p.brand))
            : const SizedBox.shrink(),
      ),
    );
  }
}
