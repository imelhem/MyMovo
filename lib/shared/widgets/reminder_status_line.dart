// One line for the state of the reminders (App UI design): a dot in the
// most urgent status colour, then "1 overdue · 2 due soon · 4 on track", or
// "Nothing due · 4 on track". Used on the Garage and Reminders tabs.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'tw.dart';

String reminderStatusText(
  AppLocalizations l, {
  required int overdue,
  required int soon,
  required int onTrack,
}) => [
  if (overdue > 0) l.statusOverdueCount(overdue),
  if (soon > 0) l.statusDueSoonCount(soon),
  if (overdue == 0 && soon == 0) l.statusNothingDue,
  if (onTrack > 0) l.statusOnTrackCount(onTrack),
].join(' · ');

class ReminderStatusLine extends StatelessWidget {
  const ReminderStatusLine({
    super.key,
    required this.overdue,
    required this.soon,
    required this.onTrack,
    this.action,
  });

  final int overdue;
  final int soon;
  final int onTrack;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l = AppLocalizations.of(context);
    final dot = overdue > 0
        ? p.danger
        : soon > 0
        ? p.amberFill
        : p.live;
    return Container(
      key: const Key('reminder-status'),
      constraints: const BoxConstraints(minHeight: 52),
      padding: EdgeInsets.symmetric(horizontal: sp(4), vertical: sp(3)),
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        spacing: sp(2.5),
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          Expanded(
            child: Text(
              reminderStatusText(
                l,
                overdue: overdue,
                soon: soon,
                onTrack: onTrack,
              ),
              style: tw(TwSize.base, TwWeight.regular, p.foreground),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
