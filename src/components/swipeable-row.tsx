import type { ReactNode } from 'react';
import { Pressable, View } from 'react-native';
import Ionicons from '@expo/vector-icons/Ionicons';
import ReanimatedSwipeable from 'react-native-gesture-handler/ReanimatedSwipeable';

type SwipeableRowProps = {
  children: ReactNode;
  onDelete: () => void;
};

export function SwipeableRow({ children, onDelete }: SwipeableRowProps) {
  return (
    <ReanimatedSwipeable
      friction={2}
      overshootRight={false}
      rightThreshold={40}
      renderRightActions={() => (
        <View className="ml-2 w-20 items-center rounded-2xl bg-danger">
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
