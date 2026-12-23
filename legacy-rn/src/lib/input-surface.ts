/** Shared colors for editable inputs and picker fields in every form. */
export function inputSurface(
  error?: string | boolean,
  disabled = false,
): string {
  return `${disabled ? 'bg-background-elevated' : 'bg-card'} ${error ? 'border-danger' : 'border-border'}`;
}
