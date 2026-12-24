// Port of legacy-rn/src/components/reminder-detail-board.tsx.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/ionicons.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/attention/attention.dart';
import '../../data/vehicles/vehicles.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

/// overdue → danger, soon → amber, upcoming → brand (JS palette colours).
Color attentionColor(AppPalette p, AttentionStatus status) => switch (status) {
  AttentionStatus.overdue => p.danger,
  AttentionStatus.soon => p.amber,
  AttentionStatus.upcoming => p.brand,
};

String attentionStatusLabel(AppLocalizations l, AttentionStatus status) =>
    switch (status) {
      AttentionStatus.overdue => l.maintenanceUnifiedOverdue,
      AttentionStatus.soon => l.maintenanceUnifiedSoon,
      AttentionStatus.upcoming => l.maintenanceUnifiedUpcoming,
    };

class ReminderDetailBoard extends ConsumerWidget {
  const ReminderDetailBoard({super.key, required this.item, this.vehicle});

  final AttentionItem item;
  final Vehicle? vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final f = ref.watch(appFormatProvider);
    final reminder = item.reminder;
    final schedule = item.schedule?.schedule;
    final repeating = attentionRepeats(item);
    final color = attentionColor(p, item.status);
    final unit = vehicle?.odometerUnit.name;

    final intervals = <String>[
      if (schedule?.distanceInterval != null)
        l.maintenanceUnifiedEveryDistance(
          f.km(schedule!.distanceInterval!, unit),
        ),
      if (schedule?.timeIntervalDays != null)
        l.maintenanceUnifiedEveryDays(schedule!.timeIntervalDays!.toInt()),
      if (schedule == null && repeating && (reminder?.frequencyValue ?? 0) != 0)
        reminder!.frequencyType == 'days'
            ? l.maintenanceUnifiedEveryDays(reminder.frequencyValue!.toInt())
            : l.maintenanceUnifiedEveryDistance(
                f.km(
                  reminder.frequencyValue!,
                  reminder.frequencyType == 'hours' ? 'hours' : unit,
                ),
              ),
    ];
    final notes = item.schedule?.notes ?? reminder?.description;
    final lastCompleted = reminder?.lastCompletedAt;
    // JS slice(0, 10) tolerates shorter strings.
    final last =
        item.schedule?.lastServiceDate ??
        lastCompleted?.substring(
          0,
          lastCompleted.length < 10 ? lastCompleted.length : 10,
        );
    final time = reminder?.time;

    Widget brandNote(String text) =>
        Text(text, style: tw(TwSize.xs, TwWeight.regular, p.brand));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: sp(4),
      children: [
        _Section(
          title: l.maintenanceDetailBoardOverview,
          children: [
            Row(
              spacing: sp(3),
              children: [
                Container(
                  width: sp(12),
                  height: sp(12),
                  decoration: BoxDecoration(
                    color: color.withAlpha(0x1F),
                    borderRadius: BorderRadius.circular(radius2xl),
                  ),
                  child: Icon(
                    repeating ? Ionicons.repeat : Ionicons.notificationsOutline,
                    size: 26,
                    color: color,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: sp(1),
                    children: [
                      Text(
                        item.title,
                        style: tw(TwSize.xl, TwWeight.bold, p.foreground),
                      ),
                      Text(
                        vehicle?.displayName ?? '—',
                        style: tw(
                          TwSize.sm,
                          TwWeight.regular,
                          p.foregroundMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: sp(2),
              runSpacing: sp(2),
              children: [
                _Chip(
                  label: attentionStatusLabel(l, item.status),
                  background: color.withAlpha(0x1F),
                  foreground: color,
                ),
                _Chip(
                  label: repeating
                      ? l.maintenanceUnifiedRepeating
                      : l.maintenanceUnifiedOneTime,
                  background: p.backgroundElevated,
                  foreground: p.foregroundMuted,
                ),
              ],
            ),
          ],
        ),
        _Section(
          title: l.maintenanceDetailBoardDue,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: sp(3),
                children: [
                  Expanded(
                    child: _Field(
                      label: l.maintenanceActivityDueDate,
                      value: item.dueDate == null || item.dueDate!.isEmpty
                          ? '—'
                          : '${f.date(item.dueDate!)}${time != null && time.isNotEmpty ? ' · $time' : ''}',
                    ),
                  ),
                  Expanded(
                    child: _Field(
                      label: l.maintenanceDetailBoardDueMeter,
                      value: item.dueOdometer == null
                          ? '—'
                          : f.km(item.dueOdometer!, unit),
                    ),
                  ),
                ],
              ),
            ),
            if ((item.dueDate ?? '').isNotEmpty && item.dueOdometer != null)
              brandNote(l.maintenanceUnifiedWhicheverFirst),
          ],
        ),
        _Section(
          title: l.maintenanceDetailBoardRepeat,
          children: [
            if (intervals.isEmpty)
              Text(
                l.maintenanceUnifiedOneTime,
                style: tw(TwSize.base, TwWeight.regular, p.foreground),
              )
            else
              for (final interval in intervals)
                Text(
                  interval,
                  style: tw(TwSize.base, TwWeight.semibold, p.foreground),
                ),
            if (schedule != null && intervals.length > 1)
              brandNote(l.maintenanceUnifiedWhicheverFirst),
            if (last != null && last.isNotEmpty)
              _Field(
                label: l.maintenanceDetailBoardLastCompleted,
                value: f.date(last),
              ),
            if ((reminder?.repeatCount ?? 0) > 0)
              _Field(
                label: l.maintenanceDetailBoardCompletions,
                value: '${reminder!.completedCount} / ${reminder.repeatCount}',
              ),
          ],
        ),
        _Section(
          title: l.maintenanceLogViewNotes,
          children: [
            Text(
              (notes?.trim() ?? '').isEmpty
                  ? l.maintenanceDetailBoardNoNotes
                  : notes!.trim(),
              style: tw(TwSize.base, TwWeight.regular, p.foregroundMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.all(sp(5)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(radius3xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: sp(4),
        children: [
          Text(
            title.toUpperCase(),
            style: tw(
              TwSize.xs,
              TwWeight.semibold,
              p.foregroundMuted,
              wider: true,
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.all(sp(3)),
      decoration: BoxDecoration(
        color: p.backgroundElevated,
        borderRadius: BorderRadius.circular(radius2xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: sp(2),
        children: [
          Text(
            label,
            style: tw(TwSize.xs, TwWeight.regular, p.foregroundMuted),
          ),
          Text(value, style: tw(TwSize.base, TwWeight.semibold, p.foreground)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: sp(3), vertical: sp(2)),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(label, style: tw(TwSize.xs, TwWeight.semibold, foreground)),
  );
}
