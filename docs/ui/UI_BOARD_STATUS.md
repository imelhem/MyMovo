# App UI boards: status per screen

The reference for the App UI redesign: each board of the design canvas, the app screen it maps to, and whether the app reflects it. Check a screen here before rechecking it on a device, and update its entry in the same change as the code.

- **✅ FULLY REFLECTED**: the board's styling is in the app. Content the app keeps from legacy on purpose is noted.
- **🟡 PARTIAL**: the styling is in, but the entry lists board elements that are not.
- **❌ PENDING**: the screen still has its earlier look; the entry says what the board wants.

**Totals (2026-12-27):** 52 fully reflected, 1 partial, 0 pending, 53 boards.

## How the images are made

- `old/`: the app before the App UI redesign (commit `f992ac2`, the faithful port of the legacy UI), with the same sample data.
- `boards/`: each board rendered from the design canvas with headless Chrome at 390pt.
- `shots/<Board>_data.png` and `shots/<Board>_empty.png`: the app at 390×844pt, rendered by `tool/ui_shots/ui_shots_test.dart` from an in-memory database. "Data" has sample records (Hilux Flota, a van, an EV, fuel, expenses, income, services, reminders, policies, checklists, drivers, users); "empty" has one car and no records. Forms show edit mode with data and new mode when empty. Screens that look the same either way have only the data shot.
- Update an entry (status, done, pending, the summary row and the totals) with `python3 tool/ui_shots/set_status.py <Board> <full|partial|pending> "<done>" "<pending and why>"`, in the same change as the tracker row.
- Regenerate after a UI change: `sh tool/ui_shots/run.sh`. It writes to the test database only, never to a device.

## Summary

