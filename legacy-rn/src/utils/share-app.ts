import { Platform, Share } from 'react-native';
export const APP_STORE_URL =
  'https://play.google.com/store/apps/details?id=mymovo.mypp';
export async function shareApp(
  message: string,
): Promise<'shared' | 'copied' | 'cancelled'> {
  if (Platform.OS === 'web') {
    if (typeof navigator.share === 'function') {
      try {
        await navigator.share({
          title: 'myMovo',
          text: message,
          url: APP_STORE_URL,
        });
        return 'shared';
      } catch (error) {
        if (error instanceof Error && error.name === 'AbortError')
          return 'cancelled';
      }
    }
    await navigator.clipboard.writeText(APP_STORE_URL);
    return 'copied';
  }
  const result = await Share.share({
    title: 'myMovo',
    message: `${message}\n${APP_STORE_URL}`,
  });
  return result.action === Share.dismissedAction ? 'cancelled' : 'shared';
}
