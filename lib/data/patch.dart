/// A field to change in a partial update, carrying its new value, which may
/// be null. Leaving the field itself null means "keep the current value".
/// This is the legacy `undefined` (keep) vs `null` (clear) distinction.
final class Patch<T> {
  const Patch(this.value);
  final T value;
}
