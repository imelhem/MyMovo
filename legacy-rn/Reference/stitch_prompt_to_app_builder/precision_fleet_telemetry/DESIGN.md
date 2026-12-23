---
name: Precision Fleet Telemetry
colors:
  surface: '#10141a'
  surface-dim: '#10141a'
  surface-bright: '#353940'
  surface-container-lowest: '#0a0e14'
  surface-container-low: '#181c22'
  surface-container: '#1c2026'
  surface-container-high: '#262a31'
  surface-container-highest: '#31353c'
  on-surface: '#dfe2eb'
  on-surface-variant: '#bac9cc'
  inverse-surface: '#dfe2eb'
  inverse-on-surface: '#2d3137'
  outline: '#849396'
  outline-variant: '#3b494c'
  surface-tint: '#00daf3'
  primary: '#c3f5ff'
  on-primary: '#00363d'
  primary-container: '#00e5ff'
  on-primary-container: '#00626e'
  inverse-primary: '#006875'
  secondary: '#4edea3'
  on-secondary: '#003824'
  secondary-container: '#00a572'
  on-secondary-container: '#00311f'
  tertiary: '#ffe9d3'
  on-tertiary: '#472a00'
  tertiary-container: '#ffc681'
  on-tertiary-container: '#7e4e00'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#9cf0ff'
  primary-fixed-dim: '#00daf3'
  on-primary-fixed: '#001f24'
  on-primary-fixed-variant: '#004f58'
  secondary-fixed: '#6ffbbe'
  secondary-fixed-dim: '#4edea3'
  on-secondary-fixed: '#002113'
  on-secondary-fixed-variant: '#005236'
  tertiary-fixed: '#ffddb8'
  tertiary-fixed-dim: '#ffb95f'
  on-tertiary-fixed: '#2a1700'
  on-tertiary-fixed-variant: '#653e00'
  background: '#10141a'
  on-background: '#dfe2eb'
  surface-variant: '#31353c'
typography:
  headline-xl:
    fontFamily: Inter
    fontSize: 36px
    fontWeight: '700'
    lineHeight: 44px
  headline-xl-mobile:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
  headline-lg:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  headline-md:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  telemetry-metric-lg:
    fontFamily: JetBrains Mono
    fontSize: 32px
    fontWeight: '600'
    lineHeight: 36px
    letterSpacing: -0.02em
  telemetry-metric-sm:
    fontFamily: JetBrains Mono
    fontSize: 16px
    fontWeight: '500'
    lineHeight: 20px
  label-code:
    fontFamily: JetBrains Mono
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
    letterSpacing: 0.06em
  label-caps:
    fontFamily: Inter
    fontSize: 10px
    fontWeight: '700'
    lineHeight: 12px
    letterSpacing: 0.08em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style
The design system targets fleet operators, field mechanics, and vehicle managers who demand high-speed operational clarity under intense environmental conditions—from glaring tarmac daylight to low-light depot bays. The personality balances precision aerospace engineering with rugged automotive utility: disciplined, telemetry-driven, and hyper-legible. 

The aesthetic is Modern Automotive Cockpit with Tactile Glassmorphism: dark, high-contrast structural planes paired with luminous telemetry readouts, micro-borders with subtle internal bevel reflections, and floating ergonomic controls engineered for one-handed thumb reach during field inspections. The interface avoids frivolous ornamentation in favor of data density, real-time feedback meters, and high-urgency status signaling.

## Colors
The system operates primarily in a calibrated dark mode to minimize eye fatigue during night operations and preserve high dynamic range for instrument diagnostics. Surfaces are tiered through deep charcoal and obsidian tones, preventing the visual flatness of pure black while emphasizing visual hierarchy:

- **Primary (`#00E5FF` / Electric Cyan):** Core interactives, telemetry pings, EV charging states, active toggles, and thumb-driven primary actions.
- **Secondary (`#10B981` / Emerald Matrix):** Healthy status signals, completed maintenance intervals, synchronized offline buffers, and optimal pressure/fuel metrics.
- **Tertiary (`#F59E0B` / Warning Amber):** Upcoming service schedules, low fluid/battery thresholds, inspection due warnings, and pending local sync queues.
- **Critical / Overdue (`#FF3B30` / Coral Crimson):** Immediate safety alerts, mechanical faults, overdue tasks, and hardware disconnection errors.
- **Neutral Base (`#0D1117` / Deep Slate):** Ground level foundation, tiered upwards through `#161B22` (Card Base) and `#21262D` (Elevated/Floating elements).

