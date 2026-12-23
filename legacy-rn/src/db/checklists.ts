import type { SQLiteDatabase } from 'expo-sqlite';

export type ChecklistTemplate = {
  id: number;
  name: string;
  itemCount: number;
  createdAt: string;
};

export type ChecklistTemplateItem = {
  id: number;
  templateId: number;
  label: string;
  position: number;
};

export type ChecklistRunItem = {
  id: number;
  label: string;
  checked: boolean;
  position: number;
};

export type ChecklistRun = {
  id: number;
  vehicleId: number;
  templateId: number | null;
  templateName: string | null;
  date: string;
  time: string | null;
  notes: string | null;
  attachments?: string | null;
  items: ChecklistRunItem[];
  createdAt: string;
};

export type ChecklistRunInput = {
  vehicleId: number;
  templateId?: number | null;
  date: string;
  time?: string | null;
  notes?: string | null;
  attachments?: string | null;
  items: { label: string; checked: boolean }[];
};

function cleanLabel(label: string): string {
  return label.trim().replace(/\s+/g, ' ');
}

export async function getChecklistTemplates(
  db: SQLiteDatabase,
): Promise<ChecklistTemplate[]> {
  const rows = await db.getAllAsync<{
    id: number;
    name: string;
    item_count: number;
    created_at: string;
  }>(
    `SELECT t.id, t.name, COUNT(i.id) AS item_count, t.created_at
     FROM checklist_templates t
     LEFT JOIN checklist_template_items i ON i.template_id = t.id
     GROUP BY t.id
     ORDER BY t.name COLLATE NOCASE ASC`,
  );
  return rows.map((row) => ({
    id: row.id,
    name: row.name,
    itemCount: row.item_count,
    createdAt: row.created_at,
  }));
}

export async function getChecklistTemplateItems(
  db: SQLiteDatabase,
  templateId: number,
): Promise<ChecklistTemplateItem[]> {
  const rows = await db.getAllAsync<{
    id: number;
    template_id: number;
    label: string;
    position: number;
  }>(
    `SELECT * FROM checklist_template_items
     WHERE template_id = ?
     ORDER BY position ASC, id ASC`,
    templateId,
  );
  return rows.map((row) => ({
    id: row.id,
    templateId: row.template_id,
    label: row.label,
    position: row.position,
  }));
}

export async function createChecklistTemplate(
  db: SQLiteDatabase,
  name: string,
): Promise<number | null> {
  const clean = cleanLabel(name);
  if (clean === '') {
    return null;
  }
  const result = await db.runAsync(
    'INSERT INTO checklist_templates (name) VALUES (?)',
    clean,
  );
  return Number(result.lastInsertRowId);
}

export async function renameChecklistTemplate(
  db: SQLiteDatabase,
  id: number,
  name: string,
): Promise<void> {
  const clean = cleanLabel(name);
  if (clean === '') {
    return;
  }
  await db.runAsync(
    'UPDATE checklist_templates SET name = ? WHERE id = ?',
    clean,
    id,
  );
}

export async function deleteChecklistTemplate(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync(
    'DELETE FROM checklist_template_items WHERE template_id = ?',
    id,
  );
  await db.runAsync('DELETE FROM checklist_templates WHERE id = ?', id);
}

export async function addChecklistTemplateItem(
  db: SQLiteDatabase,
  templateId: number,
  label: string,
): Promise<void> {
  const clean = cleanLabel(label);
  if (clean === '') {
    return;
  }
  const row = await db.getFirstAsync<{ m: number | null }>(
    'SELECT MAX(position) AS m FROM checklist_template_items WHERE template_id = ?',
    templateId,
  );
  await db.runAsync(
    'INSERT INTO checklist_template_items (template_id, label, position) VALUES (?, ?, ?)',
    templateId,
    clean,
    (row?.m ?? 0) + 1,
  );
}

export async function deleteChecklistTemplateItem(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync('DELETE FROM checklist_template_items WHERE id = ?', id);
}

type ChecklistRunRow = {
  id: number;
  vehicle_id: number;
  template_id: number | null;
  template_name: string | null;
  date: string;
  time: string | null;
  notes: string | null;
  attachments: string | null;
  created_at: string;
};

