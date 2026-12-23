import { useCallback, useEffect, useRef, useState } from 'react';
import {
  Alert,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  Text,
  View,
  type AlertButton,
  type AlertOptions,
} from 'react-native';
import { ThemeScope } from '@/components/theme-scope';
import { useAppTranslation } from '@/i18n/useAppTranslation';

type Request = {
  title: string;
  message?: string;
  buttons?: AlertButton[];
  options?: AlertOptions;
};

/** Native alerts on devices; an accessible, queued modal on web. */
export function useAppAlert() {
  const { t } = useAppTranslation();
  const [current, setCurrent] = useState<Request | null>(null);
  const active = useRef<Request | null>(null);
  const queue = useRef<Request[]>([]);
  const mounted = useRef(true);
  const restoreFrame = useRef<number | null>(null);
  const opener = useRef<HTMLElement | null>(null);
  const rememberFocus = useCallback(() => {
    if (Platform.OS === 'web' && typeof document !== 'undefined') {
      opener.current = document.activeElement as HTMLElement | null;
    }
  }, []);
  useEffect(() => {
    mounted.current = true;
    return () => {
      mounted.current = false;
      if (restoreFrame.current !== null)
        cancelAnimationFrame(restoreFrame.current);
      const pending = [active.current, ...queue.current];
      active.current = null;
      queue.current = [];
      pending.forEach((item) => item?.options?.onDismiss?.());
    };
  }, []);
  const alert: typeof Alert.alert = useCallback((...args) => {
    if (Platform.OS !== 'web') return Alert.alert(...args);
    const [title, message, buttons, options] = args;
    if (!mounted.current) {
      options?.onDismiss?.();
      return;
    }
    const request = { title, message, buttons, options };
    if (active.current) queue.current.push(request);
    else {
      active.current = request;
      setCurrent(request);
    }
  }, []);
  function finish(button?: AlertButton) {
    const request = active.current;
    if (!request) return;
    active.current = queue.current.shift() ?? null;
    setCurrent(active.current);
    if (button) button.onPress?.();
    else request.options?.onDismiss?.();
    if (Platform.OS === 'web') {
      if (restoreFrame.current !== null)
        cancelAnimationFrame(restoreFrame.current);
      restoreFrame.current = requestAnimationFrame(() => {
        restoreFrame.current = null;
        if (mounted.current && !active.current && opener.current?.isConnected)
          opener.current.focus();
      });
    }
  }
  const buttons = current?.buttons?.length
    ? current.buttons
    : [{ text: t('common.close') }];
  const dialog =
    Platform.OS === 'web' && current ? (
      <Modal
        transparent
        visible
        animationType="none"
        onRequestClose={() => {
          if (current.options?.cancelable !== false) finish();
        }}
      >
        <ThemeScope className="flex-1 items-center justify-center bg-black/60 p-4">
          <View
            {...{ role: 'dialog' as const, 'aria-modal': true }}
            accessibilityViewIsModal
            accessibilityLabel={current.title}
            className="w-full max-w-lg gap-4 rounded-2xl border border-border bg-card p-5"
            style={{ maxHeight: '90%' }}
          >
            <Text
              accessibilityRole="header"
              className="font-sans-semibold text-xl text-foreground"
            >
              {current.title}
            </Text>
            <ScrollView style={{ flexShrink: 1 }}>
              <Text className="font-sans text-base text-foreground">
                {current.message}
              </Text>
            </ScrollView>
            <View className="flex-row flex-wrap justify-end gap-3">
              {buttons.map((button, index) => (
                <Pressable
                  key={index}
                  accessibilityRole="button"
                  onPress={() => finish(button)}
                  className={`min-h-12 justify-center rounded-xl border px-4 py-3 ${button.style === 'destructive' ? 'border-danger' : 'border-border'}`}
                >
                  <Text className="font-sans-semibold text-base text-foreground">
                    {button.text}
                  </Text>
                </Pressable>
              ))}
            </View>
          </View>
        </ThemeScope>
      </Modal>
    ) : null;
  return { alert, dialog, rememberFocus };
}
