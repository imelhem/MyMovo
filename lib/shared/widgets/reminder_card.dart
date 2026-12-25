// Port of legacy-rn/src/components/reminder-card.tsx. Legacy renders it only
// on the /ui-stress fixtures screen.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/ionicons.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../data/attention/attention.dart';
import '../../data/reminders/reminders.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

enum ReminderSeverity { overdue, due, ok }

class ReminderUrgency {
  const ReminderUrgency(this.severity, this.badge);
  final ReminderSeverity severity;
  final String badge;
}

/// Legacy `urgencyOf`. The badge uses the UTC date (legacy
/// `new Date().toISOString()`); the severity comes from the shared
/// attention status, which uses the local date.
ReminderUrgency reminderUrgency(
  Reminder reminder,
  num? odometer,
  AppLocalizations l, {
  required String Function(num) km,
  String unit = 'km',
  DateTime? now,
}) {
  final clock = now ?? DateTime.now();
  final utcToday = isoDate(clock.toUtc());
  final kmLeft = reminder.dueOdometer != null && odometer != null
      ? reminder.dueOdometer! - odometer
      : null;
  final due = reminder.dueDate == null ? null : utcDateMs(reminder.dueDate!);
  final int? daysLeft = due == null
      ? null
      : jsRound((due - utcDateMs(utcToday)!) / 86400000);
  final isOverdue =
      reminder.status == ReminderStatus.overdue ||
      (kmLeft != null && kmLeft <= 0) ||
      (daysLeft != null && daysLeft < 0);
  final severity = switch (reminderAttentionStatus(
    dueDate: reminder.dueDate,
    dueOdometer: reminder.dueOdometer,
    status: reminder.status,
    odometer: odometer,
    unit: unit,
    today: todayIso(clock),
  )) {
    AttentionStatus.overdue => ReminderSeverity.overdue,
    AttentionStatus.soon => ReminderSeverity.due,
    AttentionStatus.upcoming => ReminderSeverity.ok,
  };
  final badge = kmLeft != null
      ? (isOverdue
            ? l.maintenanceStatusOverdue
            : l.maintenanceCardKmLeft(km(kmLeft)))
      : daysLeft != null
      ? (isOverdue
            ? l.maintenanceStatusOverdue
            : l.maintenanceCardDaysLeft(daysLeft))
      : l.maintenanceCardNext;
  return ReminderUrgency(severity, badge);
}

class ReminderCard extends ConsumerWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.odometer,
    required this.onPress,
    this.unit,
    this.onLog,
    this.now,
  });

  final Reminder reminder;
  final num? odometer;
  final String? unit;
  final VoidCallback onPress;
  final VoidCallback? onLog;
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final format = ref.watch(appFormatProvider);
    String km(num v) => format.km(v, unit);
    final urgency = reminderUrgency(
      reminder,
      odometer,
      l,
      km: km,
      unit: unit ?? 'km',
      now: now,
    );
    final color = p.status(switch (urgency.severity) {
      ReminderSeverity.overdue => VehicleStatus.error,
      ReminderSeverity.due => VehicleStatus.warning,
      ReminderSeverity.ok => VehicleStatus.online,
    });
    final muted = tw(TwSize.sm, TwWeight.regular, p.foregroundMuted);
    final frequency = reminder.frequencyType;
    final frequencyValue = reminder.frequencyValue;

    Widget meta(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: sp(1),
      children: [
        Icon(icon, size: 14, color: p.foregroundMuted),
        Flexible(child: Text(text, style: muted.mono)),
      ],
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: color),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(sp(4)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Pressed(
                      onTap: onPress,
                      opacity: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            spacing: sp(2),
                            children: [
                              Expanded(
                                child: Text(
                                  reminder.title,
                                  style: tw(
                                    TwSize.base,
                                    TwWeight.semibold,
                                    p.foreground,
                                  ),
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: sp(2),
                                  vertical: sp(0.5),
                                ),
                                decoration: BoxDecoration(
                                  color: color.withAlpha(0x1F),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  urgency.badge,
                                  style: tw(
                                    TwSize.px11,
                                    TwWeight.semibold,
                                    p.foreground,
                                    mono: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (reminder.description?.isNotEmpty ?? false)
                            Padding(
                              padding: EdgeInsets.only(top: sp(1)),
                              child: Text(reminder.description!, style: muted),
                            ),
                          Padding(
                            padding: EdgeInsets.only(top: sp(2)),
                            child: Wrap(
                              spacing: sp(4),
                              runSpacing: sp(1),
                              children: [
                                if (reminder.dueDate?.isNotEmpty ?? false)
                                  meta(
                                    Ionicons.calendar,
                                    reminder.time?.isNotEmpty ?? false
                                        ? '${reminder.dueDate} · ${reminder.time}'
                                        : reminder.dueDate!,
                                  ),
                                if (reminder.dueOdometer != null)
                                  meta(
                                    Ionicons.speedometer,
                                    km(reminder.dueOdometer!),
                                  ),
                                if (frequency != null &&
                                    frequencyValue != null &&
                                    frequencyValue != 0)
                                  Text(
                                    frequency == 'km'
                                        ? l.maintenanceCardEveryKm(
                                            km(frequencyValue),
                                          )
                                        : l.maintenanceCardEveryDays(
                                            frequencyValue.toInt(),
                                          ),
                                    style: muted,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onLog != null)
                      Padding(
                        padding: EdgeInsets.only(top: sp(3)),
                        child: Pressed(
                          onTap: onLog,
                          opacity: 0.8,
                          semanticLabel: l.maintenanceCardLogReminder(
                            reminder.title,
                          ),
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: sp(2.5)),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: p.teal.withValues(alpha: 0.1),
                              border: Border.all(
                                color: p.teal.withValues(alpha: 0.4),
                              ),
                              borderRadius: BorderRadius.circular(radiusXl),
                            ),
                            child: Text(
                              l.maintenanceCardOpenForm,
                              style: tw(TwSize.sm, TwWeight.semibold, p.brand),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
