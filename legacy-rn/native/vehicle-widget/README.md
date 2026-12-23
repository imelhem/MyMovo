# Android vehicle widget

Add **myMovo** from the Android home screen's Widgets picker. Setup always asks which active car belongs to that instance, showing its name and plate. Tap the three-dot control (or the launcher's Edit action) to change it. Multiple widgets keep independent selections.

The compact widget shows the vehicle photo (car icon fallback), odometer, and next reminder or scheduled service. Fill-up and Open car carry the selected vehicle into the app. App Lock remains enforced; widget destinations are validated and resumed after successful unlock. Missing/inactive cars never silently fall back to another car.

Data refreshes when the app leaves the foreground, every 30 minutes as permitted by Android, and when Refresh is tapped. The widget opens Expo's existing `files/SQLite/vehico.db` read-only, off the UI thread. It never creates a database or runs migrations. Read failures show a retry message. Widget summaries are visible on the home screen even when App Lock is enabled; opening app data still requires unlocking.

`plugins/with-vehicle-widget.js` copies these Kotlin, SQL, and resource sources during Android prebuild and registers configuration/receiver metadata and the foreground-exit refresh hook. Do not maintain generated `android/` copies independently.

Tests cover the actual SQL against real SQLite, validated widget navigation, selected-car routing, deleted/inactive cars, and PIN-gated action continuation. Native Kotlin/resources are compiled with Gradle. This implementation is Android-specific; it does not add an iOS widget extension.

## Reminders and Quick Log widgets

The original provider is now the Reminders widget, retaining existing per-instance car selections. The separate Quick Log provider uses the same mandatory vehicle chooser; cancelling setup does not add a configured widget. The ⋮ control changes the car later.

Reminders displays the selected car and up to two pending/overdue reminders or scheduled services, with due dates, distance and remaining/overdue values. Tap the widget to open that car’s reminders. Quick Log has seven named shortcuts: fill-up, expense, service, route, income, checklists and a new reminder. All links pass through App Lock, validate the chosen active car and respect create permissions.

Rounded purple/cyan headers and circular action icons follow the reference. Surface/text colors use Android day/night resources, independently of the app’s theme preference. Configuration, date/time changes, periodic updates and leaving the app refresh both providers. The layouts use locale direction and labels in English, Arabic, Spanish and Russian. No vehicle photos are required by these new designs.

Verification: navigation/unlock and real SQLite tests cover all destinations, read-only creation, deleted/inactive vehicles, list limits and per-car filtering. Android resource/Kotlin compilation is required after copying sources or prebuild. Physical launcher placement, resizing and live day/night transitions still require device verification; web previews cannot validate native RemoteViews.
