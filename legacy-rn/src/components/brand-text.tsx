import { Children, type ReactNode } from 'react';
import { Text, type TextProps } from 'react-native';

import { useAppTheme } from '@/context/settings';

/** Keep brand spelling, color and weight consistent in headings and inline copy. */
function brandChildren(children: ReactNode, movoColor: string): ReactNode {
  return Children.map(children, (child) => {
    if (typeof child !== 'string' || !child.includes('myMovo')) return child;
    return child.split('myMovo').flatMap((part, index) => [
      index > 0 ? (
        <Text key={`brand-${index}`} style={{ writingDirection: 'ltr' }}>
          {'\u2066'}
          <Text
            style={{
              color: '#127774',
              fontFamily: 'FiraSans_400Regular',
              fontWeight: '400',
            }}
          >
            my
          </Text>
          <Text
            style={{
              color: movoColor,
              fontFamily: 'FiraSans_700Bold',
              fontWeight: '700',
            }}
          >
            Movo
          </Text>
          {'\u2069'}
        </Text>
      ) : null,
      part,
    ]);
  });
}

export function BrandText({ children, ...props }: TextProps) {
  const { scheme, palette } = useAppTheme();
  return (
    <Text {...props}>
      {brandChildren(
        children,
        scheme === 'dark' ? palette.foreground : '#000000',
      )}
    </Text>
  );
}
