/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ['./src/**/*.{js,jsx,ts,tsx}'],
  presets: [require('nativewind/preset')],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        background: '#12161A',
        'background-elevated': '#1B2127',
        card: '#232B32',
        brand: '#F2A93B',
        amber: '#F2A93B',
        teal: '#55D0C2',
        danger: '#E2574C',
        foreground: '#F2F4F6',
        'foreground-muted': '#8A939C',
        border: '#2A323A',
      },
      fontFamily: {
        sans: ['SpaceGrotesk_400Regular'],
        'sans-medium': ['SpaceGrotesk_500Medium'],
        'sans-semibold': ['SpaceGrotesk_600SemiBold'],
        'sans-bold': ['SpaceGrotesk_700Bold'],
        mono: ['IBMPlexMono_400Regular'],
        'mono-medium': ['IBMPlexMono_500Medium'],
        'mono-semibold': ['IBMPlexMono_600SemiBold'],
        'mono-bold': ['IBMPlexMono_700Bold'],
      },
    },
  },
  plugins: [],
};