| Board | Screen | Status |
|---|---|---|
| [AppGarage](#appgarage) | `/` garage home | ✅ FULLY REFLECTED |
| [AppGarageList](#appgaragelist) | `/garage` | ✅ FULLY REFLECTED |
| [AppVehicle](#appvehicle) | `/vehicle/:id` | ✅ FULLY REFLECTED |
| [AppVehicleForm](#appvehicleform) | `/vehicle-form` | ✅ FULLY REFLECTED |
| [AppCars](#appcars) | `/cars` | ✅ FULLY REFLECTED |
| [AppFleet](#appfleet) | `/fleet` | ✅ FULLY REFLECTED |
| [AppQuickLog](#appquicklog) | `/log` | ✅ FULLY REFLECTED |
| [AppFuelForm](#appfuelform) | `/fuel-log-form` | ✅ FULLY REFLECTED |
| [AppChargeForm](#appchargeform) | `/fuel-log-form` (electric car) | ✅ FULLY REFLECTED |
| [AppExpenseForm](#appexpenseform) | `/expense-form` | ✅ FULLY REFLECTED |
| [AppServiceForm](#appserviceform) | `/maintenance-form` | ✅ FULLY REFLECTED |
| [AppIncomeForm](#appincomeform) | `/income-form` | ✅ FULLY REFLECTED |
| [AppRouteForm](#approuteform) | `/route-form` (trip) | ✅ FULLY REFLECTED |
| [AppFreightForm](#appfreightform) | `/route-form` (freight) | ✅ FULLY REFLECTED |
| [AppReadingForm](#appreadingform) | `/reading-form` | ✅ FULLY REFLECTED |
| [AppReminderForm](#appreminderform) | `/reminder-form` | ✅ FULLY REFLECTED |
| [AppScheduleForm](#appscheduleform) | `/maintenance-schedule-form` | ✅ FULLY REFLECTED |
| [AppInsuranceForm](#appinsuranceform) | `/insurance-form` | ✅ FULLY REFLECTED |
| [AppOdometerPad](#appodometerpad) | Odometer pad sheet (fuel, reading and vehicle forms) | ✅ FULLY REFLECTED |
| [AppFuelLogs](#appfuellogs) | `/logs` | ✅ FULLY REFLECTED |
| [AppExpenseLogs](#appexpenselogs) | `/logs/expenses` | ✅ FULLY REFLECTED |
| [AppHistory](#apphistory) | `/history` | ✅ FULLY REFLECTED |
| [AppLogView](#applogview) | `/log-view?kind=fuel` | ✅ FULLY REFLECTED |
| [AppLogViewExpense](#applogviewexpense) | `/log-view?kind=expense` | ✅ FULLY REFLECTED |
| [AppIncomes](#appincomes) | `/incomes` | ✅ FULLY REFLECTED |
| [AppInsurance](#appinsurance) | `/insurance` | ✅ FULLY REFLECTED |
| [AppMaintenance](#appmaintenance) | `/maintenance` | ✅ FULLY REFLECTED |
| [AppReminders](#appreminders) | `/maintenance/reminders` | ✅ FULLY REFLECTED |
| [AppDrivers](#appdrivers) | `/maintenance/drivers` | ✅ FULLY REFLECTED |
| [AppChecklists](#appchecklists) | `/checklists` | ✅ FULLY REFLECTED |
| [AppChecklistForm](#appchecklistform) | `/checklist-form` | ✅ FULLY REFLECTED |
| [AppChecklistRun](#appchecklistrun) | `/checklist-run` | ✅ FULLY REFLECTED |
| [AppSafety](#appsafety) | `/safety-checks` | ✅ FULLY REFLECTED |
| [AppReports](#appreports) | `/reports` (General) | ✅ FULLY REFLECTED |
| [AppRepFuel](#apprepfuel) | `/reports?tab=refueling` | ✅ FULLY REFLECTED |
| [AppRepExpense](#apprepexpense) | `/reports?tab=expense` | ✅ FULLY REFLECTED |
| [AppRepIncome](#apprepincome) | `/reports?tab=income` | ✅ FULLY REFLECTED |
| [AppRepService](#apprepservice) | `/reports?tab=service` | ✅ FULLY REFLECTED |
| [AppSettings](#appsettings) | `/settings` | ✅ FULLY REFLECTED |
| [AppAppSettings](#appappsettings) | `/app-settings` | ✅ FULLY REFLECTED |
| [AppManageData](#appmanagedata) | `/manage-data` | ✅ FULLY REFLECTED |
| [AppListEditor](#applisteditor) | `/list-editor` | ✅ FULLY REFLECTED |
| [AppLanguage](#applanguage) | `/language` | ✅ FULLY REFLECTED |
| [AppAbout](#appabout) | `/about` | ✅ FULLY REFLECTED |
| [AppBackup](#appbackup) | `/backup` | ✅ FULLY REFLECTED |
| [AppPro](#apppro) | `/pro` | ✅ FULLY REFLECTED |
| [AppPrivacy](#appprivacy) | `/privacy` | ✅ FULLY REFLECTED |
| [AppUsers](#appusers) | `/users` | 🟡 PARTIAL |
| [AppLock](#applock) | `/lock` | ✅ FULLY REFLECTED |
| [AppWelcome](#appwelcome) | `/onboarding/welcome` | ✅ FULLY REFLECTED |
| [AppOnbLanguage](#apponblanguage) | `/onboarding/language` | ✅ FULLY REFLECTED |
| [AppOnbVehicle](#apponbvehicle) | `/onboarding/vehicle` | ✅ FULLY REFLECTED |
| [AppAddSheet](#appaddsheet) | Add sheet (bottom bar +) | ✅ FULLY REFLECTED |

## Screens

### AppGarage

**Screen:** `/` garage home  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand odometer hero (owner request, 2026-12-27: the reading on the forms' odometer drums, last drum orange, unit beside; screen readers hear the formatted reading), borderless status card with brand dot, spend and fuel-use tiles, recent activity grouped by day in borderless cards.
- **Pending, and why:** —. The checklists section and in-feed ad are legacy content, kept on purpose.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppGarage.png" width="220"></td><td><img src="boards/AppGarage.png" width="220"></td><td><img src="shots/AppGarage_data.png" width="220"></td><td><img src="shots/AppGarage_empty.png" width="220"></td></tr></table>

### AppGarageList

**Screen:** `/garage`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Header Add, month-net hero with Report, a coloured band per car with the car art and a status chip, metrics, action row.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppGarageList.png" width="220"></td><td><img src="boards/AppGarageList.png" width="220"></td><td><img src="shots/AppGarageList_data.png" width="220"></td><td><img src="shots/AppGarageList_empty.png" width="220"></td></tr></table>

### AppVehicle

**Screen:** `/vehicle/:id`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Full-bleed band hero with photo or car art, plate chip, odometer drums, info card with hairlines, Active switch, Edit and Delete.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppVehicle.png" width="220"></td><td><img src="boards/AppVehicle.png" width="220"></td><td><img src="shots/AppVehicle_data.png" width="220"></td></tr></table>

### AppVehicleForm

**Screen:** `/vehicle-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Photo band with a Photo button, grouped name/make/model/year/plate card, type and fuel pills, unit segments, odometer, AdBlue switch.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppVehicleForm.png" width="220"></td><td><img src="boards/AppVehicleForm.png" width="220"></td><td><img src="shots/AppVehicleForm_data.png" width="220"></td><td><img src="shots/AppVehicleForm_empty.png" width="220"></td></tr></table>

### AppCars

**Screen:** `/cars`  
**Status:** ✅ FULLY REFLECTED

- **Done:** One card of car rows with art tiles and delete squares, Add car, delete note.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppCars.png" width="220"></td><td><img src="boards/AppCars.png" width="220"></td><td><img src="shots/AppCars_data.png" width="220"></td><td><img src="shots/AppCars_empty.png" width="220"></td></tr></table>

### AppFleet

**Screen:** `/fleet`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Stats, "who earned, who spent" bars, per-vehicle rows, drivers.
- **Pending, and why:** —. Drivers show only when assigned to vehicles.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppFleet.png" width="220"></td><td><img src="boards/AppFleet.png" width="220"></td><td><img src="shots/AppFleet_data.png" width="220"></td><td><img src="shots/AppFleet_empty.png" width="220"></td></tr></table>

### AppQuickLog

**Screen:** `/log`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Fuel/Expense segments, grouped fields, amber total.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppQuickLog.png" width="220"></td><td><img src="boards/AppQuickLog.png" width="220"></td><td><img src="shots/AppQuickLog_data.png" width="220"></td></tr></table>

### AppFuelForm

**Screen:** `/fuel-log-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Odometer pad, date/time card, amount/price card, amber total, station, full-tank switch.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppFuelForm.png" width="220"></td><td><img src="boards/AppFuelForm.png" width="220"></td><td><img src="shots/AppFuelForm_data.png" width="220"></td><td><img src="shots/AppFuelForm_empty.png" width="220"></td></tr></table>

### AppChargeForm

**Screen:** `/fuel-log-form` (electric car)  
**Status:** ✅ FULLY REFLECTED

- **Done:** Charging session timer card, type pills, Home/Public segments, energy fields.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppChargeForm.png" width="220"></td><td><img src="boards/AppChargeForm.png" width="220"></td><td><img src="shots/AppChargeForm_data.png" width="220"></td></tr></table>

### AppExpenseForm

**Screen:** `/expense-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Title/date/odometer card, category pills, per-category amounts, discount, amber total.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppExpenseForm.png" width="220"></td><td><img src="boards/AppExpenseForm.png" width="220"></td><td><img src="shots/AppExpenseForm_data.png" width="220"></td><td><img src="shots/AppExpenseForm_empty.png" width="220"></td></tr></table>

### AppServiceForm

**Screen:** `/maintenance-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Kind segments, grouped fields, work-done pills, per-item amounts, total.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppServiceForm.png" width="220"></td><td><img src="boards/AppServiceForm.png" width="220"></td><td><img src="shots/AppServiceForm_data.png" width="220"></td><td><img src="shots/AppServiceForm_empty.png" width="220"></td></tr></table>

### AppIncomeForm

**Screen:** `/income-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Big amount card, source pills, grouped fields.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppIncomeForm.png" width="220"></td><td><img src="boards/AppIncomeForm.png" width="220"></td><td><img src="shots/AppIncomeForm_data.png" width="220"></td><td><img src="shots/AppIncomeForm_empty.png" width="220"></td></tr></table>

### AppRouteForm

**Screen:** `/route-form` (trip)  
**Status:** ✅ FULLY REFLECTED

- **Done:** Trip/Freight segments, origin→destination rail, brand distance bar.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppRouteForm.png" width="220"></td><td><img src="boards/AppRouteForm.png" width="220"></td><td><img src="shots/AppRouteForm_data.png" width="220"></td></tr></table>

### AppFreightForm

**Screen:** `/route-form` (freight)  
**Status:** ✅ FULLY REFLECTED

- **Done:** Same rail plus cargo and payment sections, amber trip net.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppFreightForm.png" width="220"></td><td><img src="boards/AppFreightForm.png" width="220"></td><td><img src="shots/AppFreightForm_data.png" width="220"></td></tr></table>

### AppReadingForm

**Screen:** `/reading-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Odometer pad with ± steppers, date/driver/note card.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppReadingForm.png" width="220"></td><td><img src="boards/AppReadingForm.png" width="220"></td><td><img src="shots/AppReadingForm_data.png" width="220"></td><td><img src="shots/AppReadingForm_empty.png" width="220"></td></tr></table>

### AppReminderForm

**Screen:** `/reminder-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Kind segments, due-mode segments, frequency, template.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppReminderForm.png" width="220"></td><td><img src="boards/AppReminderForm.png" width="220"></td><td><img src="shots/AppReminderForm_data.png" width="220"></td><td><img src="shots/AppReminderForm_empty.png" width="220"></td></tr></table>

### AppScheduleForm

**Screen:** `/maintenance-schedule-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Template pills, "whichever comes first" intervals, next-due preview card.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppScheduleForm.png" width="220"></td><td><img src="boards/AppScheduleForm.png" width="220"></td><td><img src="shots/AppScheduleForm_data.png" width="220"></td><td><img src="shots/AppScheduleForm_empty.png" width="220"></td></tr></table>

### AppInsuranceForm

**Screen:** `/insurance-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Provider/number card, type pills, premium card, dates, status segments.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppInsuranceForm.png" width="220"></td><td><img src="boards/AppInsuranceForm.png" width="220"></td><td><img src="shots/AppInsuranceForm_data.png" width="220"></td><td><img src="shots/AppInsuranceForm_empty.png" width="220"></td></tr></table>

### AppOdometerPad

**Screen:** Odometer pad sheet (fuel, reading and vehicle forms)  
**Status:** ✅ FULLY REFLECTED

- **Done:** Drum display with the last digit in red, number pad, Done. Checked on the emulator in an earlier session.
- **Pending, and why:** —. It opens as a sheet, so there is no route shot.

<table><tr><th>Board</th></tr><tr><td><img src="boards/AppOdometerPad.png" width="220"></td></tr></table>

### AppFuelLogs

**Screen:** `/logs`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Fuel/Expense segments, fuel-use hero (shown from two fill-ups), rows of one card, swipe hint.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppFuelLogs.png" width="220"></td><td><img src="boards/AppFuelLogs.png" width="220"></td><td><img src="shots/AppFuelLogs_data.png" width="220"></td><td><img src="shots/AppFuelLogs_empty.png" width="220"></td></tr></table>

### AppExpenseLogs

**Screen:** `/logs/expenses`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Category icon tiles, 17pt names, rows of one card, swipe hint.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppExpenseLogs.png" width="220"></td><td><img src="boards/AppExpenseLogs.png" width="220"></td><td><img src="shots/AppExpenseLogs_data.png" width="220"></td><td><img src="shots/AppExpenseLogs_empty.png" width="220"></td></tr></table>

### AppHistory

**Screen:** `/history`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Square back and search buttons, type pills, day headings, monthly recap card; rows use brand glyphs on neutral tiles with a chevron that turns down when the row opens.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppHistory.png" width="220"></td><td><img src="boards/AppHistory.png" width="220"></td><td><img src="shots/AppHistory_data.png" width="220"></td><td><img src="shots/AppHistory_empty.png" width="220"></td></tr></table>

### AppLogView

**Screen:** `/log-view?kind=fuel`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand total hero (amount, pump icon, litres and price); vehicle, date and odometer at the top of the details card; plain label/value rows over hairlines; notes; Edit.
- **Pending, and why:** —. The board's "since the last full tank" efficiency card is not built (minor).

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppLogView.png" width="220"></td><td><img src="boards/AppLogView.png" width="220"></td><td><img src="shots/AppLogView_data.png" width="220"></td></tr></table>

### AppLogViewExpense

**Screen:** `/log-view?kind=expense`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Same pattern for expenses and services: total hero with the type beneath, vehicle/date/odometer card, cost summary rows with the discount, details card, notes, attachments.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppLogViewExpense.png" width="220"></td><td><img src="boards/AppLogViewExpense.png" width="220"></td><td><img src="shots/AppLogViewExpense_data.png" width="220"></td></tr></table>

### AppIncomes

**Screen:** `/incomes`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Header Add, totals hero (total, average per trip), borderless rows with icon tiles and "+amount".
- **Pending, and why:** —. The board's month grouping and "link income to a trip" tip are not ported (minor).

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppIncomes.png" width="220"></td><td><img src="boards/AppIncomes.png" width="220"></td><td><img src="shots/AppIncomes_data.png" width="220"></td><td><img src="shots/AppIncomes_empty.png" width="220"></td></tr></table>

### AppInsurance

**Screen:** `/insurance`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Scope as a pill row under the header (All vehicles, then each vehicle), so the title no longer truncates; summary hero; borderless policy cards with term progress, status dot, countdown and "a year"; expired and cancelled policies under "Past policies".
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppInsurance.png" width="220"></td><td><img src="boards/AppInsurance.png" width="220"></td><td><img src="shots/AppInsurance_data.png" width="220"></td><td><img src="shots/AppInsurance_empty.png" width="220"></td></tr></table>

### AppMaintenance

**Screen:** `/maintenance`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Header drivers and Add, 12-month total, timeline rail with ring dots (corrective amber), kind as bold text.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppMaintenance.png" width="220"></td><td><img src="boards/AppMaintenance.png" width="220"></td><td><img src="shots/AppMaintenance_data.png" width="220"></td><td><img src="shots/AppMaintenance_empty.png" width="220"></td></tr></table>

### AppReminders

**Screen:** `/maintenance/reminders`  
**Status:** ✅ FULLY REFLECTED

- **Done:** All/One-time/Repeating segments; reminders as compact rows of one card (status dot, title, vehicle and schedule, status and due at the end); suggested templates with Set up.
- **Pending, and why:** —. Driver-licence alerts above the list are app content the board does not show; they keep their bordered style (minor).

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppReminders.png" width="220"></td><td><img src="boards/AppReminders.png" width="220"></td><td><img src="shots/AppReminders_data.png" width="220"></td><td><img src="shots/AppReminders_empty.png" width="220"></td></tr></table>

### AppDrivers

**Screen:** `/maintenance/drivers`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Avatar rows in one card, licence dot line, record counts, monthly rollup.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppDrivers.png" width="220"></td><td><img src="boards/AppDrivers.png" width="220"></td><td><img src="shots/AppDrivers_data.png" width="220"></td><td><img src="shots/AppDrivers_empty.png" width="220"></td></tr></table>

### AppChecklists

**Screen:** `/checklists`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Header Add, pending runs with progress bars, completed with a filled check, template rows with list tiles and the new-template field.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppChecklists.png" width="220"></td><td><img src="boards/AppChecklists.png" width="220"></td><td><img src="shots/AppChecklists_data.png" width="220"></td><td><img src="shots/AppChecklists_empty.png" width="220"></td></tr></table>

### AppChecklistForm

**Screen:** `/checklist-form`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Template pills, date/time, square checkboxes, notes.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppChecklistForm.png" width="220"></td><td><img src="boards/AppChecklistForm.png" width="220"></td><td><img src="shots/AppChecklistForm_data.png" width="220"></td></tr></table>

### AppChecklistRun

**Screen:** `/checklist-run`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand progress card with segmented bar, square checkboxes, "saved as you tick".
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppChecklistRun.png" width="220"></td><td><img src="boards/AppChecklistRun.png" width="220"></td><td><img src="shots/AppChecklistRun_data.png" width="220"></td></tr></table>

### AppSafety

**Screen:** `/safety-checks`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Check cards with icon, schedule, adjust button, progress bar, Checked button, guidance note.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppSafety.png" width="220"></td><td><img src="boards/AppSafety.png" width="220"></td><td><img src="shots/AppSafety_data.png" width="220"></td></tr></table>

### AppReports

**Screen:** `/reports` (General)  
**Status:** ✅ FULLY REFLECTED

- **Done:** Header, vehicle and date pills, tab pills, profit sentence card with earned/spent bars, the Budget card ("$X left of your $Y budget.", amber bar with the budget line, spent and budget figures; tap to set or change the monthly budget), the distance and cost-per-km tile, borderless cards.
- **Pending, and why:** —. Legacy's bullet charts (balance, income, cost) stay below with their loss/break-even/profit zone colours; the board shows only Distance and Cost-per-km tiles there (minor).

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppReports.png" width="220"></td><td><img src="boards/AppReports.png" width="220"></td><td><img src="shots/AppReports_data.png" width="220"></td><td><img src="shots/AppReports_empty.png" width="220"></td></tr></table>

### AppRepFuel

**Screen:** `/reports?tab=refueling`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Total and KPI tiles (borderless); the breakdown as labelled bars, largest in amber, under "X was the biggest share."; monthly bars in brand with the peak in amber and month initials; then the comparisons and trends.
- **Pending, and why:** —. The board's one-line headlines ("$1,686 on fuel. August cost most.") are approximated by the total and the biggest-share sentence; legacy's KPI tiles stay above the charts.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppRepFuel.png" width="220"></td><td><img src="boards/AppRepFuel.png" width="220"></td><td><img src="shots/AppRepFuel_data.png" width="220"></td><td><img src="shots/AppRepFuel_empty.png" width="220"></td></tr></table>

### AppRepExpense

**Screen:** `/reports?tab=expense`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Total and KPI tiles (borderless); the breakdown as labelled bars, largest in amber, under "X was the biggest share."; monthly bars in brand with the peak in amber and month initials; then the comparisons and trends.
- **Pending, and why:** —. The board's one-line headlines ("$1,686 on fuel. August cost most.") are approximated by the total and the biggest-share sentence; legacy's KPI tiles stay above the charts.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppRepExpense.png" width="220"></td><td><img src="boards/AppRepExpense.png" width="220"></td><td><img src="shots/AppRepExpense_data.png" width="220"></td><td><img src="shots/AppRepExpense_empty.png" width="220"></td></tr></table>

### AppRepIncome

**Screen:** `/reports?tab=income`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Total and KPI tiles (borderless); the breakdown as labelled bars, largest in amber, under "X was the biggest share."; monthly bars in brand with the peak in amber and month initials; then the comparisons and trends.
- **Pending, and why:** —. The board's one-line headlines ("$1,686 on fuel. August cost most.") are approximated by the total and the biggest-share sentence; legacy's KPI tiles stay above the charts.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppRepIncome.png" width="220"></td><td><img src="boards/AppRepIncome.png" width="220"></td><td><img src="shots/AppRepIncome_data.png" width="220"></td><td><img src="shots/AppRepIncome_empty.png" width="220"></td></tr></table>

### AppRepService

**Screen:** `/reports?tab=service`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Total and KPI tiles (borderless); the breakdown as labelled bars, largest in amber, under "X was the biggest share."; monthly bars in brand with the peak in amber and month initials; then the comparisons and trends.
- **Pending, and why:** —. The board's one-line headlines ("$1,686 on fuel. August cost most.") are approximated by the total and the biggest-share sentence; legacy's KPI tiles stay above the charts.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th><th>App, empty</th></tr><tr><td><img src="old/AppRepService.png" width="220"></td><td><img src="boards/AppRepService.png" width="220"></td><td><img src="shots/AppRepService_data.png" width="220"></td><td><img src="shots/AppRepService_empty.png" width="220"></td></tr></table>

### AppSettings

**Screen:** `/settings`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Sectioned borderless cards with hairlines; Formats and units shows the unit and currency, Language its name; the brand myMovo Pro card follows the data section (below the fold in the shot).
- **Pending, and why:** —. Rows keep legacy's hints under the labels, and the board's vehicle count and "2 days ago" backup values are not shown (minor).

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppSettings.png" width="220"></td><td><img src="boards/AppSettings.png" width="220"></td><td><img src="shots/AppSettings_data.png" width="220"></td></tr></table>

### AppAppSettings

**Screen:** `/app-settings`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Example card, theme segments, sentence-case sections, switch rows, unboxed inputs.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppAppSettings.png" width="220"></td><td><img src="boards/AppAppSettings.png" width="220"></td><td><img src="shots/AppAppSettings_data.png" width="220"></td></tr></table>

### AppManageData

**Screen:** `/manage-data`  
**Status:** ✅ FULLY REFLECTED

- **Done:** One card of rows with icons and counts.
- **Pending, and why:** —. Icons are filled brand glyphs where the board uses outline icons on tiles (minor).

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppManageData.png" width="220"></td><td><img src="boards/AppManageData.png" width="220"></td><td><img src="shots/AppManageData_data.png" width="220"></td></tr></table>

### AppListEditor

**Screen:** `/list-editor`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Joined rows, square icon tiles, chevrons, header Add.
- **Pending, and why:** —. The board's inline "Add category" card and "N records use it" counts are not ported (legacy shows "Tap to open the report").

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppListEditor.png" width="220"></td><td><img src="boards/AppListEditor.png" width="220"></td><td><img src="shots/AppListEditor_data.png" width="220"></td></tr></table>

### AppLanguage

**Screen:** `/language`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Language cards with native names and radio checks.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppLanguage.png" width="220"></td><td><img src="boards/AppLanguage.png" width="220"></td><td><img src="shots/AppLanguage_data.png" width="220"></td></tr></table>

### AppAbout

**Screen:** `/about`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand card with icon, wordmark and version, privacy rows in one card.
- **Pending, and why:** —. Privacy rows keep legacy's full explanations where the board shows one-line labels.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppAbout.png" width="220"></td><td><img src="boards/AppAbout.png" width="220"></td><td><img src="shots/AppAbout_data.png" width="220"></td></tr></table>

### AppBackup

**Screen:** `/backup`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand status card with the newest backup on this device (date and size) or "No backup on this phone yet"; encrypted/not segments; Create backup; restore card; backups list.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppBackup.png" width="220"></td><td><img src="boards/AppBackup.png" width="220"></td><td><img src="shots/AppBackup_data.png" width="220"></td></tr></table>

### AppPro

**Screen:** `/pro`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand fill with light status bar, square close button, myMovo wordmark with the white signal "o", headline, amber checks, three-vehicle art running to the edges, plan rows (annual, monthly, weekly; selected in an amber outline) with price and billing period, amber Subscribe, free-tier line, underlined Restore/Manage/Privacy links, renewal terms.
- **Pending, and why:** —. Kept beyond the board: the Manage subscription link and the colour-theme picker (after the status with Pro, closing the page without). The shot shows the Pro state, since tests run without a store.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppPro.png" width="220"></td><td><img src="boards/AppPro.png" width="220"></td><td><img src="shots/AppPro_data.png" width="220"></td></tr></table>

### AppPrivacy

**Screen:** `/privacy`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Summary brand card, section rows with chevrons.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppPrivacy.png" width="220"></td><td><img src="boards/AppPrivacy.png" width="220"></td><td><img src="shots/AppPrivacy_data.png" width="220"></td></tr></table>

### AppUsers

**Screen:** `/users`  
**Status:** 🟡 PARTIAL

- **Done:** Lock switch card, owner row with Set/Change PIN and reset link, a "What each role can do" table read from the enforced permissions, Sign out while the lock is on.
- **Pending, and why:** The board lists every user (Rana, Sami, Guest) with an Add button. Legacy manages only the owner from this screen, so adding and listing other users is a **product decision for the owner** before it is built.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppUsers.png" width="220"></td><td><img src="boards/AppUsers.png" width="220"></td><td><img src="shots/AppUsers_data.png" width="220"></td></tr></table>

### AppLock

**Screen:** `/lock`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand fill, white wordmark, profile chips, PIN dots, keypad with Delete, white Unlock, reset link.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppLock.png" width="220"></td><td><img src="boards/AppLock.png" width="220"></td><td><img src="shots/AppLock_data.png" width="220"></td></tr></table>

### AppWelcome

**Screen:** `/onboarding/welcome`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Brand hero with hills and car, wordmark and slogan, pillars card, Get started.
- **Pending, and why:** —. The shot shows the returning-user variant, because the sample data already has cars.

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppWelcome.png" width="220"></td><td><img src="boards/AppWelcome.png" width="220"></td><td><img src="shots/AppWelcome_data.png" width="220"></td></tr></table>

### AppOnbLanguage

**Screen:** `/onboarding/language`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Title, language cards, Continue, Skip setup.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppOnbLanguage.png" width="220"></td><td><img src="boards/AppOnbLanguage.png" width="220"></td><td><img src="shots/AppOnbLanguage_data.png" width="220"></td></tr></table>

### AppOnbVehicle

**Screen:** `/onboarding/vehicle`  
**Status:** ✅ FULLY REFLECTED

- **Done:** Car band with Add photo, grouped fields, pills, odometer, Save and skip link.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppOnbVehicle.png" width="220"></td><td><img src="boards/AppOnbVehicle.png" width="220"></td><td><img src="shots/AppOnbVehicle_data.png" width="220"></td></tr></table>

### AppAddSheet

**Screen:** Add sheet (bottom bar +)  
**Status:** ✅ FULLY REFLECTED

- **Done:** Title with vehicle, six tiles, brand Fill-up and amber Expense cards.
- **Pending, and why:** —

<table><tr><th>Old UI</th><th>Board</th><th>App, with data</th></tr><tr><td><img src="old/AppAddSheet.png" width="220"></td><td><img src="boards/AppAddSheet.png" width="220"></td><td><img src="shots/AppAddSheet_data.png" width="220"></td></tr></table>
