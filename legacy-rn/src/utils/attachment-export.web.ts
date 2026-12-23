async function attachmentFile(uri: string): Promise<File> {
  const response = await fetch(uri);
  if (!response.ok) throw new Error('Attachment unavailable');
  const blob = await response.blob();
  const ext =
    (
      {
        'image/png': 'png',
        'image/webp': 'webp',
        'image/gif': 'gif',
        'image/heic': 'heic',
        'application/pdf': 'pdf',
      } as Record<string, string>
    )[blob.type] ?? 'jpg';
  return new File([blob], `mymovo-attachment-${Date.now()}.${ext}`, {
    type: blob.type || 'image/jpeg',
  });
}
export async function downloadAttachment(
  uri: string,
): Promise<'saved' | 'cancelled' | 'shared'> {
  const file = await attachmentFile(uri);
  const url = URL.createObjectURL(file);
  const link = document.createElement('a');
  link.href = url;
  link.download = file.name;
  link.rel = 'noopener';
  document.body.appendChild(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
  return 'saved';
}
export async function shareAttachment(
  uri: string,
): Promise<'shared' | 'unavailable' | 'cancelled'> {
  const file = await attachmentFile(uri);
  if (
    typeof navigator.share !== 'function' ||
    !navigator.canShare?.({ files: [file] })
  )
    return 'unavailable';
  try {
    await navigator.share({ files: [file] });
    return 'shared';
  } catch (error) {
    if (error instanceof Error && error.name === 'AbortError')
      return 'cancelled';
    throw error;
  }
}
