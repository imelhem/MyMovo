SELECT title, due_date, due_odometer FROM (
  SELECT title, due_date, due_odometer,
    CASE WHEN status = 'overdue' OR due_date < date('now', 'localtime') OR due_odometer < ? THEN 0 ELSE 1 END AS urgency
  FROM reminders WHERE vehicle_id = ? AND status IN ('pending', 'overdue')
    AND COALESCE(description, '') NOT LIKE '%[schedule:%'
    AND id NOT IN (SELECT reminder_id FROM safety_check_plans WHERE reminder_id IS NOT NULL)
  UNION ALL
  SELECT name AS title, next_due_date AS due_date, next_due_distance AS due_odometer,
    CASE WHEN next_due_date < date('now', 'localtime') OR next_due_distance < ? THEN 0 ELSE 1 END AS urgency
  FROM maintenance_schedules WHERE vehicle_id = ?
    AND (next_due_date IS NOT NULL OR next_due_distance IS NOT NULL)
) ORDER BY urgency, COALESCE(due_date, '9999-12-31'), COALESCE(due_odometer, 1e18), title LIMIT 2