## Typography
Type hierarchy is segmented between high-legibility UI text and high-precision instrument readouts:
- **Inter** provides neutral, distraction-free clarity across system notifications, fleet overview dashboards, input labels, and running logs.
- **JetBrains Mono** provides fixed-pitch certainty for VIN strings, digital odometers, GPS coordinates, tire pressures, diagnostic trouble codes (DTCs), and currency calculations. It prevents numerical jitter during real-time telemetry streaming and renders zero figures distinctly from the letter 'O'.
- Use uppercase styling exclusively on `label-caps` and `label-code` for hardware status chips, telemetry units (e.g., `PSI`, `KWH`, `RPM`), and state markers.

## Layout & Spacing
The layout follows a mobile-first, fluid column structure built around thumb ergonomics and field efficiency.

- **Mobile Viewport (up to 599px):** 4-column layout with `1rem` outer margins and `0.75rem` gutters. Touch targets maintain a minimum vertical height of 48px to accommodate gloved or moving-vehicle use. Key operational controls are anchored to the bottom screen safe area.
- **Tablet & Cockpit Mounts (600px - 1023px):** 8-column layout with `1.5rem` margins and `1rem` gutters. Splits screen real estate into a left vehicle telemetry HUD and a right inspection/checklist action column.
- **Vertical Rhythm:** Strict 4px base increment. Data tiles use `space-sm` internal padding for dense metrics, while interactive touch targets expand to `space-md` and `space-lg`.

## Elevation & Depth
Depth is articulated via structured luminescence, layered translucency, and sub-pixel internal borders rather than heavy ambient drop shadows:

- **Level 0 (Canvas Base):** Deep Slate (`#0D1117`), flat, absorbing ambient glare.
- **Level 1 (Card & Module Layer):** Surface color `#161B22` with a 1px inner hairline stroke of `rgba(255, 255, 255, 0.08)`.
- **Level 2 (Tactile Glass Cards):** Surface filled with `rgba(22, 27, 34, 0.75)`, backed by a `backdrop-blur(16px)` filter, bordered by `rgba(0, 229, 255, 0.15)` for active assets.
- **Level 3 (Floating Pill Controls & Overlays):** Semi-opaque `#21262D` at 85% opacity, `backdrop-blur(24px)`, supported by a localized directional drop-shadow: `0 8px 32px rgba(0, 0, 0, 0.45)` and top hairline highlight of `rgba(255, 255, 255, 0.15)` simulating a physical glass lens.

## Shapes
The interface deploys structured radii that soften industrial harshness while maintaining technical discipline:
- Standard interactive elements, stat tiles, and cards use `0.5rem` (8px) corners.
- Large contextual bottom sheets, modal cards, and floating panels use `1rem` (16px) corners (`rounded-lg`).
- Navigation bars, status pills, filter chips, and primary floating action buttons use full pill geometry (`9999px`) to distinguish fluid interactive elements from rigid technical telemetry cards.

## Components

- **Floating Pill Navigation:** A bottom-anchored, floating bar isolated from the display edges. Constructed with 85% translucent slate, 20px blur, and micro-borders. Features oversized thumb-target icons with Electric Cyan glow dots for the active tab and an offline sync status indicator.
- **Tactile Glass Cards:** Used for individual vehicle overviews and work orders. Backed by frosted blur, featuring an upper-right urgency pip (Cyan, Emerald, Amber, Crimson) and a distinct top separator separating vehicle identity from raw data.
- **Telemetry Stat Tiles:** Compact grid items with high-contrast JetBrains Mono figures. Features subtext unit labels (`PSI`, `V`, `MPH`) aligned to the baseline and dynamic color tinting when values enter warning or critical states.
- **Progress & Inspection Rings:** SVG stroke-dash meters with glow paths. Cyan handles battery/EV fuel, Emerald shows passed inspection checkpoints, and Crimson flags remaining critical alerts.
- **Urgency Indicator Badges:** Full-pill capsules containing an animated status dot and monospaced text (`SYNCED`, `DUE SOON`, `OFFLINE BUFFER`, `CRITICAL`). Outlines are color-matched at 30% alpha with a 10% fill.
- **Input Fields & Ergonomic Forms:** High-contrast text boxes with dark gray fills (`#161B22`), 1px neutral borders that transition to Electric Cyan on focus. Built with large steppers and instant validation toggles to streamline data entry while wearing work gloves.