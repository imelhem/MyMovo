import type { TextProps } from 'react-native';
import { BrandText } from '@/components/brand-text';
import { usePurchases } from '@/purchases/context';

/** Keep the app name and subscription tier together, including in RTL headers. */
export function AppBrandTitle({
  style,
  ...props
}: Omit<TextProps, 'children'>) {
  const { hasPro } = usePurchases();
  return (
    <BrandText {...props} style={[style, { writingDirection: 'ltr' }]}>
      {`\u2066myMovo - ${hasPro ? 'Pro' : 'Free'}\u2069`}
    </BrandText>
  );
}
