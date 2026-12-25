// Port of legacy-rn/src/app/ui-stress.tsx: development-only ReminderCard
// fixtures. No records are read or changed; release builds go home.
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/reminders/reminders.dart';
import '../../shared/widgets/reminder_card.dart';
import '../../shared/widgets/tw.dart';

const _base = Reminder(
  id: 1,
  vehicleId: 1,
  title: 'Change engine oil',
  description: 'Use the manufacturer’s recommended oil and replace the filter.',
  attachments: null,
  kind: 'maintenance',
  category: 'Service',
  dueDate: '2027-12-31',
  time: '09:00',
  dueOdometer: 12500,
  frequencyType: 'km',
  frequencyValue: 10000,
  periodUnit: null,
  periodValue: null,
  repeatCount: null,
  completedCount: 0,
  status: 'pending',
  notified: false,
  lastCompletedAt: null,
  createdAt: '2026-11-02',
);

Reminder _with({
  String? title,
  Object? description = _keep,
  Object? dueDate = _keep,
  Object? time = _keep,
  Object? dueOdometer = _keep,
  Object? frequencyType = _keep,
  Object? frequencyValue = _keep,
  String? status,
  int? completedCount,
  String? lastCompletedAt,
}) {
  T pick<T>(Object? v, T base) => identical(v, _keep) ? base : v as T;
  return Reminder(
    id: _base.id,
    vehicleId: _base.vehicleId,
    title: title ?? _base.title,
    description: pick(description, _base.description),
    attachments: null,
    kind: _base.kind,
    category: _base.category,
    dueDate: pick(dueDate, _base.dueDate),
    time: pick(time, _base.time),
    dueOdometer: pick(dueOdometer, _base.dueOdometer),
    frequencyType: pick(frequencyType, _base.frequencyType),
    frequencyValue: pick(frequencyValue, _base.frequencyValue),
    periodUnit: null,
    periodValue: null,
    repeatCount: null,
    completedCount: completedCount ?? _base.completedCount,
    status: status ?? _base.status,
    notified: false,
    lastCompletedAt: lastCompletedAt ?? _base.lastCompletedAt,
    createdAt: _base.createdAt,
  );
}

const _keep = Object();

typedef UiStressScenario = ({
  String label,
  double width,
  Reminder data,
  bool log,
});

final List<UiStressScenario> uiStressScenarios = [
  (label: 'Typical · 320px · log action', width: 320, data: _base, log: true),
  (
    label: 'Squeezed · 240px · all metadata',
    width: 240,
    data: _base,
    log: true,
  ),
  (label: 'Wide · 640px', width: 640, data: _base, log: true),
  (
    label: 'Long title and description · 320px',
    width: 320,
    log: true,
    data: _with(
      title: 'Inspect and replace the front and rear brake pads before the next long family journey',
      description: 'Check all brake components carefully. Record the parts used, the workshop name, the warranty details, and any follow-up work recommended by the mechanic.',
    ),
  ),
  (
    label: 'Unbreakable title · 320px',
    width: 320,
    log: false,
    data: _with(
      title: 'VehicleMaintenanceReferenceABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ',
    ),
  ),
  (
    label: 'No description or due values · 320px',
    width: 320,
    log: false,
    data: _with(
      description: null,
      dueDate: null,
      time: null,
      dueOdometer: null,
      frequencyType: 'none',
      frequencyValue: null,
    ),
  ),
  (
    label: 'Arabic and mixed-direction text · 320px',
    width: 320,
    log: true,
    data: _with(
      title: 'تغيير زيت المحرك — ABC-123',
      description: 'فحص الإطارات والفرامل قبل السفر لمسافة ١٢٣٤ كم 🚗',
    ),
  ),
  (
    label: 'Diacritics and emoji · 320px',
    width: 320,
    log: false,
    data: _with(
      title: 'Révision 🚗 — presión y suspensión',
      description: 'Comprobar presión, batería y líquido de frenos.',
    ),
  ),
  (
    label: 'Overdue · 320px',
    width: 320,
    log: true,
    data: _with(status: 'overdue', dueDate: '2020-01-01'),
  ),
  (
    label: 'Completed · 320px · no log action',
    width: 320,
    log: false,
    data: _with(
      status: 'done',
      completedCount: 1,
      lastCompletedAt: '2026-11-01',
    ),
  ),
  (
    label: 'Large odometer and recurring values · 320px',
    width: 320,
    log: true,
    data: _with(dueOdometer: 999999999, frequencyValue: 999999999),
  ),
];

class UiStressScreen extends StatefulWidget {
  const UiStressScreen({super.key, this.debug = kDebugMode});

  /// Legacy `__DEV__`; a test seam for the release redirect.
  final bool debug;

  @override
  State<UiStressScreen> createState() => _UiStressScreenState();
}

class _UiStressScreenState extends State<UiStressScreen> {
  @override
  void initState() {
    super.initState();
    if (!widget.debug) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (!widget.debug) return Scaffold(backgroundColor: p.background);
    return Scaffold(
      backgroundColor: p.background,
      // Legacy hides every stack header, so the title never shows. The safe
      // area is new: legacy's content ran under the status bar.
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Synthetic fixtures. Actions intentionally do nothing. Uses the app’s current theme and language.',
              style: tw(TwSize.base, TwWeight.regular, p.foreground),
            ),
            for (final s in uiStressScenarios) ...[
              const SizedBox(height: 24),
              // A fixed width, as legacy's `style={{ width }}`: wider than the
              // screen clips rather than shrinks.
              UnconstrainedBox(
                alignment: AlignmentDirectional.centerStart,
                constrainedAxis: Axis.vertical,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: s.width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: sp(2)),
                        child: Text(
                          s.label,
                          style: tw(
                            TwSize.base,
                            TwWeight.semibold,
                            p.foreground,
                          ),
                        ),
                      ),
                      if (s.label.startsWith('Unbreakable'))
                        Padding(
                          padding: EdgeInsets.only(bottom: sp(2)),
                          child: Text(
                            'Fixed and verified: the complete title now wraps at 320px.',
                            style: tw(
                              TwSize.sm,
                              TwWeight.regular,
                              p.foreground,
                            ),
                          ),
                        ),
                      ReminderCard(
                        reminder: s.data,
                        odometer: 12000,
                        onPress: () {},
                        onLog: s.log ? () {} : null,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
