/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ['./src/**/*.{js,jsx,ts,tsx}'],
  presets: [require('nativewind/preset')],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        background: 'rgb(var(--color-background) / <alpha-value>)',
        'background-elevated':
          'rgb(var(--color-background-elevated) / <alpha-value>)',
        card: 'rgb(var(--color-card) / <alpha-value>)',
        brand: 'rgb(var(--color-brand) / <alpha-value>)',
        amber: 'rgb(var(--color-brand) / <alpha-value>)',
        teal: 'rgb(var(--color-teal) / <alpha-value>)',
        danger: 'rgb(var(--color-danger) / <alpha-value>)',
        foreground: 'rgb(var(--color-foreground) / <alpha-value>)',
        'foreground-muted':
          'rgb(var(--color-foreground-muted) / <alpha-value>)',
        border: 'rgb(var(--color-border) / <alpha-value>)',
        'on-brand': 'rgb(var(--color-on-brand) / <alpha-value>)',
        live: 'rgb(var(--color-live) / <alpha-value>)',
        slate: 'rgb(var(--color-slate) / <alpha-value>)',
      },
      fontFamily: {
        sans: ['IBMPlexSansArabic_400Regular'],
        'sans-medium': ['IBMPlexSansArabic_500Medium'],
        'sans-semibold': ['IBMPlexSansArabic_600SemiBold'],
        'sans-bold': ['IBMPlexSansArabic_700Bold'],
        mono: ['IBMPlexMono_400Regular'],
        'mono-medium': ['IBMPlexMono_500Medium'],
        'mono-semibold': ['IBMPlexMono_600SemiBold'],
        'mono-bold': ['IBMPlexMono_700Bold'],
      },
    },
  },
  plugins: [],
};