async function getRunItems(
  db: SQLiteDatabase,
  runIds: number[],
): Promise<Map<number, ChecklistRunItem[]>> {
  const map = new Map<number, ChecklistRunItem[]>();
  if (runIds.length === 0) {
    return map;
  }
  const placeholders = runIds.map(() => '?').join(', ');
  const rows = await db.getAllAsync<{
    id: number;
    run_id: number;
    label: string;
    checked: number;
    position: number;
  }>(
    `SELECT id, run_id, label, checked, position FROM checklist_run_items
     WHERE run_id IN (${placeholders})
     ORDER BY position ASC, id ASC`,
    ...runIds,
  );
  for (const row of rows) {
    const list = map.get(row.run_id) ?? [];
    list.push({
      id: row.id,
      label: row.label,
      checked: row.checked === 1,
      position: row.position,
    });
    map.set(row.run_id, list);
  }
  return map;
}

export async function getChecklistRuns(
  db: SQLiteDatabase,
  vehicleId: number,
): Promise<ChecklistRun[]> {
  const rows = await db.getAllAsync<ChecklistRunRow>(
    `SELECT r.*, t.name AS template_name FROM checklist_runs r
     LEFT JOIN checklist_templates t ON t.id = r.template_id
     WHERE r.vehicle_id = ?
     ORDER BY r.date DESC, r.id DESC`,
    vehicleId,
  );
  const byId = await getRunItems(
    db,
    rows.map((r) => r.id),
  );
  return rows.map((row) => ({
    id: row.id,
    vehicleId: row.vehicle_id,
    templateId: row.template_id,
    templateName: row.template_name,
    date: row.date,
    time: row.time,
    notes: row.notes,
    attachments: row.attachments ?? null,
    items: byId.get(row.id) ?? [],
    createdAt: row.created_at,
  }));
}

export async function getChecklistRunById(
  db: SQLiteDatabase,
  id: number,
): Promise<ChecklistRun | null> {
  const row = await db.getFirstAsync<ChecklistRunRow>(
    `SELECT r.*, t.name AS template_name FROM checklist_runs r
     LEFT JOIN checklist_templates t ON t.id = r.template_id
     WHERE r.id = ?`,
    id,
  );
  if (!row) {
    return null;
  }
  const byId = await getRunItems(db, [row.id]);
  return {
    id: row.id,
    vehicleId: row.vehicle_id,
    templateId: row.template_id,
    templateName: row.template_name,
    date: row.date,
    time: row.time,
    notes: row.notes,
    attachments: row.attachments ?? null,
    items: byId.get(row.id) ?? [],
    createdAt: row.created_at,
  };
}

export async function createChecklistRun(
  db: SQLiteDatabase,
  input: ChecklistRunInput,
): Promise<ChecklistRun | null> {
  const result = await db.runAsync(
    `INSERT INTO checklist_runs (vehicle_id, template_id, date, time, notes, attachments)
     VALUES (?, ?, ?, ?, ?, ?)`,
    input.vehicleId,
    input.templateId ?? null,
    input.date,
    input.time ?? null,
    input.notes ?? null,
    input.attachments ?? null,
  );
  const id = result.lastInsertRowId;
  let position = 0;
  for (const item of input.items) {
    const label = cleanLabel(item.label);
    if (label === '') {
      continue;
    }
    position += 1;
    await db.runAsync(
      'INSERT INTO checklist_run_items (run_id, label, checked, position) VALUES (?, ?, ?, ?)',
      id,
      label,
      item.checked ? 1 : 0,
      position,
    );
  }
  return getChecklistRunById(db, id);
}

export async function deleteChecklistRun(
  db: SQLiteDatabase,
  id: number,
): Promise<void> {
  await db.runAsync('DELETE FROM checklist_run_items WHERE run_id = ?', id);
  await db.runAsync('DELETE FROM checklist_runs WHERE id = ?', id);
}
export async function setChecklistRunItemChecked(
  db: SQLiteDatabase,
  itemId: number,
  checked: boolean,
): Promise<void> {
  await db.runAsync(
    'UPDATE checklist_run_items SET checked = ? WHERE id = ?',
    checked ? 1 : 0,
    itemId,
  );
}

/**
 * A run counts as completed (graduates to log history) when it has at
 * least one item and every item is checked.
 */
export function isChecklistComplete(run: Pick<ChecklistRun, 'items'>): boolean {
  return run.items.length > 0 && run.items.every((item) => item.checked);
}
