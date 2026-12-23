/** Inclusive local calendar dates; omitted bounds preserve all-time callers. */
export type QueryDateBounds = { from: string; to: string };
/** Below even SQLite builds with the legacy 999-variable limit. */
export const ITEM_QUERY_BATCH_SIZE = 500;
