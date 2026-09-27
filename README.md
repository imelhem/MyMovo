# MyMovo

MyMovo is a local-first vehicle and fleet operations app built with Expo. It tracks vehicles and equipment, fuel and charging, expenses, maintenance, reminders, routes, income, drivers, meter readings, and checklist runs without requiring a remote backend.

## Features

- Vehicle and equipment profiles with photos, drivers, fuel types, and kilometer/mile/hour meters
- Fuel, electric-charging, expense, maintenance, route, income, reading, and checklist records
- Date- or meter-based recurring reminders with local notifications
- Per-vehicle reporting, fleet summaries, income analysis, and charts
- Searchable activity history and detailed record views
- Reusable categories, payment methods, places, drivers, and other managed lists
- English, Arabic, and Russian offline localization with RTL support
- Light, dark, and system themes with configurable formats and units
- Optional local users, roles, PIN-based app lock, and sign-out

## Technology

- Expo SDK 57 and Expo Router
- React Native 0.86 and React 19
- TypeScript in strict mode
- NativeWind and Tailwind CSS
- Expo SQLite
- i18next and AsyncStorage
- Expo notifications, image picker, and file system

See the [Expo SDK 57 reference](https://docs.expo.dev/versions/v57.0.0/) for the versioned platform APIs used by this project.

## Getting Started

Requirements:

- Node.js 22.13 or newer
- npm
- Expo-compatible Android/iOS tooling when running a native development build

Install dependencies:

```bash
npm install
```

Start the Expo development server:

```bash
npm run start
```

Open a native development build or web target:

```bash
npm run android
npm run ios
npm run web
```

## Scripts

| Command             | Purpose                                  |
| ------------------- | ---------------------------------------- |
| `npm run start`     | Start the Expo development server        |
| `npm run android`   | Build and run the Android native project |
| `npm run ios`       | Build and run the iOS native project     |
| `npm run web`       | Start the web target                     |
| `npm run lint`      | Run Expo ESLint checks                   |
| `npm run typecheck` | Run TypeScript without emitting files    |
| `npm run format`    | Format project files with Prettier       |

There is currently no automated test script or test suite.

## Project Structure

```text
src/
├── app/        Expo Router layouts and screens
├── components/ Shared controls, cards, sheets, charts, and timeline UI
├── context/    Settings and local-session providers
├── db/         SQLite schema, migrations, domain models, CRUD, and analytics
├── i18n/       Language initialization, persistence, and formatting
├── lib/        Theme tokens and platform SVG exports
├── locales/    English, Arabic, and Russian translation resources
├── services/   Local notification behavior
└── utils/      Date, formatting, filtering, and photo-storage helpers
```

The application entry point is `expo-router/entry`. Expo Router discovers routes from `src/app`; the `(tabs)` directory is a route group and does not add a URL segment.

## Documentation

- [Screen Reference](docs/SCREENS.md) — architecture, navigation, route parameters, all 32 screens, states, validation, access behavior, and end-to-end flows
- [UI Function Reference](docs/UI_FUNCTIONS.md) — every named screen/component function, local handler, loader, derived helper, and meaningful callback under `src/app` and `src/components`
- [Data Function Reference](docs/DATA_FUNCTIONS.md) — every named database, context, localization, utility, notification, and theme function

## Data and Privacy

Application records are stored in the on-device SQLite database `vehico.db`. Vehicle and attachment images are stored in the application document directory on native platforms. There is no production HTTP API, cloud database, or remote authentication client.

The optional app lock is local-only. PIN values are stored directly in the local users table and are not hashed or protected by a remote identity service.
