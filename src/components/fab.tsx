import Ionicons from '@expo/vector-icons/Ionicons';
import { Pressable } from 'react-native';

type FabProps = {
  onPress: () => void;
  icon?: keyof typeof Ionicons.glyphMap;
};

export function Fab({ onPress, icon = 'add' }: FabProps) {
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      style={{
        elevation: 6,
        shadowColor: '#000',
        shadowOpacity: 0.35,
        shadowRadius: 10,
        shadowOffset: { width: 0, height: 4 },
      }}
      className="absolute bottom-8 right-6 h-14 w-14 items-center justify-center rounded-full bg-brand active:opacity-90"
    >
      <Ionicons name={icon} size={28} color="#12161A" />
    </Pressable>
  );
}