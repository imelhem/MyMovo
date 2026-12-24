// Port of legacy-rn/src/db/taskDuplicates.ts.
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../db/database.dart' show AppDatabase;
import '../schedules/schedules.dart';
import 'reminders.dart';

final _marks = RegExp('[\u0300-\u036f]');
final _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]', unicode: true);

/// Legacy `key`: no accents, no case, letters and digits only.
String taskKey(String title) => unorm
    .nfd(title)
    .replaceAll(_marks, '')
    .toLowerCase()
    .replaceAll(_notLetterOrDigit, '');

/// Legacy `findTaskDuplicate`: the location of a schedule, or else an open
/// ordinary reminder, with the same name; null when there is none.
Future<String?> findTaskDuplicate(
  AppDatabase db,
  int vehicleId,
  String title,
) async {
  final wanted = taskKey(title);
  if (wanted.isEmpty) return null;
  final reminders = await ReminderRepository(db).list(vehicleId);
  final schedules = await ScheduleRepository(db).list(vehicleId);
  final schedule = schedules
      .where((row) => taskKey(row.name) == wanted)
      .firstOrNull;
  if (schedule != null) return '/maintenance-schedule-form?id=${schedule.id}';
  final reminder = reminders
      .where(
        (row) =>
            row.status != ReminderStatus.done &&
            row.scheduleId == null &&
            taskKey(row.title) == wanted,
      )
      .firstOrNull;
  return reminder != null ? '/reminder-form?id=${reminder.id}' : null;
}
