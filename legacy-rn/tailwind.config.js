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
        sans: ['FiraSans_400Regular'],
        'sans-medium': ['FiraSans_500Medium'],
        'sans-semibold': ['FiraSans_600SemiBold'],
        'sans-bold': ['FiraSans_700Bold'],
        mono: ['FiraCode_400Regular'],
        'mono-medium': ['FiraCode_500Medium'],
        'mono-semibold': ['FiraCode_600SemiBold'],
        'mono-bold': ['FiraCode_700Bold'],
      },
    },
  },
  plugins: [],
};