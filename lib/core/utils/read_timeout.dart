// Port of legacy-rn/src/utils/read-timeout.ts.
import 'dart:async';

/// Only race reads: a timed-out write could still commit and cause unsafe
/// retries.
Future<T> readWithTimeout<T>(
  Future<T> read, [
  Duration timeout = const Duration(seconds: 30),
]) => read.timeout(
  timeout,
  onTimeout: () => throw TimeoutException('Database read timed out', timeout),
);
