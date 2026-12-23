/** Only race reads: a timed-out write could still commit and cause unsafe retries. */
export async function readWithTimeout<T>(
  read: Promise<T>,
  milliseconds = 30_000,
): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    return await Promise.race([
      read,
      new Promise<never>((_resolve, reject) => {
        timer = setTimeout(
          () => reject(new Error('Database read timed out')),
          milliseconds,
        );
      }),
    ]);
  } finally {
    if (timer != null) clearTimeout(timer);
  }
}
