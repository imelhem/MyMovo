import type { ReactNode } from 'react';
import { Pressable, View } from 'react-native';
import Ionicons from '@expo/vector-icons/Ionicons';
import ReanimatedSwipeable from 'react-native-gesture-handler/ReanimatedSwipeable';

import { useSession } from '@/context/session';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type SwipeableRowProps = {
  children: ReactNode;
  onDelete: () => void;
  disabled?: boolean;
};

export function SwipeableRow({
  children,
  onDelete,
  disabled = false,
}: SwipeableRowProps) {
  const { can } = useSession();
  const { isRTL } = useAppTranslation();
  if (disabled || !can('delete')) {
    return <>{children}</>;
  }
  return (
    <ReanimatedSwipeable
      friction={2}
      overshootRight={false}
      rightThreshold={40}
      renderRightActions={() => (
        <View
          className={`w-20 items-center rounded-2xl bg-danger ${
            isRTL ? 'mr-2' : 'ml-2'
          }`}
        >
          <Pressable
            onPress={onDelete}
            className="flex-1 items-center justify-center"
          >
            <Ionicons name="trash" size={22} color="#FFFFFF" />
          </Pressable>
        </View>
      )}
    >
      {children}
    </ReanimatedSwipeable>
  );
}
