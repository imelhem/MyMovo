import { Alert } from 'react-native';
import type { RestoreMode } from './types';

type Translate = (key: string, values?: { name: string }) => string;

/** Mode selection followed by two explicit confirmations, for either restore mode. */
export async function confirmBackupRestore(
  t: Translate,
  name: string,
  showAlert: typeof Alert.alert = Alert.alert,
): Promise<RestoreMode | null> {
  const mode = await new Promise<RestoreMode | null>((resolve) => {
    showAlert(
      t('backup.import.title'),
      t('backup.import.chooseMode', { name }),
      [
        {
          text: t('common.cancel'),
          style: 'cancel',
          onPress: () => resolve(null),
        },
        { text: t('backup.import.merge'), onPress: () => resolve('merge') },
        {
          text: t('backup.import.replace'),
          style: 'destructive',
          onPress: () => resolve('replace'),
        },
      ],
      { cancelable: true, onDismiss: () => resolve(null) },
    );
  });
  if (!mode) return null;
  for (const step of ['confirmMode', 'finalConfirm'] as const) {
    const accepted = await new Promise<boolean>((resolve) => {
      showAlert(
        t(`backup.import.${step}`),
        `${name}\n\n${t(mode === 'merge' ? 'backup.import.mergeConfirm' : 'backup.import.replaceConfirm')}`,
        [
          {
            text: t('common.cancel'),
            style: 'cancel',
            onPress: () => resolve(false),
          },
          {
            text: t(
              step === 'finalConfirm'
                ? 'backup.import.confirm'
                : 'backup.import.continue',
            ),
            style: mode === 'replace' ? 'destructive' : 'default',
            onPress: () => resolve(true),
          },
        ],
        { cancelable: true, onDismiss: () => resolve(false) },
      );
    });
    if (!accepted) return null;
  }
  return mode;
}
