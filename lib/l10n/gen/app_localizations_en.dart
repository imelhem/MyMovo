// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aboutFooter =>
      'myMovo works offline. Export a backup at any time to keep your own copy of your data.';

  @override
  String get aboutHighlightsLocalBody =>
      'Vehicles, fuel, expenses, service records, reminders and photos are written to the private storage of the app on this device.';

  @override
  String get aboutHighlightsLocalTitle => 'Stored only on your device';

  @override
  String get aboutHighlightsNoAccountsBody =>
      'No e-mail address, phone number or password is needed, so there is no personal profile that could be exposed.';

  @override
  String get aboutHighlightsNoAccountsTitle => 'No account, no sign-up';

  @override
  String get aboutHighlightsNoCollectionBody =>
      'The developer does not receive your database, photos or backup files. Google AdMob processes advertising-related device, network and interaction data as described under Advertising and privacy.';

  @override
  String get aboutHighlightsNoCollectionTitle =>
      'The developer collects nothing';

  @override
  String get aboutHighlightsNoTrackingBody =>
      'The Android app uses Google AdMob to show non-personalized ads. Google may process IP addresses, device or advertising identifiers, ad interactions and diagnostics to deliver ads, measure performance and prevent fraud, according to your privacy choices. Vehicle records, plates, routes, photos and backup files are not supplied to AdMob. Consent is requested where required before ads are initialized. You can reopen Ad privacy choices in Settings when available. Google privacy policy: https://policies.google.com/privacy';

  @override
  String get aboutHighlightsNoTrackingTitle => 'Advertising and privacy';

  @override
  String get aboutHighlightsIntro =>
      'Your vehicle records stay on this device. Android advertising uses Google services separately; your vehicle records are not sent to AdMob.';

  @override
  String get aboutPolicyEffectiveDate => 'Effective date: 6 November 2026';

  @override
  String get aboutPolicyIntro =>
      'This policy describes local vehicle data and the Google AdMob advertising service used by the Android app.';

  @override
  String get aboutPolicySectionsAccessBody =>
      'Only what you give it, and only when you act: local storage to save your records; the notification system, so the reminders you set up can appear; the camera or photo library when you add a photo; and the clipboard when you use the share action on a report, which copies the report text you asked to share. No permission is required to use the core features of the app.';

  @override
  String get aboutPolicySectionsAccessTitle => 'What the app can access';

  @override
  String get aboutPolicySectionsBackupsBody =>
      'An export is a single encrypted file that you choose where to save, in your device\'s files or in your browser\'s downloads. You can protect it with a password: the file is encrypted with AES-256-GCM and the key is derived from your password with PBKDF2-HMAC-SHA256 using 600,000 iterations. The developer has no copy of it, cannot open it and cannot recover a password you forget.';

  @override
  String get aboutPolicySectionsBackupsTitle => 'Backups and exports';

  @override
  String get aboutPolicySectionsChangesBody =>
      'If a future version changes how data is handled, this text is updated together with the app and the effective date above changes. A version that started transmitting your data would be a different product, and would not be shipped quietly as a small update.';

  @override
  String get aboutPolicySectionsChangesTitle => 'Changes to this policy';

  @override
  String get aboutPolicySectionsChildrenBody =>
      'myMovo is a general-purpose vehicle log and does not knowingly collect personal data from anyone, including children, because it does not collect personal data at all.';

  @override
  String get aboutPolicySectionsChildrenTitle => 'Children';

  @override
  String get aboutPolicySectionsCollectionBody =>
      'The developer does not receive your database, photos or backup files. Google AdMob processes advertising-related device, network and interaction data as described under Advertising and privacy.';

  @override
  String get aboutPolicySectionsCollectionTitle =>
      'What the developer collects';

  @override
  String get aboutPolicySectionsDeletionBody =>
      'You can delete any record, list, checklist or vehicle from inside the app. Uninstalling the app removes its private storage. In a browser, clearing site data removes everything the app has stored. Exported backup files are ordinary files, so delete them from your device or downloads folder whenever you want.';

  @override
  String get aboutPolicySectionsDeletionTitle => 'Deleting your data';

  @override
  String get aboutPolicySectionsMultiDeviceBody =>
      'Because there is no account and no server, data does not sync automatically between devices or browsers. To move your data, export a backup on one device and restore it on the other. Keep the password safe: without it the file cannot be opened by anyone, including you.';

  @override
  String get aboutPolicySectionsMultiDeviceTitle => 'Devices and transfers';

  @override
  String get aboutPolicySectionsNoTrackingBody =>
      'The Android app uses Google AdMob to show non-personalized ads. Google may process IP addresses, device or advertising identifiers, ad interactions and diagnostics to deliver ads, measure performance and prevent fraud, according to your privacy choices. Vehicle records, plates, routes, photos and backup files are not supplied to AdMob. Consent is requested where required before ads are initialized. You can reopen Ad privacy choices in Settings when available. Google privacy policy: https://policies.google.com/privacy';

  @override
  String get aboutPolicySectionsNoTrackingTitle => 'Advertising and privacy';

  @override
  String get aboutPolicySectionsNotificationsBody =>
      'Reminders are stored in your local database, and notifications are scheduled on your device by the operating system. Notification text comes from the reminders you created. Nothing is sent to a server, and switching notifications off in your device settings does not affect the rest of the app.';

  @override
  String get aboutPolicySectionsNotificationsTitle =>
      'Reminders and notifications';

  @override
  String get aboutPolicySectionsPermissionsBody =>
      'Notification permission is optional and is requested so reminders can appear. Camera and photo access are requested only when you add a photo. You can revoke any permission in your device settings at any time; the app keeps working, with only the affected feature disabled.';

  @override
  String get aboutPolicySectionsPermissionsTitle => 'Permissions';

  @override
  String get aboutPolicySectionsPhotosBody =>
      'Photos you attach are read from your device, stored in the app\'s private storage and referenced from your records. They are never uploaded. Deleting the record or uninstalling the app removes them.';

  @override
  String get aboutPolicySectionsPhotosTitle => 'Photos and attachments';

  @override
  String get aboutPolicySectionsPurchasesBody =>
      'Google Play processes subscriptions. RevenueCat validates purchases and receives an anonymous app user identifier, purchase history, subscription status and technical device information. Your vehicle records, photos, app-lock PIN and backup contents are not sent to RevenueCat. Purchases can be restored with the same Google Play account. Manage or cancel your subscription in Google Play.';

  @override
  String get aboutPolicySectionsPurchasesTitle => 'Pro purchases';

  @override
  String get aboutPolicySectionsSummaryBody =>
      'Vehicle records, fuel logs, expenses, income, service records, readings, routes, reminders, checklists, photos and documents are stored locally. The app has no backend for these records. The Android app can display Google AdMob ads, which use an internet connection and process advertising-related data separately.';

  @override
  String get aboutPolicySectionsSummaryTitle => 'Summary';

  @override
  String get aboutPolicySectionsWhereBody =>
      'Records are kept in a local SQLite database called vehico.db inside the app\'s private storage. Your language choice and app preferences are kept in the device\'s local key–value storage (AsyncStorage on mobile, browser local storage on the web). Vehicle photos and exported backup files are written to the app\'s private documents folder; on the web, backup files are kept in the browser\'s IndexedDB. Because storage is local, opening the web version in a different browser or profile starts with an empty app.';

  @override
  String get aboutPolicySectionsWhereTitle => 'Where your data is stored';

  @override
  String get aboutPolicyTitle => 'Privacy policy';

  @override
  String get aboutRowsPrivacyPolicy => 'Privacy policy';

  @override
  String get aboutRowsPrivacyPolicyHint =>
      'Read what is stored, where, and what is never collected';

  @override
  String get aboutSectionsPrivacy => 'Your privacy';

  @override
  String get aboutTagline =>
      'Track fuel, expenses and maintenance for your cars.';

  @override
  String get aboutTitle => 'About myMovo';

  @override
  String get authAccount => 'Account';

  @override
  String get authContinueAsGuest => 'Continue as guest';

  @override
  String get authEmail => 'Email';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authLogin => 'Log in';

  @override
  String get authLogout => 'Log out';

  @override
  String get authPassword => 'Password';

  @override
  String get authProfile => 'Profile';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authSignUp => 'Sign up';

  @override
  String get authWelcome => 'Welcome';

  @override
  String get backupErrorsCorruptFile =>
      'This file is damaged or is not a myMovo backup.';

  @override
  String get backupErrorsDecryptFailed =>
      'Wrong password, or the file has been changed since it was created.';

  @override
  String get backupErrorsDeleteFailed =>
      'Could not delete the backup file. Please try again.';

  @override
  String get backupErrorsEmptyPassword =>
      'Enter a password to encrypt the backup.';

  @override
  String get backupErrorsFileMissing => 'That file no longer exists.';

  @override
  String get backupErrorsInvalidSchema =>
      'This backup does not contain readable data.';

  @override
  String get backupErrorsPasswordRequired =>
      'This backup is encrypted. Enter its password to restore it.';

  @override
  String get backupErrorsRestoreFailed =>
      'The restore failed and was rolled back. Nothing was changed.';

  @override
  String get backupErrorsShareUnavailable =>
      'Sharing is not available on this device. The backup is in the app\'s backup folder.';

  @override
  String get backupErrorsUnknown => 'Something went wrong.';

  @override
  String get backupErrorsUnsupportedVersion =>
      'This backup comes from a newer version of myMovo. Update the app before restoring it.';

  @override
  String get backupErrorsValidationFailed =>
      'This backup failed its safety checks, so nothing was changed.';

  @override
  String get backupErrorsWeakIterations =>
      'This backup is protected with an older, weaker password method, so it cannot be opened by this version of the app.';

  @override
  String get backupExportAction => 'Create backup';

  @override
  String get backupExportEncrypted => 'Encrypted';

  @override
  String get backupExportEncryptedHint =>
      'AES-256 with a password. You will need that password to restore this file.';

  @override
  String get backupExportPlain => 'Not encrypted';

  @override
  String get backupExportPlainHint =>
      'Anyone with this file can read its contents. Keep it somewhere private.';

  @override
  String get backupExportShareTitle => 'Share backup';

  @override
  String get backupExportTitle => 'Export';

  @override
  String get backupImportAction => 'Choose a file';

  @override
  String backupImportAppVersion(Object version) {
    return 'App $version';
  }

  @override
  String backupImportChooseMode(Object name) {
    return 'Choose how to restore $name.';
  }

  @override
  String get backupImportConfirm => 'Restore this file';

  @override
  String get backupImportConfirmMode => 'Confirm restore mode';

  @override
  String get backupImportContinue => 'Continue';

  @override
  String get backupImportDiscard => 'Choose a different file';

  @override
  String get backupImportEncryptedHint =>
      'This backup is encrypted. Enter its password to restore it.';

  @override
  String get backupImportFinalConfirm => 'Final confirmation';

  @override
  String get backupImportMerge => 'Merge';

  @override
  String get backupImportMergeConfirm =>
      'Merge adds missing records and keeps your current data. A safety backup is created first.';

  @override
  String get backupImportMergeHint =>
      'Keep what is here and add anything missing.';

  @override
  String get backupImportReplace => 'Replace';

  @override
  String get backupImportReplaceConfirm =>
      'Replace clears your current app data and restores this file. A safety backup is created first.';

  @override
  String get backupImportReplaceHint =>
      'Delete everything here and use the file instead.';

  @override
  String get backupImportReplaceWarning =>
      'Replace erases all current data. A safety backup is taken first.';

  @override
  String get backupImportTitle => 'Restore';

  @override
  String get backupPasswordImportLabel =>
      'Backup password, if the file is encrypted';

  @override
  String get backupPasswordImportPlaceholder =>
      'Password (leave empty if not encrypted)';

  @override
  String get backupPasswordLabel => 'Backup password';

  @override
  String get backupPasswordPlaceholder => 'Enter a password';

  @override
  String get backupPasswordTitle => 'Password required';

  @override
  String backupSavedDeleteFile(Object name) {
    return 'Delete $name';
  }

  @override
  String backupSavedDeleteMessage(Object name) {
    return 'Delete $name from this device? Your current app data will not be changed.';
  }

  @override
  String get backupSavedDeleteTitle => 'Delete backup file?';

  @override
  String backupSavedRestoreFile(Object name) {
    return 'Restore $name';
  }

  @override
  String get backupSavedTitle => 'Backups on this device';

  @override
  String backupStatusExported(Object size) {
    return 'Backup created ($size).';
  }

  @override
  String backupStatusExportedSaved(Object size, Object name) {
    return 'Backup created ($size) and saved as $name.';
  }

  @override
  String get backupStatusExporting => 'Creating backup…';

  @override
  String backupStatusImported(Object inserted, Object skipped) {
    return 'Restore complete: $inserted added, $skipped already present.';
  }

  @override
  String get backupStatusImporting => 'Restoring… this can take a moment.';

  @override
  String get backupStatusInspecting => 'Reading backup…';

  @override
  String backupStatusMoreWarnings(int count) {
    return '…and $count more notes.';
  }

  @override
  String get backupStatusPasswordRequired =>
      'This backup is encrypted. Enter its password, then tap Restore.';

  @override
  String get backupStatusRestartRequired =>
      'The data was restored. Close and reopen the app to refresh all settings.';

  @override
  String get backupSubtitle =>
      'Save everything in one file you can move between devices. Encrypted backups are protected with your password.';

  @override
  String get backupTitle => 'Backup and restore';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonAddLog => 'Add log';

  @override
  String get commonAddRecordChecklist => 'Check list';

  @override
  String get commonAddRecordCloseMenu => 'Close menu';

  @override
  String commonAddRecordComingSoon(Object label) {
    return '$label, coming soon';
  }

  @override
  String get commonAddRecordDismiss => 'Dismiss';

  @override
  String get commonAddRecordExpense => 'Expense';

  @override
  String get commonAddRecordFuel => 'Fuel';

  @override
  String get commonAddRecordIncome => 'Income';

  @override
  String get commonAddRecordLocalNote => 'Stored locally on your device';

  @override
  String get commonAddRecordMenuChecklistCategory => 'Safety';

  @override
  String get commonAddRecordMenuChecklistDescription =>
      'Pre-trip safety & vehicle inspection';

  @override
  String get commonAddRecordMenuChecklistLabel => 'Checklist Run';

  @override
  String get commonAddRecordMenuExpenseCategory => 'Cost';

  @override
  String get commonAddRecordMenuExpenseDescription =>
      'Tolls, parking, fees & supplies';

  @override
  String get commonAddRecordMenuExpenseLabel => 'Expense Log';

  @override
  String get commonAddRecordMenuFuelCategory => 'Energy';

  @override
  String get commonAddRecordMenuFuelDescription =>
      'Refuel or EV charging session';

  @override
  String get commonAddRecordMenuFuelLabel => 'Fuel / Charging';

  @override
  String get commonAddRecordMenuIncomeCategory => 'Revenue';

  @override
  String get commonAddRecordMenuIncomeDescription =>
      'Trip payout, contract or earnings';

  @override
  String get commonAddRecordMenuIncomeLabel => 'Income Record';

  @override
  String get commonAddRecordMenuReadingCategory => 'Mileage';

  @override
  String get commonAddRecordMenuReadingDescription =>
      'Explicit mileage/hour meter';

  @override
  String get commonAddRecordMenuReadingLabel => 'Meter Reading';

  @override
  String get commonAddRecordMenuReminderCategory => 'Alert';

  @override
  String get commonAddRecordMenuReminderDescription =>
      'Time or odometer triggered alert';

  @override
  String get commonAddRecordMenuReminderLabel => 'Reminder';

  @override
  String get commonAddRecordMenuRouteCategory => 'Dispatch';

  @override
  String get commonAddRecordMenuRouteDescription =>
      'Passenger trip or cargo freight';

  @override
  String get commonAddRecordMenuRouteLabel => 'Route / Trip';

  @override
  String get commonAddRecordMenuServiceCategory => 'Repair';

  @override
  String get commonAddRecordMenuServiceDescription =>
      'Preventive & corrective repair';

  @override
  String get commonAddRecordMenuServiceLabel => 'Service / Maintenance';

  @override
  String get commonAddRecordMenuTitle => 'Add Operational Record';

  @override
  String get commonAddRecordReading => 'Reading';

  @override
  String get commonAddRecordReminder => 'Reminder';

  @override
  String get commonAddRecordRoute => 'Route';

  @override
  String get commonAddRecordService => 'Service';

  @override
  String get commonAddRecordSoon => 'Soon';

  @override
  String get commonAddRecordSubtitle => 'Choose what to log';

  @override
  String get commonAddRecordTitle => 'Add record';

  @override
  String get commonAppName => 'myMovo';

  @override
  String get commonAppSlogan => 'MOVE SMARTER. MANAGE EASIER.';

  @override
  String get commonAttachmentsAdd => 'Add attachment';

  @override
  String get commonAttachmentsCancel => 'Cancel';

  @override
  String get commonAttachmentsChooseFromLibrary => 'Choose from library';

  @override
  String get commonAttachmentsDownload => 'Download';

  @override
  String get commonAttachmentsDownloaded => 'Attachment saved.';

  @override
  String get commonAttachmentsExportFailed =>
      'Could not open this attachment. Check that the file is still available and try again.';

  @override
  String get commonAttachmentsNone => 'Attachments';

  @override
  String get commonAttachmentsPreview => 'View attachment';

  @override
  String get commonAttachmentsRemove => 'Remove attachment';

  @override
  String get commonAttachmentsSaveWithFiles =>
      'Choose Save to Files in the share sheet to save a copy.';

  @override
  String get commonAttachmentsShare => 'Share';

  @override
  String get commonAttachmentsShareUnavailable =>
      'File sharing is not supported here. Use Download instead.';

  @override
  String get commonAttachmentsShared => 'Sharing options opened.';

  @override
  String get commonAttachmentsTakePhoto => 'Take photo';

  @override
  String commonAttachmentsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Attachments ($count)',
      one: 'Attachment ($count)',
    );
    return '$_temp0';
  }

  @override
  String get commonAttachmentsUnavailable => 'Preview unavailable';

  @override
  String get commonBack => 'Back';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonClearSelection => 'Clear selection';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDatabaseBusy =>
      'Another tab or window already has the database open. Close the other one, then reload.';

  @override
  String get commonDatabaseError =>
      'The local database could not be opened. Reload to try again.';

  @override
  String get commonDatabaseNativeError =>
      'Could not open the local database. Please close the app completely and reopen it.';

  @override
  String get commonDatabaseReload => 'Reload';

  @override
  String get commonDatabaseTitle => 'Database unavailable';

  @override
  String get commonDateTimeDate => 'Date';

  @override
  String get commonDateTimeDone => 'Done';

  @override
  String get commonDateTimeDueDate => 'Due date';

  @override
  String get commonDateTimeEndDate => 'End date';

  @override
  String get commonDateTimeEndTime => 'End time';

  @override
  String get commonDateTimeHours => 'Hours';

  @override
  String get commonDateTimeMinutes => 'Minutes';

  @override
  String get commonDateTimeNext => 'Next';

  @override
  String get commonDateTimeNow => 'Now';

  @override
  String get commonDateTimePickTime => 'Pick a time';

  @override
  String get commonDateTimePrev => 'Prev';

  @override
  String get commonDateTimeSelectDate => 'Select date';

  @override
  String get commonDateTimeSelectTime => 'Select time';

  @override
  String get commonDateTimeStartDate => 'Start date';

  @override
  String get commonDateTimeStartTime => 'Start time';

  @override
  String get commonDateTimeTime => 'Time';

  @override
  String commonDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      many: '$count days',
      few: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonDialogCancel => 'Cancel';

  @override
  String get commonDialogComingSoonMessage => 'This is not available yet.';

  @override
  String commonDialogComingSoonTitle(Object label) {
    return '$label';
  }

  @override
  String get commonDialogDelete => 'Delete';

  @override
  String commonDialogDeleteChecklistMessage(Object name) {
    return 'Delete \"$name\" and its items? Saved runs keep their own copy.';
  }

  @override
  String get commonDialogDeleteChecklistTitle => 'Delete checklist';

  @override
  String commonDialogDeleteEntryMessage(Object name, Object list) {
    return 'Delete \"$name\" from the $list list? Existing records keep their value.';
  }

  @override
  String get commonDialogDeleteEntryTitle => 'Delete';

  @override
  String commonDialogDeleteRecordMessage(Object type) {
    return 'Delete this $type? This cannot be undone.';
  }

  @override
  String get commonDialogDeleteRecordTitle => 'Delete record';

  @override
  String commonDialogDeleteReminderMessage(Object title) {
    return 'Delete \"$title\"? This cannot be undone.';
  }

  @override
  String get commonDialogDeleteReminderTitle => 'Delete reminder';

  @override
  String get commonDialogNotAvailable => 'This is not available yet.';

  @override
  String get commonDialogPermissionRequired => 'Permission required';

  @override
  String get commonDialogRemove => 'Remove';

  @override
  String get commonDone => 'Done';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonEmptyNoActivityDescription =>
      'Log your first fill-up to see it here.';

  @override
  String get commonEmptyNoActivityTitle => 'No activity yet';

  @override
  String commonExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count expenses',
      many: '$count expenses',
      few: '$count expenses',
      one: '$count expense',
    );
    return '$_temp0';
  }

  @override
  String get commonListSelectAddNew => 'Add new…';

  @override
  String commonListSelectAddNewFor(Object label) {
    return 'Add new $label';
  }

  @override
  String get commonListSelectAddNewType => 'Add a new type…';

  @override
  String get commonListSelectClearSelection => 'Clear selection';

  @override
  String commonListSelectDecrease(Object label) {
    return 'Decrease $label';
  }

  @override
  String get commonListSelectDone => 'Done';

  @override
  String get commonListSelectDuplicateWarning =>
      'Already exists — selecting existing';

  @override
  String get commonListSelectExistingHint =>
      'Already available — Enter or ✓ selects this item.';

  @override
  String commonListSelectIncrease(Object label) {
    return 'Increase $label';
  }

  @override
  String get commonListSelectNoMatches => 'No matches';

  @override
  String get commonListSelectSaveFailed =>
      'Could not save this item. Please try again.';

  @override
  String get commonListSelectSearchOrAdd => 'Search or add an item…';

  @override
  String commonListSelectSearchOrAddFor(Object label) {
    return 'Search or add $label';
  }

  @override
  String get commonListSelectSearchOrAddHint =>
      'Type to filter. Press Enter or + to add a new item.';

  @override
  String get commonListSelectSearchPlaceholder => 'Search…';

  @override
  String get commonListSelectSelect => 'Select';

  @override
  String commonListSelectSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '$count selected',
    );
    return '$_temp0';
  }

  @override
  String get commonListSelectTapToSelect => 'Tap to select one or more';

  @override
  String commonListSelectUseExisting(Object name) {
    return 'Use existing $name';
  }

  @override
  String get commonListSeparator => ', ';

  @override
  String get commonLoadFailed => 'Could not load the data. Please try again.';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonLogValidationChecking => 'Checking this vehicle’s history…';

  @override
  String get commonLogValidationDescription =>
      'Review the flagged values. Unusual entries can be saved after confirmation. Invalid numbers must be corrected.';

  @override
  String get commonLogValidationFieldsAmount => 'Total amount';

  @override
  String get commonLogValidationFieldsCapacity => 'Battery capacity';

  @override
  String get commonLogValidationFieldsDate => 'Date';

  @override
  String get commonLogValidationFieldsDistance => 'Trip distance';

  @override
  String get commonLogValidationFieldsDriverPay => 'Driver payment';

  @override
  String get commonLogValidationFieldsFreightValue => 'Freight value';

  @override
  String get commonLogValidationFieldsIncome => 'Trip income';

  @override
  String get commonLogValidationFieldsInterval => 'Repeat interval';

  @override
  String get commonLogValidationFieldsOdometer => 'Meter reading';

  @override
  String get commonLogValidationFieldsQuantity => 'Fuel / energy quantity';

  @override
  String get commonLogValidationFieldsRecord => 'Entry';

  @override
  String get commonLogValidationFieldsRepeatCount => 'Repeat count';

  @override
  String get commonLogValidationFieldsStartOdometer => 'Starting meter reading';

  @override
  String get commonLogValidationFieldsUnitPrice => 'Price per unit';

  @override
  String get commonLogValidationFieldsVolume => 'Cargo volume';

  @override
  String get commonLogValidationFieldsWeight => 'Cargo weight';

  @override
  String get commonLogValidationFixTitle => 'Correct this entry';

  @override
  String commonLogValidationIssuesCapacity(Object value, Object capacity) {
    return 'Entered energy: $value kWh, above the stated battery capacity of $capacity kWh.';
  }

  @override
  String get commonLogValidationIssuesCheckFailed =>
      'History could not be checked. Please review and try saving again.';

  @override
  String get commonLogValidationIssuesDuplicate =>
      'A similar entry already exists for this vehicle, type, date, amount and meter reading. Check that this is not a duplicate.';

  @override
  String get commonLogValidationIssuesEndBeforeStart =>
      'The ending meter reading must be greater than the starting reading.';

  @override
  String get commonLogValidationIssuesFutureDate =>
      'This log is dated in the future.';

  @override
  String get commonLogValidationIssuesInvalidNumber =>
      'Enter a finite, non-negative number. Quantity, price per unit and capacity must be greater than zero.';

  @override
  String commonLogValidationIssuesLargeMileage(Object limit) {
    return 'The meter increased by more than $limit units per day. Check for an extra digit or incorrect date.';
  }

  @override
  String get commonLogValidationIssuesOdometerOrder =>
      'This reading conflicts with a record before or after it. Check the date and meter reading.';

  @override
  String commonLogValidationIssuesTripSpeed(Object limit) {
    return 'Distance and duration imply a speed above $limit distance units per hour. Check the readings and times.';
  }

  @override
  String commonLogValidationIssuesUnusualValue(
    Object value,
    Object usual,
    int count,
  ) {
    return 'Entered: $value. Usual median: $usual from $count comparable entries. This is outside half to twice the usual value.';
  }

  @override
  String get commonLogValidationIssuesZeroCost =>
      'Total cost is <bold>ZERO</bold>. Save anyway or cancel to enter costs.';

  @override
  String get commonLogValidationReview => 'Review entry';

  @override
  String get commonLogValidationSaveAnyway => 'Save anyway';

  @override
  String get commonLogValidationTitle => 'Check before saving';

  @override
  String get commonMeterHourMeter => 'Hour meter';

  @override
  String commonMeterHoursSinceLast(Object value) {
    return '$value since last reading';
  }

  @override
  String commonMeterLabelWithUnit(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String commonMeterLabelWithUnitHours(Object unit) {
    return 'Hour meter ($unit)';
  }

  @override
  String get commonMeterLogHours => 'Log hours';

  @override
  String get commonMeterOdometer => 'Odometer';

  @override
  String get commonNext => 'Next';

  @override
  String get commonNow => 'Now';

  @override
  String get commonOnboardingFeaturesChecklistsDescription =>
      'Pre-trip and post-trip checklists you can run anytime.';

  @override
  String get commonOnboardingFeaturesChecklistsTitle => 'Checklists';

  @override
  String get commonOnboardingFeaturesExpensesDescription =>
      'Log repairs, insurance, parking, and other vehicle costs.';

  @override
  String get commonOnboardingFeaturesExpensesTitle => 'Expenses';

  @override
  String get commonOnboardingFeaturesFinish => 'Finish & add vehicle';

  @override
  String get commonOnboardingFeaturesFleetDescription =>
      'Track an entire fleet from one place.';

  @override
  String get commonOnboardingFeaturesFleetTitle => 'Multiple vehicles';

  @override
  String get commonOnboardingFeaturesFuelDescription =>
      'Record fill-ups, cost, and odometer to track fuel efficiency over time.';

  @override
  String get commonOnboardingFeaturesFuelTitle => 'Fuel logs';

  @override
  String get commonOnboardingFeaturesMaintenanceDescription =>
      'Set service schedules and get reminded before they\'re due.';

  @override
  String get commonOnboardingFeaturesMaintenanceTitle => 'Maintenance';

  @override
  String commonOnboardingFeaturesProgress(Object step, Object total) {
    return 'Step $step of $total';
  }

  @override
  String get commonOnboardingFeaturesReportsDescription =>
      'Spend, efficiency, and usage trends for each vehicle.';

  @override
  String get commonOnboardingFeaturesReportsTitle => 'Reports';

  @override
  String get commonOnboardingFeaturesSkip => 'Skip tour';

  @override
  String get commonOnboardingFeaturesSkipHint =>
      'Skip the feature tour and go straight to vehicle setup.';

  @override
  String get commonOnboardingLanguageContinue => 'Continue';

  @override
  String get commonOnboardingLanguageSkip => 'Skip setup';

  @override
  String get commonOnboardingLanguageSkipHint =>
      'Go straight into the app. You can add a vehicle later.';

  @override
  String get commonOnboardingLanguageSubtitle =>
      'The app and layout direction follow your choice.';

  @override
  String get commonOnboardingLanguageTitle => 'Choose your language';

  @override
  String get commonOnboardingVehicleCreate => 'Save & Go';

  @override
  String commonOnboardingVehicleOdometer(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get commonOnboardingVehicleSkip => 'Skip — add your first car later';

  @override
  String get commonOnboardingVehicleSkipHint =>
      'Continue without a vehicle. You can add one later from the garage.';

  @override
  String get commonOnboardingVehicleSubtitle =>
      'Start by adding the vehicle you want to track.';

  @override
  String get commonOnboardingVehicleTitle => 'Add your first vehicle';

  @override
  String get commonOnboardingWelcomeAddAnotherCar => 'Add another car';

  @override
  String get commonOnboardingWelcomeContinue => 'Continue';

  @override
  String get commonOnboardingWelcomeFinishAndEnterApp => 'Finish & enter app';

  @override
  String get commonOnboardingWelcomeIntro =>
      'Track your vehicles, fuel, expenses and more — everything stays private on your device.';

  @override
  String get commonOnboardingWelcomeNoUploads =>
      'Your vehicle records stay on this device. Android advertising uses Google services separately; your vehicle records are not sent to AdMob.';

  @override
  String get commonOnboardingWelcomePrivacyBody =>
      'All your data stays on your device. We never upload your vehicle records, fuel logs, or photos to any server. Nothing leaves your phone without your explicit permission.';

  @override
  String commonOnboardingWelcomeReturningBody(int count) {
    return 'You already have $count vehicle(s). Add another one, or finish and enter the app.';
  }

  @override
  String get commonOnboardingWelcomeTitle => 'Welcome to myMovo';

  @override
  String get commonPermissionsCameraAccess =>
      'myMovo needs camera access to take a photo for your vehicle.';

  @override
  String get commonPermissionsCouldNotAddPhoto => 'Could not add photo';

  @override
  String get commonPermissionsPhotoAccess =>
      'myMovo needs photo access so you can add photos to your vehicles.';

  @override
  String get commonPermissionsRequired => 'Permission required';

  @override
  String get commonPermissionsTryAnother =>
      'There was a problem adding the photo. Please try another one.';

  @override
  String commonRecordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      many: '$count records',
      few: '$count records',
      one: '$count record',
    );
    return '$_temp0';
  }

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSaveChanges => 'Save changes';

  @override
  String get commonSaveLog => 'Save log';

  @override
  String get commonSaving => 'Saving…';

  @override
  String get commonSearchClearSearch => 'Clear search';

  @override
  String get commonSearchCloseSearch => 'Close search';

  @override
  String get commonSearchNoMatches => 'No matches';

  @override
  String get commonSearchPlaceholder => 'Search records…';

  @override
  String get commonSearchSearchRecords => 'Search records';

  @override
  String commonSearchShowingOf(Object shown, Object total) {
    return 'Showing $shown of $total records';
  }

  @override
  String get commonSearchTryDifferent => 'Try a different search term…';

  @override
  String get commonSoon => 'Soon';

  @override
  String get commonStatusAboveTarget => 'Above target';

  @override
  String get commonStatusBelowTarget => 'Below target';

  @override
  String get commonStatusOnTarget => 'On target';

  @override
  String get commonTabsGarage => 'myMovo';

  @override
  String get commonTabsLogs => 'Logs';

  @override
  String get commonTabsMaintenance => 'Maintenance';

  @override
  String get commonTabsMore => 'More';

  @override
  String get commonTabsReminders => 'Reminders';

  @override
  String get commonTabsReports => 'Reports';

  @override
  String get commonTabsSettings => 'Settings';

  @override
  String get commonTimeRangeAllTime => 'All time';

  @override
  String get commonTimeRangeCurrentMonth => 'Current month';

  @override
  String get commonTimeRangeCurrentYear => 'Current year';

  @override
  String get commonTimeRangeCustomRange => 'Custom range';

  @override
  String get commonTimeRangeDone => 'Done';

  @override
  String get commonTimeRangeEndDate => 'End date';

  @override
  String get commonTimeRangeLabel => 'Time range';

  @override
  String get commonTimeRangeLast3Months => 'Last 3 months';

  @override
  String get commonTimeRangeLast6Months => 'Last 6 months';

  @override
  String get commonTimeRangeLastYear => 'Last year';

  @override
  String get commonTimeRangePreviousMonth => 'Previous month';

  @override
  String get commonTimeRangeStartDate => 'Start date';

  @override
  String get commonTimeRangeThisWeek => 'This week';

  @override
  String get commonTimeRangeToday => 'Today';

  @override
  String commonTypeNameOthers(int count, Object name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name + $count others',
      many: '$name + $count others',
      few: '$name + $count others',
      one: '$name + $count other',
    );
    return '$_temp0';
  }

  @override
  String get commonUnitsGallonImperial => 'Imp gal';

  @override
  String get commonUnitsGallonUs => 'US gal';

  @override
  String get commonUnitsGge => 'GGE';

  @override
  String get commonUnitsHrs => 'hrs';

  @override
  String get commonUnitsKg => 'kg';

  @override
  String get commonUnitsKm => 'km';

  @override
  String get commonUnitsLiter => 'L';

  @override
  String get commonUnitsM3 => 'm³';

  @override
  String get commonUnitsMi => 'mi';

  @override
  String get commonValidationCostGreaterThanZero =>
      'Enter a cost greater than 0.';

  @override
  String get commonValidationCostsMustBeNumbers =>
      'Costs must be valid numbers.';

  @override
  String get commonValidationDiscountTooHigh =>
      'Discount cannot exceed the total cost.';

  @override
  String get commonValidationEndBeforeStart => 'End must not be before start.';

  @override
  String get commonValidationEndOdometerGreater =>
      'End odometer must be greater than start odometer.';

  @override
  String get commonValidationInvalidDate => 'Use format YYYY-MM-DD.';

  @override
  String get commonValidationInvalidDiscount => 'Enter a valid discount.';

  @override
  String get commonValidationInvalidNumber => 'Enter a valid number.';

  @override
  String get commonValidationInvalidOdometer =>
      'Enter a valid odometer reading.';

  @override
  String get commonValidationInvalidTime => 'Use format HH:MM.';

  @override
  String get commonValidationInvalidYear => 'Enter a valid year (e.g. 2020).';

  @override
  String get commonValidationItemPriceRequired =>
      'Enter a price for each item. Enter 0 if it is free.';

  @override
  String get commonValidationRequired => 'This field is required.';

  @override
  String commonValidationSelectAtLeastOne(Object type) {
    return 'Select at least one $type.';
  }

  @override
  String commonVehicleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vehicles',
      many: '$count vehicles',
      few: '$count vehicles',
      one: '$count vehicle',
    );
    return '$_temp0';
  }

  @override
  String get commonView => 'View';

  @override
  String get insuranceFormAddPolicy => 'Add policy';

  @override
  String get insuranceFormAddVehicle => 'Add vehicle';

  @override
  String get insuranceFormClearEndDate => 'Clear end date';

  @override
  String get insuranceFormCoverageAmount => 'Coverage amount';

  @override
  String get insuranceFormDeductible => 'Deductible';

  @override
  String get insuranceFormEdit => 'Edit Policy';

  @override
  String get insuranceFormEndDate => 'End date';

  @override
  String get insuranceFormEndDateOptional =>
      'Optional — leave empty for an open-ended policy';

  @override
  String get insuranceFormNew => 'New Policy';

  @override
  String get insuranceFormNotes => 'Notes';

  @override
  String get insuranceFormNotesPlaceholder => 'Additional notes…';

  @override
  String get insuranceFormPolicyNumber => 'Policy number';

  @override
  String get insuranceFormPolicyNumberPlaceholder => 'e.g. POL-12345';

  @override
  String get insuranceFormPolicyType => 'Policy type';

  @override
  String get insuranceFormPremium => 'Premium';

  @override
  String get insuranceFormPremiumPlaceholder => 'e.g. 450.00';

  @override
  String get insuranceFormProvider => 'Provider';

  @override
  String get insuranceFormProviderPlaceholder => 'e.g. Allianz';

  @override
  String get insuranceFormSaveChanges => 'Save changes';

  @override
  String get insuranceFormSaving => 'Saving…';

  @override
  String get insuranceFormStartDate => 'Start date';

  @override
  String get insuranceFormStatus => 'Status';

  @override
  String get insuranceFormVehicle => 'Vehicle';

  @override
  String get insuranceListActivePolicies => 'Active policies';

  @override
  String get insuranceListAllVehicles => 'All vehicles';

  @override
  String get insuranceListAnnualPremium => 'Annual premium';

  @override
  String insuranceListCancelMessage(Object provider) {
    return 'Cancel \"$provider\"? The policy stays on record as cancelled.';
  }

  @override
  String get insuranceListCancelPolicy => 'Cancel policy';

  @override
  String get insuranceListCancelTitle => 'Cancel policy';

  @override
  String get insuranceListCheapestPremium => 'Cheapest premium';

  @override
  String insuranceListDaysAgo(Object days) {
    return '$days d ago';
  }

  @override
  String insuranceListDaysLeft(Object days) {
    return '$days d left';
  }

  @override
  String insuranceListDeleteMessage(Object provider) {
    return 'Delete \"$provider\"? This cannot be undone.';
  }

  @override
  String get insuranceListDeleteTitle => 'Delete policy';

  @override
  String get insuranceListEmptyHint => 'Tap + to add your first policy.';

  @override
  String get insuranceListEmptyTitle => 'No policies recorded';

  @override
  String get insuranceListEntryHint => 'Policies and renewals';

  @override
  String get insuranceListExpiringSoon => 'Expiring soon';

  @override
  String get insuranceListNoVehiclesHint =>
      'Add a car in the Garage to see its policies.';

  @override
  String get insuranceListNoVehiclesTitle => 'No cars yet';

  @override
  String get insuranceListOpenEnded => 'No expiry';

  @override
  String get insuranceStatusActive => 'Active';

  @override
  String get insuranceStatusCancelled => 'Cancelled';

  @override
  String get insuranceStatusExpired => 'Expired';

  @override
  String get insuranceStatusExpiringSoon => 'Expiring soon';

  @override
  String get insuranceStatusPending => 'Pending';

  @override
  String get insuranceTitle => 'Insurance';

  @override
  String get insuranceTypeCollision => 'Collision';

  @override
  String get insuranceTypeComprehensive => 'Comprehensive';

  @override
  String get insuranceTypeLiability => 'Liability';

  @override
  String get insuranceTypeOther => 'Other';

  @override
  String get insuranceTypeThirdParty => 'Third party';

  @override
  String get maintenanceActivityDestination => 'Destination';

  @override
  String get maintenanceActivityDistance => 'Distance';

  @override
  String get maintenanceActivityDriver => 'Driver';

  @override
  String get maintenanceActivityDueDate => 'Due date';

  @override
  String get maintenanceActivityEnd => 'End';

  @override
  String get maintenanceActivityOrigin => 'Origin';

  @override
  String get maintenanceActivityStart => 'Start';

  @override
  String get maintenanceActivityStatus => 'Status';

  @override
  String get maintenanceActivityStatusDone => 'Done';

  @override
  String get maintenanceActivityStatusOverdue => 'Overdue';

  @override
  String get maintenanceActivityStatusPending => 'Open';

  @override
  String get maintenanceAddReminder => 'Add reminder';

  @override
  String get maintenanceAddVehicleFirst => 'Add a vehicle in Garage first.';

  @override
  String get maintenanceAddVehicleHint => 'Add a vehicle to see its records.';

  @override
  String maintenanceBannerDueSoon(Object title) {
    return '\"$title\" due soon';
  }

  @override
  String maintenanceBannerNearestAt(Object distance, Object value) {
    return 'Within $distance — nearest at $value';
  }

  @override
  String maintenanceBannerTasksDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count maintenance tasks due',
      many: '$count maintenance tasks due',
      few: '$count maintenance tasks due',
      one: '$count maintenance task due',
    );
    return '$_temp0';
  }

  @override
  String maintenanceBannerWithinInterval(Object distance) {
    return 'Within $distance of the service interval';
  }

  @override
  String get maintenanceCardAmount => 'Amount';

  @override
  String maintenanceCardAmountWithUnit(Object unit) {
    return 'Amount ($unit)';
  }

  @override
  String get maintenanceCardCategory => 'Category';

  @override
  String get maintenanceCardChargeNote => 'Electric charge';

  @override
  String get maintenanceCardCharging => 'Charging';

  @override
  String get maintenanceCardCost => 'Cost';

  @override
  String maintenanceCardDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      many: '$count days left',
      few: '$count days left',
      one: '$count day left',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceCardEfficiency => 'Efficiency';

  @override
  String get maintenanceCardElectricCharge => 'Electric charge';

  @override
  String maintenanceCardEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count days',
      many: 'every $count days',
      few: 'every $count days',
      one: 'every $count day',
    );
    return '$_temp0';
  }

  @override
  String maintenanceCardEveryKm(Object distance) {
    return 'every $distance';
  }

  @override
  String get maintenanceCardFuelNote => 'Fuel stop';

  @override
  String get maintenanceCardFuelStop => 'Fuel stop';

  @override
  String get maintenanceCardFullTank => 'Full tank';

  @override
  String maintenanceCardKmLeft(Object distance) {
    return '$distance left';
  }

  @override
  String get maintenanceCardLitersFilled => 'Liters filled';

  @override
  String maintenanceCardLogReminder(Object title) {
    return 'Log $title';
  }

  @override
  String get maintenanceCardMarkAsDone => 'Mark as done';

  @override
  String get maintenanceCardNext => 'Next';

  @override
  String get maintenanceCardNoDescription => 'No description';

  @override
  String get maintenanceCardNoNote => 'No note';

  @override
  String get maintenanceCardNote => 'Note';

  @override
  String get maintenanceCardOdometer => 'Odometer';

  @override
  String get maintenanceCardOpenForm => 'Log it';

  @override
  String get maintenanceCardPricePerUnit => 'Price per unit';

  @override
  String get maintenanceCardTotalCost => 'Total cost';

  @override
  String get maintenanceCardType => 'Type';

  @override
  String get maintenanceChecklistFormChecklist => 'Checklist';

  @override
  String maintenanceChecklistFormItems(Object done, Object total) {
    return 'Items ($done/$total)';
  }

  @override
  String get maintenanceChecklistFormNew => 'New Checklist';

  @override
  String get maintenanceChecklistFormNotes => 'Notes';

  @override
  String maintenanceChecklistFormSave(Object done, Object total) {
    return 'Save checklist ($done/$total)';
  }

  @override
  String get maintenanceChecklistFormSelectChecklist => 'Select a checklist.';

  @override
  String get maintenanceChecklistFormVehicle => 'Vehicle';

  @override
  String get maintenanceChecklistsAdd => 'Add';

  @override
  String get maintenanceChecklistsAddItem => 'Add item…';

  @override
  String get maintenanceChecklistsAddTemplate => 'Add template';

  @override
  String get maintenanceChecklistsAllDone => 'All done';

  @override
  String get maintenanceChecklistsCancel => 'Cancel';

  @override
  String maintenanceChecklistsCompleted(int count) {
    return 'Completed ($count)';
  }

  @override
  String get maintenanceChecklistsDelete => 'Delete';

  @override
  String maintenanceChecklistsDeleteTemplate(Object name) {
    return 'Delete $name';
  }

  @override
  String maintenanceChecklistsItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      many: '$count items',
      few: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceChecklistsNewTemplate => 'New template name…';

  @override
  String get maintenanceChecklistsNothingPending =>
      'Nothing pending. Tap + to start a checklist.';

  @override
  String maintenanceChecklistsPending(int count) {
    return 'Pending ($count)';
  }

  @override
  String maintenanceChecklistsRemoveItem(Object label) {
    return 'Remove $label';
  }

  @override
  String maintenanceChecklistsRunProgress(Object done, Object total) {
    return '$done/$total checked';
  }

  @override
  String get maintenanceChecklistsSave => 'Save';

  @override
  String get maintenanceChecklistsTemplates => 'Templates';

  @override
  String get maintenanceChecklistsTitle => 'Checklists';

  @override
  String get maintenanceChecklistsVehicle => 'Vehicle';

  @override
  String get maintenanceCreateVehicleFirst =>
      'Create a vehicle in the Garage first.';

  @override
  String get maintenanceDetailBoardCompletions => 'Completions';

  @override
  String get maintenanceDetailBoardDue => 'Due details';

  @override
  String get maintenanceDetailBoardDueMeter => 'Due odometer';

  @override
  String get maintenanceDetailBoardLastCompleted => 'Last completed / serviced';

  @override
  String get maintenanceDetailBoardNoNotes => 'No notes added.';

  @override
  String get maintenanceDetailBoardOverview => 'Overview';

  @override
  String get maintenanceDetailBoardRepeat => 'Repeat settings';

  @override
  String get maintenanceDriversActive => 'Active driver';

  @override
  String get maintenanceDriversAdd => 'New driver';

  @override
  String get maintenanceDriversAssign => 'Assigned driver';

  @override
  String get maintenanceDriversAssignPlaceholder => 'Select driver';

  @override
  String maintenanceDriversAssignedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drivers',
      one: '$count driver',
    );
    return '$_temp0';
  }

  @override
  String maintenanceDriversDeleteMessage(Object name) {
    return 'Delete $name? Their records stay, but lose the driver assignment.';
  }

  @override
  String get maintenanceDriversEdit => 'Edit driver';

  @override
  String get maintenanceDriversEmail => 'Email';

  @override
  String get maintenanceDriversEmptyHint =>
      'Add your drivers to assign them to vehicles, routes, expenses and services.';

  @override
  String get maintenanceDriversEmptyTitle => 'No drivers yet';

  @override
  String get maintenanceDriversExpiryInvalid => 'Enter a valid expiry date.';

  @override
  String maintenanceDriversExpiryLabel(Object date) {
    return 'Expires $date';
  }

  @override
  String get maintenanceDriversInactive => 'Inactive';

  @override
  String get maintenanceDriversLicenseClass => 'Class';

  @override
  String get maintenanceDriversLicenseExpired => 'License expired';

  @override
  String get maintenanceDriversLicenseExpiry => 'License expiry';

  @override
  String get maintenanceDriversLicenseNumber => 'License number';

  @override
  String maintenanceDriversLicenseReminder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Expires in $count days',
      one: 'Expires in $count day',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceDriversLicenseSection => 'Driver licenses';

  @override
  String get maintenanceDriversLicenseSoon => 'License expiring';

  @override
  String maintenanceDriversLinkedWarning(Object name, int count) {
    return '$name is linked to $count records or vehicle assignments. Deleting this driver keeps all logs and their recorded driver name, but removes the driver link. Continue?';
  }

  @override
  String get maintenanceDriversLinkedWarningTitle =>
      'Driver has linked records';

  @override
  String get maintenanceDriversName => 'Name';

  @override
  String get maintenanceDriversNamePlaceholder => 'e.g. Ahmed Hassan';

  @override
  String get maintenanceDriversNameRequired => 'Enter the driver\'s name.';

  @override
  String get maintenanceDriversNoContact => 'No contact details';

  @override
  String get maintenanceDriversNotes => 'Notes';

  @override
  String get maintenanceDriversNotesPlaceholder => 'Additional notes…';

  @override
  String get maintenanceDriversPhone => 'Phone';

  @override
  String maintenanceDriversRemoveAssignment(Object name) {
    return 'Remove $name from this vehicle';
  }

  @override
  String get maintenanceDriversSubtitle => 'Profiles, licenses and assignments';

  @override
  String get maintenanceDriversTitle => 'Drivers';

  @override
  String maintenanceDriversUsageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '$count record',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceEmptyExpensesHint =>
      'Tap + to record your first expense.';

  @override
  String get maintenanceEmptyExpensesTitle => 'No expenses';

  @override
  String get maintenanceEmptyFuelHint => 'Tap + to record your first fill-up.';

  @override
  String get maintenanceEmptyFuelTitle => 'No fuel logs';

  @override
  String get maintenanceEmptyHistoryHint =>
      'Fuel, expenses, services, reminders, meter readings, routes, checklists and income appear here.';

  @override
  String get maintenanceEmptyHistoryTitle => 'No records yet';

  @override
  String get maintenanceEmptyMaintenanceHint =>
      'Tap + to record your first service.';

  @override
  String get maintenanceEmptyMaintenanceTitle => 'No maintenance records';

  @override
  String get maintenanceEmptyRemindersHint =>
      'Create a reminder by date or odometer reading.';

  @override
  String get maintenanceEmptyRemindersTitle => 'No active reminders';

  @override
  String get maintenanceExpenseFormAddExpense => 'Add expense';

  @override
  String get maintenanceExpenseFormAddType => 'Add a new type…';

  @override
  String get maintenanceExpenseFormCostPerType => 'Cost per type';

  @override
  String get maintenanceExpenseFormCostPlaceholder => '0.00';

  @override
  String get maintenanceExpenseFormDate => 'Date';

  @override
  String get maintenanceExpenseFormDiscount => 'Discount';

  @override
  String get maintenanceExpenseFormDiscountPlaceholder => 'e.g. 5.00';

  @override
  String get maintenanceExpenseFormDriver => 'Driver';

  @override
  String get maintenanceExpenseFormEdit => 'Edit Expense';

  @override
  String maintenanceExpenseFormExpenseType(int count) {
    return 'Expense type ($count selected)';
  }

  @override
  String get maintenanceExpenseFormExpenseTypeLabel => 'Expense type';

  @override
  String maintenanceExpenseFormLastRecorded(Object value) {
    return 'Last recorded: $value';
  }

  @override
  String get maintenanceExpenseFormLocation => 'Location';

  @override
  String get maintenanceExpenseFormNew => 'New Expense';

  @override
  String get maintenanceExpenseFormNotes => 'Notes';

  @override
  String get maintenanceExpenseFormNotesPlaceholder => 'Additional notes…';

  @override
  String get maintenanceExpenseFormOdometer => 'Odometer reading';

  @override
  String get maintenanceExpenseFormOdometerPlaceholder => 'e.g. 45000';

  @override
  String get maintenanceExpenseFormPayment => 'Payment method';

  @override
  String maintenanceExpenseFormRemoveType(Object name) {
    return 'Remove $name';
  }

  @override
  String get maintenanceExpenseFormSaveChanges => 'Save changes';

  @override
  String get maintenanceExpenseFormSaving => 'Saving…';

  @override
  String get maintenanceExpenseFormSelectDriver => 'Select driver';

  @override
  String get maintenanceExpenseFormSelectExpenseTypes => 'Select expense types';

  @override
  String get maintenanceExpenseFormSelectLocation => 'Select location';

  @override
  String get maintenanceExpenseFormSelectPayment => 'Select payment method';

  @override
  String get maintenanceExpenseFormSelectType =>
      'Select at least one expense type.';

  @override
  String get maintenanceExpenseFormTime => 'Time';

  @override
  String get maintenanceExpenseFormTitle => 'Title';

  @override
  String get maintenanceExpenseFormTitlePlaceholder =>
      'e.g. Monthly service visit';

  @override
  String get maintenanceExpenseFormTotal => 'Total';

  @override
  String get maintenanceExpenseFormTypesTitle => 'Expense types';

  @override
  String get maintenanceExpenseFormVehicle => 'Vehicle';

  @override
  String get maintenanceExpenseReportReport => 'Report';

  @override
  String maintenanceFleetBreakdown(
    Object fuel,
    Object service,
    Object expense,
  ) {
    return 'fuel $fuel · service $service · other $expense';
  }

  @override
  String maintenanceFleetCostPerUnit(Object unit) {
    return 'Cost / $unit';
  }

  @override
  String maintenanceFleetCostPerUnitShort(Object value, Object unit) {
    return '$value / $unit';
  }

  @override
  String get maintenanceFleetDriverRollup => 'Driver rollup';

  @override
  String get maintenanceFleetEmptyHint =>
      'Add vehicles to see fleet-wide income, spend and reminders.';

  @override
  String get maintenanceFleetEmptyTitle => 'No vehicles in the fleet';

  @override
  String get maintenanceFleetFleetIncome => 'Fleet income';

  @override
  String get maintenanceFleetFleetNet => 'Net';

  @override
  String get maintenanceFleetFleetSpend => 'Fleet spend';

  @override
  String get maintenanceFleetIncome => 'Income';

  @override
  String get maintenanceFleetIncomeVsSpend => 'income minus spend';

  @override
  String maintenanceFleetLastService(Object date) {
    return 'Last service $date';
  }

  @override
  String get maintenanceFleetMonthNet => 'Month net';

  @override
  String get maintenanceFleetMonthlySpend => 'Fleet monthly spend';

  @override
  String get maintenanceFleetOpenReminders => 'Open reminders';

  @override
  String get maintenanceFleetPerVehicle => 'Per vehicle';

  @override
  String get maintenanceFleetRangeAll => 'All time';

  @override
  String get maintenanceFleetRangeMonth => 'This month';

  @override
  String get maintenanceFleetRangeQuarter => '3 months';

  @override
  String get maintenanceFleetRangeYear => '12 months';

  @override
  String get maintenanceFleetRangesCostAtLimit => 'At limit';

  @override
  String get maintenanceFleetRangesCostOver => 'Over budget';

  @override
  String get maintenanceFleetRangesCostUnder => 'Under budget';

  @override
  String get maintenanceFleetRangesDistanceHigh => 'High';

  @override
  String get maintenanceFleetRangesDistanceLow => 'Low';

  @override
  String get maintenanceFleetRangesDistanceTypical => 'Typical';

  @override
  String get maintenanceFleetRangesIncomeAboveCost => 'Above cost';

  @override
  String get maintenanceFleetRangesIncomeBelowCost => 'Below cost';

  @override
  String get maintenanceFleetRangesIncomeBreakEven => 'Break-even';

  @override
  String get maintenanceFleetRangesNetBreakEven => 'Break-even';

  @override
  String get maintenanceFleetRangesNetLoss => 'Loss';

  @override
  String get maintenanceFleetRangesNetProfit => 'Profit';

  @override
  String get maintenanceFleetRangesRemindersClear => 'Clear';

  @override
  String get maintenanceFleetRangesRemindersDueSoon => 'Due soon';

  @override
  String get maintenanceFleetRangesRemindersOverdue => 'Overdue';

  @override
  String get maintenanceFleetRanking => 'Net ranking';

  @override
  String maintenanceFleetRemindersDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders',
      one: '$count reminder',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceFleetReport => 'Report';

  @override
  String get maintenanceFleetReportTitle => 'Fleet report';

  @override
  String get maintenanceFleetSpend => 'Spend';

  @override
  String get maintenanceFleetSpendSplit => 'Spend by vehicle';

  @override
  String get maintenanceFleetSubtitle => 'All vehicles at a glance';

  @override
  String get maintenanceFleetTitle => 'Fleet';

  @override
  String get maintenanceFleetUnassigned => 'Unassigned';

  @override
  String maintenanceFleetVehicles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vehicles',
      one: '$count vehicle',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceFormNotesPlaceholder => 'Additional notes…';

  @override
  String get maintenanceFuelFormAddFuelLog => 'Add fuel log';

  @override
  String get maintenanceFuelFormAmount => 'Amount';

  @override
  String get maintenanceFuelFormAmountLitersGreater =>
      'Enter an amount greater than 0.';

  @override
  String get maintenanceFuelFormAmountRequired =>
      'Amount is required — total cost is computed from it.';

  @override
  String maintenanceFuelFormAmountWithUnit(Object unit) {
    return 'Amount ($unit)';
  }

  @override
  String get maintenanceFuelFormBatteryCapacity => 'Battery capacity (kWh)';

  @override
  String get maintenanceFuelFormBatteryCapacityHint =>
      'Usable capacity measured now — feeds the battery health chart';

  @override
  String get maintenanceFuelFormBatteryCapacityInvalid =>
      'Enter a valid battery capacity in kWh.';

  @override
  String get maintenanceFuelFormCalculatedHint =>
      'Edit the total to recalculate the price, or type the price to set the total';

  @override
  String get maintenanceFuelFormChargingAutoHint =>
      'Enter any two of kWh, kW or minutes — the third is calculated.';

  @override
  String get maintenanceFuelFormChargingCost => 'Charging cost';

  @override
  String get maintenanceFuelFormChargingCostAutoHint =>
      'Calculated from energy × cost per kWh.';

  @override
  String get maintenanceFuelFormChargingCostHint =>
      'Electricity cost — required';

  @override
  String get maintenanceFuelFormChargingCostPerKwhInvalid =>
      'Enter a valid cost per kWh.';

  @override
  String get maintenanceFuelFormChargingCostRequired =>
      'Enter a charging cost greater than 0.';

  @override
  String get maintenanceFuelFormChargingDurationInvalid =>
      'Enter a valid duration in minutes.';

  @override
  String get maintenanceFuelFormChargingFast => 'Fast';

  @override
  String get maintenanceFuelFormChargingKwhRequired =>
      'Enter energy charged in kWh greater than 0.';

  @override
  String get maintenanceFuelFormChargingLocation => 'Charging at';

  @override
  String get maintenanceFuelFormChargingNetwork => 'Charging network';

  @override
  String get maintenanceFuelFormChargingNetworkPlaceholder =>
      'Select or add a network';

  @override
  String get maintenanceFuelFormChargingRapid => 'Rapid';

  @override
  String get maintenanceFuelFormChargingSlow => 'Slow (AC)';

  @override
  String get maintenanceFuelFormChargingSpeed => 'Charging speed (kW)';

  @override
  String get maintenanceFuelFormChargingSpeedInvalid =>
      'Enter a valid charging speed in kW.';

  @override
  String get maintenanceFuelFormChargingStation => 'Charging station';

  @override
  String get maintenanceFuelFormChargingStationPlaceholder =>
      'e.g. Tesla Supercharger, Ionity, home';

  @override
  String get maintenanceFuelFormChargingType => 'Charging type';

  @override
  String get maintenanceFuelFormChargingUltra => 'Ultra rapid';

  @override
  String maintenanceFuelFormClashDate(Object date) {
    return 'Another fuel record already exists on $date. Change the date or time.';
  }

  @override
  String maintenanceFuelFormClashDateTime(Object date, Object time) {
    return 'Another fuel record already exists on $date at $time. Change the date or time.';
  }

  @override
  String get maintenanceFuelFormCostPerKwh => 'Cost per kWh';

  @override
  String get maintenanceFuelFormCostPerKwhHint =>
      'Price per kWh in your currency';

  @override
  String maintenanceFuelFormDateBeforeLast(Object date) {
    return 'Must not be before the last record\'s date ($date).';
  }

  @override
  String get maintenanceFuelFormDurationHint => 'Charging session duration';

  @override
  String get maintenanceFuelFormDurationMin => 'Duration (min)';

  @override
  String get maintenanceFuelFormEdit => 'Edit Fuel Log';

  @override
  String maintenanceFuelFormEfficiencyPreview(Object value, Object unit) {
    return 'Efficiency preview: $value $unit';
  }

  @override
  String get maintenanceFuelFormEfficiencyPreviewHint =>
      'Add odometer and energy to preview efficiency since the last log.';

  @override
  String get maintenanceFuelFormElectricCharge => 'Electric charge';

  @override
  String get maintenanceFuelFormEnergyCharged => 'Energy charged (kWh)';

  @override
  String get maintenanceFuelFormEnergyHint => 'Energy delivered to the battery';

  @override
  String get maintenanceFuelFormFuel => 'Fuel';

  @override
  String get maintenanceFuelFormFuelFillup => 'Fuel fill-up';

  @override
  String get maintenanceFuelFormFullTank => 'Full tank';

  @override
  String get maintenanceFuelFormHomeStationDefault => 'Home';

  @override
  String maintenanceFuelFormLastRecordDate(Object date) {
    return 'Last record: $date (must be on/after)';
  }

  @override
  String maintenanceFuelFormLastRecorded(Object value) {
    return 'Last recorded: $value (must be greater)';
  }

  @override
  String maintenanceFuelFormLiveAvgPower(Object value) {
    return 'Average power so far: $value kW';
  }

  @override
  String get maintenanceFuelFormLocationHome => 'Home';

  @override
  String get maintenanceFuelFormLocationPublic => 'Public';

  @override
  String get maintenanceFuelFormMode => 'Fill-up or charging';

  @override
  String get maintenanceFuelFormNetworkPresets => 'Networks';

  @override
  String get maintenanceFuelFormNew => 'New Fuel Log';

  @override
  String get maintenanceFuelFormNotBeforeLast =>
      'Must not be before the last record.';

  @override
  String maintenanceFuelFormOdoNext(Object value, Object date) {
    return 'Odometer conflicts with the next reading ($value on $date). Enter a smaller value or fix the date/time.';
  }

  @override
  String maintenanceFuelFormOdoNextTime(
    Object value,
    Object date,
    Object time,
  ) {
    return 'Odometer conflicts with the next reading ($value on $date at $time). Enter a smaller value or fix the date/time.';
  }

  @override
  String maintenanceFuelFormOdoPrev(Object value, Object date) {
    return 'Odometer conflicts with the previous reading ($value on $date). Enter a greater value or fix the date/time.';
  }

  @override
  String maintenanceFuelFormOdoPrevTime(
    Object value,
    Object date,
    Object time,
  ) {
    return 'Odometer conflicts with the previous reading ($value on $date at $time). Enter a greater value or fix the date/time.';
  }

  @override
  String get maintenanceFuelFormOdometer => 'Odometer';

  @override
  String maintenanceFuelFormOdometerGreater(Object value) {
    return 'Must be greater than the last recorded value ($value).';
  }

  @override
  String get maintenanceFuelFormOdometerRequired => 'Odometer is required.';

  @override
  String maintenanceFuelFormOdometerWithUnit(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get maintenanceFuelFormPriceHint =>
      'Optional — leave it empty and it is calculated from the total';

  @override
  String maintenanceFuelFormPricePer(Object unit) {
    return 'Price per $unit';
  }

  @override
  String get maintenanceFuelFormPricePerUnit => 'Price per unit';

  @override
  String maintenanceFuelFormPricePerUnitLabel(Object unit) {
    return 'Price per $unit';
  }

  @override
  String get maintenanceFuelFormPriceRequired =>
      'Enter a price greater than 0.';

  @override
  String get maintenanceFuelFormResetTimer => 'Reset';

  @override
  String get maintenanceFuelFormSessionTimer => 'Charging session timer';

  @override
  String get maintenanceFuelFormSpeedHint => 'Charging power in kW';

  @override
  String get maintenanceFuelFormStartTimer => 'Start';

  @override
  String get maintenanceFuelFormStationName => 'Station name';

  @override
  String get maintenanceFuelFormStationPlaceholder => 'e.g. Shell';

  @override
  String get maintenanceFuelFormStopTimer => 'Stop';

  @override
  String get maintenanceFuelFormTotal => 'Total';

  @override
  String get maintenanceFuelFormTotalCost => 'Total cost';

  @override
  String maintenanceFuelFormTotalWithUnit(Object unit) {
    return 'Total ($unit)';
  }

  @override
  String get maintenanceFuelFormVehicle => 'Vehicle';

  @override
  String get maintenanceHistory => 'History';

  @override
  String get maintenanceIncomeAdd => 'Add income';

  @override
  String get maintenanceIncomeAmount => 'Amount received';

  @override
  String get maintenanceIncomeAmountRequired =>
      'Enter an amount greater than 0.';

  @override
  String get maintenanceIncomeDescription => 'Description';

  @override
  String get maintenanceIncomeDescriptionPlaceholder =>
      'e.g. Client payment — Airport run';

  @override
  String get maintenanceIncomeDriver => 'Driver';

  @override
  String get maintenanceIncomeEdit => 'Edit Income';

  @override
  String get maintenanceIncomeEmptyHint =>
      'Log payments, freight and rental income to see profit and driver payouts.';

  @override
  String get maintenanceIncomeEmptyTitle => 'No income recorded';

  @override
  String maintenanceIncomeLastRecorded(Object value) {
    return 'Last recorded: $value';
  }

  @override
  String get maintenanceIncomeNew => 'New Income';

  @override
  String get maintenanceIncomeNotes => 'Notes';

  @override
  String get maintenanceIncomeNotesPlaceholder => 'Additional notes…';

  @override
  String maintenanceIncomeOdometerWithUnit(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get maintenanceIncomePaymentMethod => 'Payment method';

  @override
  String get maintenanceIncomePerTrip => 'Avg per trip';

  @override
  String get maintenanceIncomeRoute => 'Trip / route';

  @override
  String maintenanceIncomeRouteLabel(Object date, Object distance) {
    return '$date · $distance km';
  }

  @override
  String get maintenanceIncomeSelectDriver => 'Select driver';

  @override
  String get maintenanceIncomeSelectPayment => 'Select payment method';

  @override
  String get maintenanceIncomeSelectRoute => 'Link a trip (optional)';

  @override
  String get maintenanceIncomeSelectSource => 'Select source';

  @override
  String get maintenanceIncomeSource => 'Income source';

  @override
  String get maintenanceIncomeTitle => 'Income';

  @override
  String get maintenanceIncomeTotalIncome => 'Total income';

  @override
  String get maintenanceIncomeVehicle => 'Vehicle';

  @override
  String get maintenanceListEditorAddEntry => 'Add entry';

  @override
  String get maintenanceListEditorEditEntry => 'Edit entry';

  @override
  String get maintenanceListEditorEmptyHint => 'Tap + to add an entry.';

  @override
  String get maintenanceListEditorEmptyTitle => 'Nothing saved yet';

  @override
  String get maintenanceListEditorList => 'List';

  @override
  String get maintenanceListEditorName => 'Name';

  @override
  String get maintenanceListEditorNotUsed => 'Not used yet';

  @override
  String get maintenanceListEditorTapToReport => 'Tap to open the report';

  @override
  String maintenanceListEditorUsedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records use it',
      many: '$count records use it',
      few: '$count records use it',
      one: '$count record uses it',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLockCancelled =>
      'Verification was cancelled or unsuccessful. Your PIN was not changed.';

  @override
  String get maintenanceLockConfirmPin => 'Confirm new PIN';

  @override
  String get maintenanceLockInvalidPin => 'Enter a PIN containing 4–12 digits.';

  @override
  String get maintenanceLockNewPin => 'New PIN (4–12 digits)';

  @override
  String get maintenanceLockNotOwner =>
      'Only an active Owner profile can reset the app PIN.';

  @override
  String get maintenanceLockPin => 'PIN';

  @override
  String get maintenanceLockPinMismatch => 'The PINs do not match.';

  @override
  String get maintenanceLockResetFailed =>
      'Could not reset the PIN. Please try again.';

  @override
  String get maintenanceLockResetHint =>
      'Verify with your phone’s biometrics or device passcode to reset the Owner PIN. Your vehicles and logs are kept, and App Lock stays enabled.';

  @override
  String get maintenanceLockResetPin => 'Forgot PIN? Reset PIN';

  @override
  String get maintenanceLockResetPrompt =>
      'Verify identity to reset your myMovo PIN';

  @override
  String get maintenanceLockResetSuccess =>
      'PIN reset. Use your new PIN to unlock.';

  @override
  String get maintenanceLockSubtitle =>
      'Choose your profile and enter your PIN';

  @override
  String get maintenanceLockTitle => 'myMovo is locked';

  @override
  String get maintenanceLockUnavailable =>
      'Set up a device passcode or biometrics to use PIN recovery. This requires an updated app build.';

  @override
  String get maintenanceLockUnlock => 'Unlock';

  @override
  String get maintenanceLockVerifying => 'Verifying…';

  @override
  String get maintenanceLockWrongPin => 'Wrong PIN. Try again.';

  @override
  String get maintenanceLogMissing =>
      'This log no longer exists. Close this form and open another log.';

  @override
  String get maintenanceLogSaveFailed =>
      'Could not save the log. Please try again.';

  @override
  String get maintenanceLogViewAmount => 'Amount';

  @override
  String maintenanceLogViewAttachments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Attachments ($count)',
      one: 'Attachment ($count)',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceLogViewBatteryCapacity => 'Battery capacity';

  @override
  String get maintenanceLogViewCharging => 'Charging';

  @override
  String get maintenanceLogViewChargingCost => 'Charging cost';

  @override
  String get maintenanceLogViewChargingDetails => 'Charging details';

  @override
  String get maintenanceLogViewChargingStation => 'Charging station';

  @override
  String get maintenanceLogViewChecklist => 'Checklist';

  @override
  String get maintenanceLogViewCostPerKwh => 'Cost/kWh';

  @override
  String get maintenanceLogViewCostSummary => 'Cost summary';

  @override
  String get maintenanceLogViewDescription => 'Description';

  @override
  String get maintenanceLogViewDetails => 'Details';

  @override
  String get maintenanceLogViewDiscount => 'Discount';

  @override
  String get maintenanceLogViewDriver => 'Driver';

  @override
  String get maintenanceLogViewDuration => 'Duration';

  @override
  String get maintenanceLogViewEdit => 'Edit';

  @override
  String get maintenanceLogViewEditService => 'Edit service';

  @override
  String get maintenanceLogViewEnergy => 'Energy';

  @override
  String get maintenanceLogViewFillupDetails => 'Fill-up details';

  @override
  String get maintenanceLogViewFuelStop => 'Fuel stop';

  @override
  String get maintenanceLogViewFull => 'Full';

  @override
  String get maintenanceLogViewItems => 'Items';

  @override
  String get maintenanceLogViewLocation => 'Location';

  @override
  String get maintenanceLogViewLocationHome => 'Home';

  @override
  String get maintenanceLogViewLocationPublic => 'Public';

  @override
  String get maintenanceLogViewNature => 'Maintenance nature';

  @override
  String get maintenanceLogViewNotFound => 'Record not found';

  @override
  String get maintenanceLogViewNotFoundHint => 'It may have been deleted.';

  @override
  String get maintenanceLogViewNotes => 'Notes';

  @override
  String get maintenanceLogViewOdometer => 'Odometer';

  @override
  String get maintenanceLogViewPayment => 'Payment';

  @override
  String get maintenanceLogViewPricePerLiter => 'Price per liter';

  @override
  String get maintenanceLogViewProgress => 'Progress';

  @override
  String get maintenanceLogViewRecord => 'Record';

  @override
  String get maintenanceLogViewService => 'Service';

  @override
  String get maintenanceLogViewSpeed => 'Speed';

  @override
  String get maintenanceLogViewStation => 'Station';

  @override
  String get maintenanceLogViewTank => 'Tank';

  @override
  String get maintenanceLogViewTankFull => 'Tank: Full';

  @override
  String get maintenanceLogViewTitle => 'Title';

  @override
  String get maintenanceLogViewTotalCost => 'Total Cost';

  @override
  String get maintenanceLogViewVehicle => 'Vehicle';

  @override
  String get maintenanceManageDataCategoriesCargoType => 'Cargo types';

  @override
  String get maintenanceManageDataCategoriesDriver => 'Drivers';

  @override
  String get maintenanceManageDataCategoriesExpenseCategory =>
      'Expense categories';

  @override
  String get maintenanceManageDataCategoriesFuelType => 'Fuel types';

  @override
  String get maintenanceManageDataCategoriesGasStation => 'Gas stations';

  @override
  String get maintenanceManageDataCategoriesPaymentMethod => 'Payment methods';

  @override
  String get maintenanceManageDataCategoriesPlace => 'Places';

  @override
  String get maintenanceManageDataCategoriesReason => 'Reasons';

  @override
  String get maintenanceManageDataCategoriesServiceType => 'Service types';

  @override
  String get maintenanceManageDataCategoriesUnit => 'Units';

  @override
  String get maintenanceManageDataFixedFuelTypes =>
      'Fuel types are predefined and cannot be changed. Select one when setting up a vehicle.';

  @override
  String get maintenanceManageDataLists => 'Lists';

  @override
  String maintenanceManageDataSavedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved',
      many: '$count saved',
      few: '$count saved',
      one: '$count saved',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceManageDataSubtitle =>
      'Manage the lists used when logging fuel, expenses and services.';

  @override
  String get maintenanceManageDataTitle => 'Manage data';

  @override
  String maintenanceMonthlyRecapBetter(Object percent) {
    return 'Fuel consumption $percent% lower than the previous month';
  }

  @override
  String maintenanceMonthlyRecapIncome(Object value) {
    return 'Income: $value';
  }

  @override
  String get maintenanceMonthlyRecapSame =>
      'Fuel consumption unchanged from the previous month';

  @override
  String get maintenanceMonthlyRecapSummary =>
      'Monthly spending · recorded distance · fuel consumption';

  @override
  String maintenanceMonthlyRecapWorse(Object percent) {
    return 'Fuel consumption $percent% higher than the previous month';
  }

  @override
  String get maintenanceNoVehicle => 'No vehicle';

  @override
  String get maintenanceQuickLogAmount => 'Amount';

  @override
  String get maintenanceQuickLogAmountGreater =>
      'Enter an amount greater than 0.';

  @override
  String get maintenanceQuickLogAmountPlaceholder => 'e.g. 25.50';

  @override
  String get maintenanceQuickLogCategoriesCleaning => 'Cleaning';

  @override
  String get maintenanceQuickLogCategoriesFuel => 'Fuel';

  @override
  String get maintenanceQuickLogCategoriesInsurance => 'Insurance';

  @override
  String get maintenanceQuickLogCategoriesMaintenance => 'Maintenance';

  @override
  String get maintenanceQuickLogCategoriesOther => 'Other';

  @override
  String get maintenanceQuickLogCategoriesParking => 'Parking';

  @override
  String get maintenanceQuickLogCategoriesTolls => 'Tolls';

  @override
  String get maintenanceQuickLogCategory => 'Category';

  @override
  String get maintenanceQuickLogCategoryRequired => 'Category is required.';

  @override
  String get maintenanceQuickLogCustomCategory => 'Or type a custom category';

  @override
  String get maintenanceQuickLogDescription => 'Description';

  @override
  String get maintenanceQuickLogDescriptionPlaceholder => 'e.g. Oil change';

  @override
  String get maintenanceQuickLogDiscount => 'Discount';

  @override
  String get maintenanceQuickLogDiscountExceedsAmount =>
      'Discount cannot exceed the amount.';

  @override
  String get maintenanceQuickLogExpense => 'Expense';

  @override
  String get maintenanceQuickLogFuel => 'Fuel';

  @override
  String get maintenanceQuickLogOdometer => 'Odometer reading';

  @override
  String get maintenanceQuickLogPriceHint =>
      'Required — liters and total cost are calculated from it';

  @override
  String get maintenanceQuickLogTitle => 'Log';

  @override
  String get maintenanceQuickLogTotalCost => 'Total cost';

  @override
  String get maintenanceQuickLogTotalMustBeGreater =>
      'Total cost must be greater than 0.';

  @override
  String get maintenanceQuickLogVehicle => 'Vehicle';

  @override
  String maintenanceQuickLogVehicleOdometer(Object value) {
    return 'Vehicle odometer: $value';
  }

  @override
  String get maintenanceReadingFormAddReading => 'Add reading';

  @override
  String maintenanceReadingFormCurrentOdometer(Object unit) {
    return 'Current odometer ($unit)';
  }

  @override
  String get maintenanceReadingFormDriver => 'Driver';

  @override
  String get maintenanceReadingFormEdit => 'Edit Reading';

  @override
  String maintenanceReadingFormLastRecorded(Object value) {
    return 'Last recorded: $value (must be greater)';
  }

  @override
  String get maintenanceReadingFormNew => 'New Reading';

  @override
  String get maintenanceReadingFormNote => 'Note';

  @override
  String get maintenanceReadingFormNotePlaceholder => 'Additional note…';

  @override
  String maintenanceReadingFormOdometerGreater(Object value) {
    return 'Must be greater than the last recorded value ($value).';
  }

  @override
  String get maintenanceReadingFormOdometerPlaceholder => 'e.g. 45000';

  @override
  String get maintenanceReadingFormSelectDriver => 'Select driver';

  @override
  String get maintenanceReadingFormVehicle => 'Vehicle';

  @override
  String get maintenanceRecordTypesChecklist => 'Checklist';

  @override
  String get maintenanceRecordTypesExpense => 'Expense';

  @override
  String get maintenanceRecordTypesFuel => 'Fuel';

  @override
  String get maintenanceRecordTypesIncome => 'Income';

  @override
  String get maintenanceRecordTypesReading => 'Meter Reading';

  @override
  String get maintenanceRecordTypesReminder => 'Reminder';

  @override
  String get maintenanceRecordTypesRoute => 'Route';

  @override
  String get maintenanceRecordTypesService => 'Service';

  @override
  String get maintenanceReminderFormByDate => 'Date';

  @override
  String maintenanceReminderFormByOdometer(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get maintenanceReminderFormCreate => 'Create reminder';

  @override
  String maintenanceReminderFormCurrent(Object value) {
    return 'Current: $value';
  }

  @override
  String get maintenanceReminderFormDays => 'Days';

  @override
  String get maintenanceReminderFormDoneHintExpense =>
      'Marking this reminder as done records it as a new expense.';

  @override
  String get maintenanceReminderFormDoneHintExpenseRecurring =>
      'Marking this reminder as done records it as a new expense. It then advances to the next occurrence.';

  @override
  String get maintenanceReminderFormDoneHintService =>
      'Marking this reminder as done records it as a new service.';

  @override
  String get maintenanceReminderFormDoneHintServiceRecurring =>
      'Marking this reminder as done records it as a new service. It then advances to the next occurrence.';

  @override
  String get maintenanceReminderFormDueOdometer => 'Due odometer';

  @override
  String get maintenanceReminderFormDueOdometerPlaceholder => 'e.g. 50000';

  @override
  String maintenanceReminderFormDueOdometerWithUnit(Object unit) {
    return 'Due odometer ($unit)';
  }

  @override
  String get maintenanceReminderFormEdit => 'Edit Reminder';

  @override
  String get maintenanceReminderFormEvery => 'Every';

  @override
  String get maintenanceReminderFormEveryPlaceholder => 'e.g. 2';

  @override
  String get maintenanceReminderFormExpense => 'Expense';

  @override
  String get maintenanceReminderFormExpenseType => 'Expense type';

  @override
  String get maintenanceReminderFormFrequency => 'Frequency';

  @override
  String get maintenanceReminderFormIntervalInvalid =>
      'Enter a repeat interval greater than 0.';

  @override
  String get maintenanceReminderFormMaintenance => 'Maintenance';

  @override
  String get maintenanceReminderFormMonths => 'Months';

  @override
  String get maintenanceReminderFormNew => 'New Reminder';

  @override
  String get maintenanceReminderFormNotes => 'Notes';

  @override
  String get maintenanceReminderFormOneTime => 'One time';

  @override
  String get maintenanceReminderFormPeriod => 'Period';

  @override
  String get maintenanceReminderFormRecurring => 'Recurring';

  @override
  String get maintenanceReminderFormRemindMeBy => 'Remind me by';

  @override
  String get maintenanceReminderFormReminderType => 'Reminder type';

  @override
  String maintenanceReminderFormRepeatEvery(Object unit) {
    return 'Repeat every ($unit)';
  }

  @override
  String get maintenanceReminderFormRepeatEveryPlaceholder => 'e.g. 5000';

  @override
  String get maintenanceReminderFormRepeatInvalid =>
      'Enter a whole number of times.';

  @override
  String get maintenanceReminderFormRepeatTimes =>
      'Repeat times (empty = forever)';

  @override
  String get maintenanceReminderFormRepeatTimesPlaceholder => 'e.g. 3';

  @override
  String get maintenanceReminderFormSaveAndAddAnother => 'Save and add another';

  @override
  String get maintenanceReminderFormSaveChanges => 'Save changes';

  @override
  String get maintenanceReminderFormSaving => 'Saving…';

  @override
  String get maintenanceReminderFormSelectExpenseType =>
      'Select an expense type.';

  @override
  String get maintenanceReminderFormSelectServiceType =>
      'Select a service type.';

  @override
  String get maintenanceReminderFormSelectTemplate => 'Select template';

  @override
  String get maintenanceReminderFormSelectType => 'Select type';

  @override
  String get maintenanceReminderFormServiceType => 'Service type';

  @override
  String get maintenanceReminderFormTemplate => 'Template';

  @override
  String get maintenanceReminderFormVehicle => 'Vehicle';

  @override
  String get maintenanceReminderFormWeeks => 'Weeks';

  @override
  String get maintenanceReminderLogSaveFailed =>
      'Could not save the log. The reminder was not changed. Please try again.';

  @override
  String get maintenanceRemindersTitle => 'Reminders';

  @override
  String get maintenanceReportsAcrossTanks => 'across tanks';

  @override
  String get maintenanceReportsAll => 'All';

  @override
  String get maintenanceReportsAvgCostPerKwh => 'Avg cost/kWh';

  @override
  String get maintenanceReportsAvgEfficiency => 'Avg efficiency';

  @override
  String get maintenanceReportsAvgElectricEfficiency => 'Avg efficiency';

  @override
  String get maintenanceReportsBatteryHealth => 'Battery health';

  @override
  String get maintenanceReportsBatteryHealthBaseline => 'Baseline';

  @override
  String get maintenanceReportsBatteryHealthHint =>
      'Record the battery capacity on a charge log to track degradation over the odometer.';

  @override
  String get maintenanceReportsBatteryHealthLatest => 'Latest';

  @override
  String get maintenanceReportsBatteryHealthLost => 'Capacity lost';

  @override
  String get maintenanceReportsBatteryHealthStable => 'No measurable loss yet';

  @override
  String get maintenanceReportsChargingAnalytics => 'Charging analytics';

  @override
  String get maintenanceReportsChargingEffHint =>
      'Log at least two charges with odometer readings to see the trend.';

  @override
  String get maintenanceReportsChargingEffTrend => 'Efficiency trend';

  @override
  String get maintenanceReportsCostPerHour => 'Cost / hour';

  @override
  String get maintenanceReportsDriverReports => 'Driver reports';

  @override
  String get maintenanceReportsEfficiencyHint =>
      'Log at least two fill-ups with odometer readings to see the trend.';

  @override
  String get maintenanceReportsEfficiencyTrend => 'Efficiency trend';

  @override
  String get maintenanceReportsExpense => 'Expense';

  @override
  String get maintenanceReportsExpensesByCategory => 'Expenses by category';

  @override
  String maintenanceReportsFilterAll(int count) {
    return 'All ($count)';
  }

  @override
  String maintenanceReportsFilterExpense(int count) {
    return 'Expense ($count)';
  }

  @override
  String maintenanceReportsFilterFuel(int count) {
    return 'Fuel ($count)';
  }

  @override
  String maintenanceReportsFilterService(int count) {
    return 'Service ($count)';
  }

  @override
  String get maintenanceReportsFuel => 'Fuel';

  @override
  String maintenanceReportsHomeCheaper(Object value) {
    return 'Home charging is $value cheaper per kWh.';
  }

  @override
  String get maintenanceReportsHomeLabel => 'Home';

  @override
  String get maintenanceReportsHourMeterHint =>
      'Log readings and costs to see the cost per operating hour.';

  @override
  String get maintenanceReportsHourMeterTitle => 'Hour meter';

  @override
  String get maintenanceReportsHoursTracked => 'Hours tracked';

  @override
  String maintenanceReportsIncomeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '$count entry',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceReportsIncomePerHour => 'Income / hour';

  @override
  String get maintenanceReportsIncomePerTrip => 'Per trip';

  @override
  String get maintenanceReportsIncomeTitle => 'Income & reimbursements';

  @override
  String get maintenanceReportsIncomeTotal => 'Income';

  @override
  String get maintenanceReportsLocationCompareHint =>
      'Tag charges as home or public to compare what each one costs.';

  @override
  String get maintenanceReportsLocationCostCompare => 'Home vs public';

  @override
  String get maintenanceReportsLogFirstRecord =>
      'Add a log to see your activity here.';

  @override
  String get maintenanceReportsLogFuelNow => 'Log fuel now';

  @override
  String maintenanceReportsMarkDoneTitle(Object title) {
    return 'Mark $title as done';
  }

  @override
  String get maintenanceReportsMonthlySpend => 'Monthly spend';

  @override
  String get maintenanceReportsNetAfterCosts => 'Net';

  @override
  String maintenanceReportsNoCategoryExpenses(Object category) {
    return 'No $category expenses in this period.';
  }

  @override
  String get maintenanceReportsNoExpenses => 'No expenses recorded yet.';

  @override
  String get maintenanceReportsNoServices =>
      'No service records in this period.';

  @override
  String maintenanceReportsPreventiveShare(Object value) {
    return 'Preventive is $value% of service spend';
  }

  @override
  String maintenanceReportsPublicCheaper(Object value) {
    return 'Public charging is $value cheaper per kWh.';
  }

  @override
  String get maintenanceReportsPublicLabel => 'Public';

  @override
  String get maintenanceReportsRange12m => '12 months';

  @override
  String get maintenanceReportsRange30 => '30 days';

  @override
  String get maintenanceReportsRange7 => '7 days';

  @override
  String get maintenanceReportsRangeAll => 'All';

  @override
  String maintenanceReportsServiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count services',
      one: '$count service',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceReportsServiceSpendSplit => 'Service spend split';

  @override
  String maintenanceReportsShowing(Object shown, Object total) {
    return 'Showing $shown of $total records';
  }

  @override
  String maintenanceReportsShowingFiltered(Object shown, Object total) {
    return 'Showing $shown of $total records (filtered)';
  }

  @override
  String get maintenanceReportsThisMonth => 'This month';

  @override
  String get maintenanceReportsTitle => 'Reports';

  @override
  String get maintenanceReportsTotalEnergy => 'Total energy';

  @override
  String maintenanceReportsTotalExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Total · $count expenses',
      many: 'Total · $count expenses',
      few: 'Total · $count expenses',
      one: 'Total · $count expense',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceReportsTotalSpend => 'total spend';

  @override
  String get maintenanceReportsTripEconomics => 'Trip economics';

  @override
  String maintenanceReportsTripTotals(Object income, Object pay, Object net) {
    return 'Routes: $income income · $pay reimbursements · $net net';
  }

  @override
  String get maintenanceReportsTryDifferentSearch =>
      'Try a different search term or filter.';

  @override
  String get maintenanceRouteFormAddRoute => 'Add route';

  @override
  String get maintenanceRouteFormAmount => 'Amount';

  @override
  String get maintenanceRouteFormCargoRequired => 'Select a cargo type.';

  @override
  String get maintenanceRouteFormCargoType => 'Cargo type';

  @override
  String get maintenanceRouteFormContractor => 'Contractor';

  @override
  String get maintenanceRouteFormContractorPlaceholder => 'e.g. ABC Logistics';

  @override
  String get maintenanceRouteFormDestination => 'Destination';

  @override
  String get maintenanceRouteFormDestinationRequired =>
      'Select the destination place.';

  @override
  String maintenanceRouteFormDistance(Object value) {
    return 'Distance: $value';
  }

  @override
  String maintenanceRouteFormDistanceValue(Object value, Object unit) {
    return 'Distance: $value $unit';
  }

  @override
  String get maintenanceRouteFormDriver => 'Driver';

  @override
  String get maintenanceRouteFormDriverReimbursement => 'Driver reimbursement';

  @override
  String get maintenanceRouteFormEdit => 'Edit Route';

  @override
  String get maintenanceRouteFormEndOdoInvalid => 'Enter a valid end odometer.';

  @override
  String get maintenanceRouteFormEndOdometer => 'End odometer';

  @override
  String get maintenanceRouteFormFreight => 'Freight';

  @override
  String get maintenanceRouteFormFreightInvalid =>
      'Enter a valid freight value.';

  @override
  String get maintenanceRouteFormFreightPlaceholder => 'e.g. 300.00';

  @override
  String get maintenanceRouteFormFreightValue => 'Freight value';

  @override
  String get maintenanceRouteFormInstallments =>
      'Installments (empty = full payment)';

  @override
  String get maintenanceRouteFormInstallmentsInvalid =>
      'Enter a whole number of installments.';

  @override
  String get maintenanceRouteFormNew => 'New Route';

  @override
  String get maintenanceRouteFormNote => 'Note';

  @override
  String get maintenanceRouteFormNotePlaceholder => 'Additional note…';

  @override
  String get maintenanceRouteFormOrigin => 'Origin';

  @override
  String get maintenanceRouteFormRateInvalid => 'Enter a valid value per unit.';

  @override
  String get maintenanceRouteFormReason => 'Reason';

  @override
  String get maintenanceRouteFormRouteType => 'Route type';

  @override
  String get maintenanceRouteFormSelectCargo => 'Select cargo type';

  @override
  String get maintenanceRouteFormSelectDestination =>
      'Select destination place';

  @override
  String get maintenanceRouteFormSelectDriver => 'Select driver';

  @override
  String get maintenanceRouteFormSelectOrigin => 'Select origin place';

  @override
  String get maintenanceRouteFormSelectOriginError =>
      'Select the origin place.';

  @override
  String get maintenanceRouteFormSelectReason => 'Select reason';

  @override
  String get maintenanceRouteFormSelectUnit => 'Select unit';

  @override
  String maintenanceRouteFormStartHint(Object value) {
    return 'Car\'s current odometer: $value (start must not be less)';
  }

  @override
  String get maintenanceRouteFormStartOdoInvalid =>
      'Enter a valid start odometer.';

  @override
  String maintenanceRouteFormStartOdoTooSmall(Object value) {
    return 'Must not be less than the car\'s current odometer ($value).';
  }

  @override
  String get maintenanceRouteFormStartOdometer => 'Start odometer';

  @override
  String get maintenanceRouteFormTotal => 'Total';

  @override
  String get maintenanceRouteFormTrip => 'Trip';

  @override
  String get maintenanceRouteFormTripIncome => 'Trip income';

  @override
  String maintenanceRouteFormTripNet(Object value) {
    return 'Trip net: $value';
  }

  @override
  String get maintenanceRouteFormUnit => 'Unit';

  @override
  String maintenanceRouteFormValuePer(Object unit) {
    return 'Value per $unit';
  }

  @override
  String get maintenanceRouteFormVehicle => 'Vehicle';

  @override
  String get maintenanceRouteFormVolume => 'Volume';

  @override
  String get maintenanceRouteFormWeight => 'Weight';

  @override
  String get maintenanceSafetyAdblue => 'AdBlue level';

  @override
  String get maintenanceSafetyBrakes => 'Brake pads';

  @override
  String get maintenanceSafetyChecked => 'Checked';

  @override
  String maintenanceSafetyConfigure(Object name) {
    return 'Adjust $name reminder';
  }

  @override
  String get maintenanceSafetyDaysLabel => 'Days (1-365)';

  @override
  String get maintenanceSafetyDue => 'Check due now';

  @override
  String get maintenanceSafetyFirst =>
      'Remind me at whichever threshold comes first.';

  @override
  String get maintenanceSafetyFree =>
      'Routine inspection - a zero-cost check can be saved.';

  @override
  String get maintenanceSafetyGuidance =>
      'Suggested inspection prompts, not replacement schedules. Follow your vehicle manual. Check cold tire pressure at least monthly and before long trips; a flat tire needs immediate attention.';

  @override
  String maintenanceSafetyInterval(Object logs, Object days) {
    return 'Every $logs logs or $days days';
  }

  @override
  String get maintenanceSafetyInvalid =>
      'Enter whole numbers within the indicated ranges.';

  @override
  String get maintenanceSafetyLater => 'Remind me tomorrow';

  @override
  String maintenanceSafetyLog(Object name) {
    return 'Log $name check';
  }

  @override
  String get maintenanceSafetyLogCheck => 'Log check';

  @override
  String get maintenanceSafetyLogsLabel => 'Saved logs (1-100)';

  @override
  String get maintenanceSafetyOpenPopup =>
      'View checks and adjust them in vehicle settings';

  @override
  String get maintenanceSafetyPause => 'Pause this reminder';

  @override
  String get maintenanceSafetyPaused => 'Paused - adjust to resume';

  @override
  String get maintenanceSafetyPromptAdblue =>
      'Please check your AdBlue/DEF level and refill if indicated.';

  @override
  String get maintenanceSafetyPromptBrakes =>
      'Please inspect your brake pads or arrange a service inspection.';

  @override
  String get maintenanceSafetyPromptTires =>
      'Please check your tire pressure and inspect the tires.';

  @override
  String get maintenanceSafetyPromptWasher =>
      'Please check the windshield washer fluid and refill if needed.';

  @override
  String maintenanceSafetyRemaining(int count, Object date) {
    return '$count logs left - by $date';
  }

  @override
  String get maintenanceSafetySettingsHint =>
      'Manage built-in checks for each vehicle';

  @override
  String get maintenanceSafetySubtitle =>
      'Small checks, prompted by your saved logs or elapsed time.';

  @override
  String get maintenanceSafetyTires => 'Tire pressure';

  @override
  String get maintenanceSafetyTitle => 'Routine safety checks';

  @override
  String get maintenanceSafetyWasher => 'Windshield washer fluid';

  @override
  String maintenanceServiceDue(Object vehicle, Object date) {
    return 'Service for $vehicle is due on $date';
  }

  @override
  String get maintenanceServiceFormAddService => 'Add service';

  @override
  String get maintenanceServiceFormAddType => 'Add a new type…';

  @override
  String get maintenanceServiceFormCostPerType => 'Cost per type';

  @override
  String get maintenanceServiceFormDiscount => 'Discount';

  @override
  String get maintenanceServiceFormDriver => 'Driver';

  @override
  String get maintenanceServiceFormEdit => 'Edit Service';

  @override
  String get maintenanceServiceFormKindCorrective => 'Corrective';

  @override
  String get maintenanceServiceFormKindOther => 'Other';

  @override
  String get maintenanceServiceFormKindPreventive => 'Preventive';

  @override
  String maintenanceServiceFormLastRecorded(Object value) {
    return 'Last recorded: $value';
  }

  @override
  String get maintenanceServiceFormLocation => 'Location';

  @override
  String get maintenanceServiceFormNature => 'Maintenance nature';

  @override
  String get maintenanceServiceFormNew => 'New Service';

  @override
  String get maintenanceServiceFormNotes => 'Notes';

  @override
  String maintenanceServiceFormOdometer(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get maintenanceServiceFormOdometerPlaceholder => 'e.g. 48000';

  @override
  String get maintenanceServiceFormPayment => 'Payment method';

  @override
  String maintenanceServiceFormRemoveType(Object name) {
    return 'Remove $name';
  }

  @override
  String get maintenanceServiceFormSaveChanges => 'Save changes';

  @override
  String get maintenanceServiceFormSaving => 'Saving…';

  @override
  String get maintenanceServiceFormSelectDriver => 'Select driver';

  @override
  String get maintenanceServiceFormSelectLocation => 'Select location';

  @override
  String get maintenanceServiceFormSelectPayment => 'Select payment method';

  @override
  String get maintenanceServiceFormSelectServiceTypes => 'Select service types';

  @override
  String get maintenanceServiceFormSelectType =>
      'Select at least one service type.';

  @override
  String maintenanceServiceFormServiceType(int count) {
    return 'Service type ($count)';
  }

  @override
  String get maintenanceServiceFormServiceTypeLabel => 'Service type';

  @override
  String get maintenanceServiceFormTitle => 'Title';

  @override
  String get maintenanceServiceFormTitlePlaceholder =>
      'e.g. Annual inspection service';

  @override
  String get maintenanceServiceFormTotal => 'Total';

  @override
  String get maintenanceServiceFormTypesTitle => 'Service types';

  @override
  String get maintenanceServiceFormVehicle => 'Vehicle';

  @override
  String get maintenanceStatusDueSoon => 'Due soon';

  @override
  String get maintenanceStatusOnTrack => 'On track';

  @override
  String get maintenanceStatusOverdue => 'Overdue';

  @override
  String get maintenanceSuggestedByDate => 'By due date';

  @override
  String get maintenanceSuggestedByMileage => 'By mileage or date';

  @override
  String get maintenanceSuggestedCustom => 'Scheduled Maintenance';

  @override
  String get maintenanceSuggestedHint =>
      'Set up a reminder or recurring service. Review the dates and intervals before saving.';

  @override
  String get maintenanceSuggestedInsurance => 'Insurance';

  @override
  String get maintenanceSuggestedOilChange => 'Oil Change';

  @override
  String get maintenanceSuggestedSetup => 'Set up';

  @override
  String maintenanceSuggestedSetupNamed(Object name) {
    return 'Set up $name';
  }

  @override
  String get maintenanceSuggestedTaxes => 'Taxes';

  @override
  String get maintenanceSuggestedTireRotation => 'Tire Rotation';

  @override
  String get maintenanceSuggestedTitle => 'Suggested';

  @override
  String get maintenanceTimelineChecklist => 'Checklist';

  @override
  String get maintenanceTimelineFuelStop => 'Fuel stop';

  @override
  String get maintenanceTitle => 'Maintenance';

  @override
  String get maintenanceUnifiedAdd => 'Add';

  @override
  String get maintenanceUnifiedAll => 'All';

  @override
  String get maintenanceUnifiedAllClear => 'Nothing due soon';

  @override
  String get maintenanceUnifiedCompletedMonth => 'Completed this month';

  @override
  String maintenanceUnifiedConfirmServiceLog(Object title) {
    return 'Open the service log for “$title”? This reminder is completed only when you save the log.';
  }

  @override
  String maintenanceUnifiedConfirmServiced(Object title) {
    return 'Mark “$title” completed now? Recurring tasks advance to the next due point.';
  }

  @override
  String get maintenanceUnifiedCreateAnyway => 'Create anyway';

  @override
  String get maintenanceUnifiedDashboardTitle => 'Reminders';

  @override
  String maintenanceUnifiedDuplicateMessage(Object name) {
    return 'An open task named “$name” already exists for this vehicle. Open it or create another?';
  }

  @override
  String get maintenanceUnifiedDuplicateTitle => 'Similar task already exists';

  @override
  String get maintenanceUnifiedEditRepeating => 'Edit repeating reminder';

  @override
  String get maintenanceUnifiedEmpty => 'No items in this filter.';

  @override
  String maintenanceUnifiedEveryDays(int count) {
    return 'Every $count days';
  }

  @override
  String maintenanceUnifiedEveryDistance(Object value) {
    return 'Every $value';
  }

  @override
  String get maintenanceUnifiedLog => 'Log';

  @override
  String get maintenanceUnifiedLogExpense => 'Log expense';

  @override
  String get maintenanceUnifiedLogService => 'Log service';

  @override
  String get maintenanceUnifiedLogServiceHint =>
      'Saving the service log completes this occurrence and advances the next due date or odometer.';

  @override
  String get maintenanceUnifiedMarkDone => 'Mark done';

  @override
  String get maintenanceUnifiedMarkServiced => 'Mark serviced';

  @override
  String get maintenanceUnifiedNewService => 'Repeating reminder';

  @override
  String get maintenanceUnifiedNoDate => 'No due date';

  @override
  String get maintenanceUnifiedOneTime => 'One-time';

  @override
  String get maintenanceUnifiedOpenExisting => 'Open existing';

  @override
  String get maintenanceUnifiedOverdue => 'Overdue';

  @override
  String maintenanceUnifiedOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue items',
      one: '$count overdue item',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceUnifiedReminder => 'Reminder';

  @override
  String get maintenanceUnifiedRepeating => 'Repeating';

  @override
  String get maintenanceUnifiedRetry =>
      'Could not load reminders. Tap to retry.';

  @override
  String get maintenanceUnifiedSafety => 'Safety check';

  @override
  String get maintenanceUnifiedScopeHint =>
      'Reminders and recurring services for this vehicle.';

  @override
  String get maintenanceUnifiedService => 'Recurring service';

  @override
  String get maintenanceUnifiedSoon => 'Due soon';

  @override
  String maintenanceUnifiedSoonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items due soon',
      one: '$count item due soon',
    );
    return '$_temp0';
  }

  @override
  String get maintenanceUnifiedUpcoming => 'Upcoming';

  @override
  String get maintenanceUnifiedViewCheck => 'View check';

  @override
  String get maintenanceUnifiedWhicheverFirst => 'Whichever comes first';

  @override
  String get maintenanceUsersActive => 'Active';

  @override
  String get maintenanceUsersAdd => 'New user';

  @override
  String get maintenanceUsersAppLock => 'App Lock';

  @override
  String get maintenanceUsersAppLockHint => 'Set a PIN to lock the app';

  @override
  String get maintenanceUsersChangePin => 'Change PIN';

  @override
  String maintenanceUsersDeleteMessage(Object name) {
    return 'Delete $name? Their records stay, but lose the assignment.';
  }

  @override
  String get maintenanceUsersDeleteTitle => 'Delete user';

  @override
  String get maintenanceUsersEdit => 'Edit user';

  @override
  String get maintenanceUsersEmptyTitle => 'No users yet';

  @override
  String get maintenanceUsersInactive => 'Inactive';

  @override
  String get maintenanceUsersLockApp => 'Lock app';

  @override
  String get maintenanceUsersLockHint =>
      'Require a user and PIN before the app opens.';

  @override
  String get maintenanceUsersName => 'Name';

  @override
  String get maintenanceUsersNamePlaceholder => 'e.g. Fleet manager';

  @override
  String get maintenanceUsersNameRequired => 'Enter a name.';

  @override
  String get maintenanceUsersNoAccess =>
      'Only the owner can manage users and roles.';

  @override
  String get maintenanceUsersNoPinSet => 'No PIN set';

  @override
  String get maintenanceUsersOwner => 'Owner';

  @override
  String get maintenanceUsersPin => 'PIN';

  @override
  String get maintenanceUsersPinPlaceholder => '4+ digits';

  @override
  String get maintenanceUsersPinSet => 'PIN set';

  @override
  String get maintenanceUsersReadOnlyHint =>
      'Your role is read-only — records cannot be added.';

  @override
  String get maintenanceUsersRoleDriver => 'Driver';

  @override
  String get maintenanceUsersRoleManager => 'Manager';

  @override
  String get maintenanceUsersRoleOwner => 'Owner';

  @override
  String get maintenanceUsersRoleViewer => 'Viewer';

  @override
  String get maintenanceUsersRoleHintDriver =>
      'Records trips, fuel, services and readings — cannot delete.';

  @override
  String get maintenanceUsersRoleHintManager =>
      'Day-to-day operations, no user or settings management.';

  @override
  String get maintenanceUsersRoleHintOwner =>
      'Full access including users and settings.';

  @override
  String get maintenanceUsersRoleHintViewer =>
      'Read-only access to every report and record.';

  @override
  String get maintenanceUsersRoleLabel => 'Role';

  @override
  String get maintenanceUsersSetPin => 'Set PIN';

  @override
  String get maintenanceUsersSignOut => 'Sign out';

  @override
  String get maintenanceUsersSubtitle => 'Who can use the app';

  @override
  String get maintenanceUsersTitle => 'Users & roles';

  @override
  String get maintenanceUsersYou => '(you)';

  @override
  String get reportsChartsExpenseExpenseByCategory => 'Expenses by category';

  @override
  String get reportsChartsExpenseMonthlyExpenseTrend => 'Monthly expenses';

  @override
  String get reportsChartsExpenseTopExpenseCategories =>
      'Top expense categories';

  @override
  String get reportsChartsExpenseVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsExpenseVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsExpenseVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsExpenseVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsGeneralCostDistribution => 'Cost split';

  @override
  String get reportsChartsGeneralIncomeVsExpense => 'Income vs cost';

  @override
  String get reportsChartsGeneralMonthlyCostTrend => 'Monthly cost';

  @override
  String get reportsChartsGeneralOdometerTrend => 'Odometer trend';

  @override
  String get reportsChartsGeneralVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsGeneralVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsGeneralVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsGeneralVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsIncomeDriverIncome => 'Income by driver';

  @override
  String get reportsChartsIncomeIncomeByCategory => 'Income by source';

  @override
  String get reportsChartsIncomeMonthlyIncomeTrend => 'Monthly income';

  @override
  String get reportsChartsIncomeTripEconomics => 'Route income vs driver pay';

  @override
  String get reportsChartsIncomeVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsIncomeVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsIncomeVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsIncomeVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsMaintenanceVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsMaintenanceVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsMaintenanceVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsMaintenanceVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsReadingIntervalTrend => 'Interval trend';

  @override
  String get reportsChartsReadingReadingTrend => 'Reading trend';

  @override
  String get reportsChartsReadingReadingsPerMonth => 'Readings per month';

  @override
  String get reportsChartsReadingVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsReadingVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsReadingVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsReadingVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsRefuelingBatteryHealthTrend => 'Battery health trend';

  @override
  String get reportsChartsRefuelingChargingEfficiencyTrend =>
      'Charging efficiency trend';

  @override
  String get reportsChartsRefuelingFuelEfficiencyTrend => 'Efficiency trend';

  @override
  String get reportsChartsRefuelingFuelPriceTrend => 'Fuel price trend';

  @override
  String get reportsChartsRefuelingFuelTypeDistribution =>
      'Volume by fuel type';

  @override
  String get reportsChartsRefuelingGasStationUsage => 'Cost by station';

  @override
  String get reportsChartsRefuelingHourlyCostTrend => 'Cost per hour trend';

  @override
  String get reportsChartsRefuelingMonthlyFuelCost => 'Monthly fuel cost';

  @override
  String get reportsChartsRefuelingMonthlyFuelVolume => 'Monthly volume';

  @override
  String get reportsChartsRefuelingVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsRefuelingVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsRefuelingVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsRefuelingVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsRouteDriverContribution => 'Income by driver';

  @override
  String get reportsChartsRouteMonthlyRouteDistance => 'Monthly distance';

  @override
  String get reportsChartsRouteMonthlyRouteIncomeVsPay =>
      'Income vs driver pay';

  @override
  String get reportsChartsRouteRouteTypeDistribution => 'Route type split';

  @override
  String get reportsChartsRouteVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsRouteVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsRouteVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsRouteVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsChartsServiceCostByServiceType => 'Cost by service type';

  @override
  String get reportsChartsServiceMonthlyServiceCost => 'Monthly service cost';

  @override
  String get reportsChartsServiceServiceKindSplit => 'Preventive vs corrective';

  @override
  String get reportsChartsServiceVehicleDistanceComparisonHours =>
      'Usage by vehicle (hours)';

  @override
  String get reportsChartsServiceVehicleDistanceComparisonKm =>
      'Distance by vehicle (km)';

  @override
  String get reportsChartsServiceVehicleDistanceComparisonMi =>
      'Distance by vehicle (mi)';

  @override
  String get reportsChartsServiceVehicleMoneyComparison =>
      'Cost vs income by vehicle';

  @override
  String get reportsComparisonCost => 'Total cost';

  @override
  String get reportsComparisonHours => 'hours';

  @override
  String get reportsComparisonIncome => 'Total income';

  @override
  String get reportsComparisonKm => 'km';

  @override
  String get reportsComparisonMi => 'mi';

  @override
  String get reportsEmptyNoData => 'No data for this period';

  @override
  String get reportsExportFailed =>
      'Could not create the report PDF. Please try again.';

  @override
  String get reportsExportPreparing => 'Preparing PDF…';

  @override
  String get reportsFiltersAllVehicles => 'All vehicles';

  @override
  String reportsHeaderAllVehiclesSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vehicles in the fleet',
      one: '$count vehicle in the fleet',
      zero: 'No vehicles in the fleet',
    );
    return '$_temp0';
  }

  @override
  String get reportsHeaderChangeVehicle => 'Change the vehicle';

  @override
  String get reportsHeaderShare => 'Share the report';

  @override
  String get reportsKpiShowFullValue => 'Shows the exact value';

  @override
  String get reportsPeriodAllTime => 'All time';

  @override
  String get reportsPeriodChange => 'Change the period';

  @override
  String reportsPeriodCurrent(Object label) {
    return 'Current period: $label';
  }

  @override
  String reportsPeriodEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '$count entry',
      zero: 'no entries',
    );
    return '$_temp0';
  }

  @override
  String get reportsPeriodTitle => 'Select a period';

  @override
  String get reportsSeriesCost => 'Cost';

  @override
  String get reportsSeriesDriverPay => 'Driver pay';

  @override
  String get reportsSeriesExpense => 'Expenses';

  @override
  String get reportsSeriesFuelCost => 'Fuel cost';

  @override
  String get reportsSeriesFuelVolume => 'Volume';

  @override
  String get reportsSeriesIncome => 'Income';

  @override
  String get reportsSeriesReadings => 'Readings';

  @override
  String get reportsSeriesRouteDistance => 'Distance';

  @override
  String get reportsSeriesRouteIncome => 'Route income';

  @override
  String get reportsSeriesServiceCost => 'Service cost';

  @override
  String get reportsSlicesCorrective => 'Corrective';

  @override
  String get reportsSlicesExpense => 'Expenses';

  @override
  String get reportsSlicesFreight => 'Freight';

  @override
  String get reportsSlicesFuel => 'Fuel';

  @override
  String get reportsSlicesPreventive => 'Preventive';

  @override
  String get reportsSlicesService => 'Service';

  @override
  String get reportsSlicesTrip => 'Trip';

  @override
  String get reportsSlicesUnattributedDriver => 'Unassigned';

  @override
  String get reportsSlicesUnspecifiedService => 'Unspecified';

  @override
  String get reportsTabsExpense => 'Expenses';

  @override
  String get reportsTabsGeneral => 'General';

  @override
  String get reportsTabsIncome => 'Income';

  @override
  String get reportsTabsMaintenance => 'Maintenance';

  @override
  String get reportsTabsReading => 'Readings';

  @override
  String get reportsTabsRefueling => 'Refueling';

  @override
  String get reportsTabsRoute => 'Routes';

  @override
  String get reportsTabsService => 'Service';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsUnitsPerKm => 'km';

  @override
  String get reportsUnitsPerMile => 'mi';

  @override
  String get reportsVehicleUnnamed => 'Unnamed vehicle';

  @override
  String get reportsWidgetsExpenseExpensePerDay => 'Per day';

  @override
  String get reportsWidgetsExpenseExpensePerKm => 'Per km';

  @override
  String get reportsWidgetsExpenseExpenseTotal => 'Total expenses';

  @override
  String get reportsWidgetsGeneralAvgCostPerDistance => 'Avg cost / km';

  @override
  String get reportsWidgetsGeneralBalance => 'Balance';

  @override
  String get reportsWidgetsGeneralCostTotal => 'Total cost';

  @override
  String get reportsWidgetsGeneralDistanceTotal => 'Total distance';

  @override
  String get reportsWidgetsGeneralExpenseTotal => 'Total expenses';

  @override
  String get reportsWidgetsGeneralIncomeTotal => 'Total income';

  @override
  String get reportsWidgetsIncomeIncomePerDay => 'Per day';

  @override
  String get reportsWidgetsIncomeIncomePerTrip => 'Income per trip';

  @override
  String get reportsWidgetsIncomeIncomeTotal => 'Total income';

  @override
  String get reportsWidgetsIncomeNetAfterCosts => 'Net after costs';

  @override
  String get reportsWidgetsMaintenanceAverageMaintenanceInterval =>
      'Avg service interval';

  @override
  String get reportsWidgetsMaintenanceOverdueServices => 'Overdue services';

  @override
  String get reportsWidgetsMaintenanceUpcomingServices => 'Upcoming services';

  @override
  String get reportsWidgetsReadingAvgIntervalDays => 'Avg interval';

  @override
  String get reportsWidgetsReadingChangeVsPrevious => 'Change since last';

  @override
  String get reportsWidgetsReadingDistancePerInterval => 'Distance / reading';

  @override
  String get reportsWidgetsReadingLatestReading => 'Latest reading';

  @override
  String get reportsWidgetsReadingMaxReading => 'Highest reading';

  @override
  String get reportsWidgetsReadingMinReading => 'Lowest reading';

  @override
  String get reportsWidgetsReadingReadingCount => 'Readings';

  @override
  String get reportsWidgetsRefuelingAvgChargingEfficiency =>
      'Avg charging efficiency';

  @override
  String get reportsWidgetsRefuelingAvgDaysBetweenRefuels => 'Avg days / fill';

  @override
  String get reportsWidgetsRefuelingAvgDistanceBetweenRefuels =>
      'Avg distance / fill';

  @override
  String get reportsWidgetsRefuelingAvgEfficiency => 'Avg efficiency';

  @override
  String get reportsWidgetsRefuelingAvgElectricConsumption =>
      'Avg electrical consumption (estimate)';

  @override
  String get reportsWidgetsRefuelingAvgFuelPrice => 'Avg price';

  @override
  String get reportsWidgetsRefuelingBatteryBaselineKwh => 'Battery baseline';

  @override
  String get reportsWidgetsRefuelingBatteryLatestKwh => 'Battery now';

  @override
  String get reportsWidgetsRefuelingBatteryLossPercent => 'Battery health lost';

  @override
  String get reportsWidgetsRefuelingBestEfficiency => 'Best efficiency';

  @override
  String get reportsWidgetsRefuelingBestElectricConsumption =>
      'Lowest electrical consumption (estimate)';

  @override
  String get reportsWidgetsRefuelingChargingCostPerKwh => 'Avg cost per kWh';

  @override
  String get reportsWidgetsRefuelingCostPerHour => 'Cost per hour';

  @override
  String get reportsWidgetsRefuelingEstimatedRemainingRange =>
      'Est. range left';

  @override
  String get reportsWidgetsRefuelingFuelCostTotal => 'Total fuel cost';

  @override
  String get reportsWidgetsRefuelingFuelVolumeTotal => 'Total volume';

  @override
  String get reportsWidgetsRefuelingHighestFuelPrice => 'Highest price';

  @override
  String get reportsWidgetsRefuelingHomeChargingRate => 'Home charging rate';

  @override
  String get reportsWidgetsRefuelingHomeChargingSpend => 'Home charging spend';

  @override
  String get reportsWidgetsRefuelingHoursTracked => 'Hours tracked';

  @override
  String get reportsWidgetsRefuelingIncomePerHour => 'Income per hour';

  @override
  String get reportsWidgetsRefuelingLastElectricConsumption =>
      'Last electrical consumption (estimate)';

  @override
  String get reportsWidgetsRefuelingLowestFuelPrice => 'Lowest price';

  @override
  String get reportsWidgetsRefuelingMonthlyFuelProjection => 'Avg month cost';

  @override
  String get reportsWidgetsRefuelingPublicChargingRate =>
      'Public charging rate';

  @override
  String get reportsWidgetsRefuelingPublicChargingSpend =>
      'Public charging spend';

  @override
  String get reportsWidgetsRefuelingRefuelCount => 'Refuels';

  @override
  String get reportsWidgetsRefuelingTotalEnergyKwh => 'Total energy';

  @override
  String get reportsWidgetsRefuelingWorstEfficiency => 'Worst efficiency';

  @override
  String get reportsWidgetsRefuelingWorstElectricConsumption =>
      'Highest electrical consumption (estimate)';

  @override
  String get reportsWidgetsRouteAvgDistancePerRoute => 'Avg distance / route';

  @override
  String get reportsWidgetsRouteRouteCostPerDistance => 'Cost / km';

  @override
  String get reportsWidgetsRouteRouteCount => 'Routes';

  @override
  String get reportsWidgetsRouteRouteDistanceTotal => 'Total distance';

  @override
  String get reportsWidgetsRouteRouteDriverPayTotal => 'Total driver pay';

  @override
  String get reportsWidgetsRouteRouteIncomePerDistance => 'Income / km';

  @override
  String get reportsWidgetsRouteRouteIncomeTotal => 'Total income';

  @override
  String get reportsWidgetsRouteRouteNetTotal => 'Net';

  @override
  String get reportsWidgetsServiceCorrectiveCost => 'Corrective cost';

  @override
  String get reportsWidgetsServiceCorrectiveCount => 'Corrective services';

  @override
  String get reportsWidgetsServicePreventiveCost => 'Preventive cost';

  @override
  String get reportsWidgetsServicePreventiveCount => 'Preventive services';

  @override
  String get reportsWidgetsServiceServiceCostPerDay => 'Per day';

  @override
  String get reportsWidgetsServiceServiceCostTotal => 'Total service cost';

  @override
  String get schedulesDashboardCompletedThisMonth => 'Completed This Month';

  @override
  String get schedulesDashboardDueSoon => 'Due Soon';

  @override
  String get schedulesDashboardNoSchedules => 'No service plans yet';

  @override
  String get schedulesDashboardOverdue => 'Overdue';

  @override
  String get schedulesDashboardScopeHint =>
      'Scheduled services only. Safety checks and other reminders are shown under Vehicle health.';

  @override
  String get schedulesDashboardTitle => 'Service schedules';

  @override
  String get schedulesFormAddSchedule => 'Add schedule';

  @override
  String get schedulesFormAddVehicle => 'Add vehicle';

  @override
  String get schedulesFormCategory => 'Category';

  @override
  String get schedulesFormCategoryPlaceholder => 'e.g. Engine';

  @override
  String get schedulesFormClearLastServiceDate => 'Clear last service date';

  @override
  String schedulesFormDistanceInterval(Object unit) {
    return 'Distance interval ($unit)';
  }

  @override
  String get schedulesFormDistanceIntervalPlaceholder => 'e.g. 10000';

  @override
  String get schedulesFormEdit => 'Edit Schedule';

  @override
  String get schedulesFormIntervalHint =>
      'Set at least one interval — whichever comes first is due.';

  @override
  String schedulesFormLastDistance(Object unit) {
    return 'Last distance ($unit)';
  }

  @override
  String get schedulesFormLastDistancePlaceholder => 'e.g. 150000';

  @override
  String get schedulesFormLastServiceDate => 'Last service date';

  @override
  String get schedulesFormLastServiceDateHint =>
      'Leave empty to count the interval from today.';

  @override
  String get schedulesFormMarkServiced => 'Mark serviced';

  @override
  String get schedulesFormMarkServicedHint =>
      'Records the service from today and restarts both intervals.';

  @override
  String schedulesFormMarkServicedMessage(Object name) {
    return 'Mark \"$name\" as serviced today? Both intervals restart from today.';
  }

  @override
  String schedulesFormMarkServicedOdometer(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get schedulesFormMarkServicedOdometerHint =>
      'Leave empty to keep the last recorded distance.';

  @override
  String get schedulesFormMarkServicedTitle => 'Mark serviced';

  @override
  String schedulesFormMarkedServiced(Object name) {
    return '\"$name\" marked as serviced';
  }

  @override
  String get schedulesFormName => 'Service';

  @override
  String get schedulesFormNamePlaceholder => 'e.g. Oil change';

  @override
  String get schedulesFormNew => 'New Schedule';

  @override
  String get schedulesFormNoTrigger =>
      'Set a distance interval or a time interval so this schedule can come due.';

  @override
  String get schedulesFormNotes => 'Notes';

  @override
  String get schedulesFormNotesPlaceholder => 'Additional notes…';

  @override
  String get schedulesFormSaveChanges => 'Save changes';

  @override
  String get schedulesFormSaving => 'Saving…';

  @override
  String get schedulesFormTemplate => 'Template';

  @override
  String get schedulesFormTemplateHint =>
      'Pick a template to fill the intervals, or choose Custom.';

  @override
  String get schedulesFormTimeIntervalDays => 'Time interval (days)';

  @override
  String get schedulesFormTimeIntervalPlaceholder => 'e.g. 180';

  @override
  String get schedulesFormVehicle => 'Vehicle';

  @override
  String get schedulesListAllVehicles => 'All vehicles';

  @override
  String get schedulesListCompletedThisMonth => 'Completed This Month';

  @override
  String schedulesListDeleteMessage(Object name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get schedulesListDeleteTitle => 'Delete schedule';

  @override
  String schedulesListDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      many: 'in $count days',
      few: 'in $count days',
      one: 'in $count day',
    );
    return '$_temp0';
  }

  @override
  String get schedulesListDueNow => 'Due now';

  @override
  String get schedulesListDueSoon => 'Due Soon';

  @override
  String get schedulesListEmptyHint =>
      'Tap Add schedule to plan your first recurring service.';

  @override
  String get schedulesListEmptyTitle => 'No service schedules';

  @override
  String get schedulesListEntryHint => 'Recurring service plans';

  @override
  String schedulesListEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count days',
      many: 'every $count days',
      few: 'every $count days',
      one: 'every $count day',
    );
    return '$_temp0';
  }

  @override
  String schedulesListEveryKm(Object distance) {
    return 'every $distance';
  }

  @override
  String get schedulesListInterval => 'Interval';

  @override
  String schedulesListLastService(Object date) {
    return 'Last $date';
  }

  @override
  String get schedulesListNextDue => 'Next due';

  @override
  String schedulesListNextDueDate(Object date) {
    return '$date';
  }

  @override
  String schedulesListNextDueDateAt(Object date, Object distance) {
    return '$date ($distance)';
  }

  @override
  String schedulesListNextDueDistance(Object distance) {
    return '$distance';
  }

  @override
  String get schedulesListNoVehiclesHint =>
      'Add a car in the Garage to plan its services.';

  @override
  String get schedulesListNoVehiclesTitle => 'No cars yet';

  @override
  String get schedulesListOverdue => 'Overdue';

  @override
  String get schedulesStatusDueSoon => 'Due soon';

  @override
  String get schedulesStatusNormal => 'On track';

  @override
  String get schedulesStatusOverdue => 'Overdue';

  @override
  String get schedulesTemplatesAirFilter => 'Air Filter';

  @override
  String get schedulesTemplatesBattery => 'Battery';

  @override
  String get schedulesTemplatesBrakeFluid => 'Brake Fluid';

  @override
  String get schedulesTemplatesBrakePads => 'Brake Pads';

  @override
  String get schedulesTemplatesCabinFilter => 'Cabin Filter';

  @override
  String get schedulesTemplatesCoolant => 'Coolant';

  @override
  String get schedulesTemplatesCustom => 'Custom';

  @override
  String get schedulesTemplatesFuelFilter => 'Fuel Filter';

  @override
  String get schedulesTemplatesOilChange => 'Oil Change';

  @override
  String get schedulesTemplatesSparkPlugs => 'Spark Plugs';

  @override
  String get schedulesTemplatesTimingBelt => 'Timing Belt';

  @override
  String get schedulesTemplatesTireReplacement => 'Tire Replacement';

  @override
  String get schedulesTemplatesTireRotation => 'Tire Rotation';

  @override
  String get schedulesTemplatesTransmissionOil => 'Transmission Oil';

  @override
  String get schedulesTitle => 'Service schedules';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAdsAdvertisement => 'Advertisement';

  @override
  String get settingsAdsPrivacyOptions => 'Ad privacy choices';

  @override
  String get settingsClose => 'Close';

  @override
  String get settingsCurrencyAddCustom => 'Add custom currency';

  @override
  String get settingsCurrencyCode => 'Code';

  @override
  String get settingsCurrencyCodePlaceholder => 'e.g. RUB';

  @override
  String get settingsCurrencyCodeRequired => 'Enter a currency code.';

  @override
  String get settingsCurrencyCustom => 'Custom';

  @override
  String get settingsCurrencyEditCustom => 'Edit custom currency';

  @override
  String get settingsCurrencyLabel => 'Currency';

  @override
  String get settingsCurrencySymbol => 'Symbol';

  @override
  String get settingsCurrencySymbolPlaceholder => 'e.g. ₽';

  @override
  String get settingsCurrencySymbolRequired => 'Enter a currency symbol.';

  @override
  String get settingsCurrencyTitle => 'Currency';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsDateFormatLabel => 'Date format';

  @override
  String get settingsDateFormatTitle => 'Date format';

  @override
  String get settingsDecimalsDisplayDigits => 'Display decimal digits';

  @override
  String get settingsDecimalsDisplayDigitsHint => 'Show cents in amounts';

  @override
  String get settingsDecimalsThreeDigits => 'Show three decimal digits';

  @override
  String get settingsDecimalsThreeDigitsHint =>
      'Fuel prices display with three decimals';

  @override
  String get settingsDisabled => 'Disabled';

  @override
  String get settingsEfficiencyLabel => 'Fuel efficiency';

  @override
  String get settingsEfficiencyTitle => 'Fuel efficiency';

  @override
  String get settingsEnabled => 'Enabled';

  @override
  String settingsExample(Object example) {
    return 'Example: $example';
  }

  @override
  String get settingsExampleTitle => 'Example';

  @override
  String get settingsFillUnitsGallonImperial => 'Gallon Imperial';

  @override
  String get settingsFillUnitsGallonUs => 'Gallon US';

  @override
  String get settingsFillUnitsGge => 'GGE';

  @override
  String get settingsFillUnitsKg => 'Weight (kg)';

  @override
  String get settingsFillUnitsLabel => 'Fill-up units';

  @override
  String get settingsFillUnitsLiter => 'Liter';

  @override
  String get settingsFillUnitsM3 => 'Cubic meter (m³)';

  @override
  String get settingsFillUnitsTitle => 'Fill-up units';

  @override
  String get settingsFormats => 'Formats';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsLanguageArabic => 'Arabic';

  @override
  String get settingsLanguageDescription =>
      'Applies immediately. Layout direction follows the language.';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageRestartNote =>
      'Switching to or from Arabic also mirrors the layout; it applies fully after the app reloads.';

  @override
  String get settingsLanguageRussian => 'Russian';

  @override
  String get settingsLanguageSelect => 'Select language';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsManage => 'Manage';

  @override
  String get settingsMore => 'More';

  @override
  String get settingsOdometerDefault => 'Default';

  @override
  String get settingsOdometerHint =>
      'The odometer unit is saved with each car. Change it inside a car when adding or editing it.';

  @override
  String get settingsOdometerLabel => 'Odometer';

  @override
  String get settingsProActive => 'Pro is active';

  @override
  String get settingsProAnnual => 'Annual';

  @override
  String get settingsProError =>
      'Purchases could not be loaded. Check your connection and try again.';

  @override
  String get settingsProFeatures =>
      'No ads · Unlimited vehicles and machines · Data import and export';

  @override
  String get settingsProFreeLimit =>
      'Free includes one vehicle or machine. Existing records remain accessible.';

  @override
  String get settingsProLoading => 'Loading purchases';

  @override
  String get settingsProManage => 'Manage subscription';

  @override
  String get settingsProMonthly => 'Monthly';

  @override
  String get settingsProNothingToRestore =>
      'No active Pro subscription found for this Google Play account.';

  @override
  String get settingsProPrivacy => 'Privacy policy';

  @override
  String get settingsProRenewal =>
      'Subscriptions renew automatically unless cancelled in Google Play. You can cancel at any time; access continues until the end of the paid period. Your price and billing period are shown above and confirmed by Google Play before purchase.';

  @override
  String get settingsProRestore => 'Restore purchases';

  @override
  String get settingsProRestored => 'Purchases restored. Pro is active.';

  @override
  String get settingsProRetry => 'Try again';

  @override
  String get settingsProSubscribe => 'Subscribe';

  @override
  String get settingsProUnavailable =>
      'Plans are currently unavailable. Please try again later.';

  @override
  String get settingsProUpgrade => 'Upgrade to Pro';

  @override
  String get settingsProWeekly => 'Weekly';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String settingsRemindersSectionAdvanceHint(Object value, Object unit) {
    return 'Show reminders $value $unit before they are due.';
  }

  @override
  String settingsRemindersSectionAdvanceNotice(Object unit) {
    return 'Advance notice ($unit)';
  }

  @override
  String get settingsRemindersSectionAdvancePlaceholder => 'e.g. 500';

  @override
  String get settingsRemindersSectionBestTime => 'Best time for notifications';

  @override
  String get settingsRemindersSectionBestTimeHint =>
      'Notifications are sent at this time (24-hour format).';

  @override
  String get settingsRemindersSectionGasStation => 'Gas station notifications';

  @override
  String get settingsRemindersSectionGasStationHint =>
      'Saves your preference for gas station alerts. Nearby-station detection and alerts are not available yet.';

  @override
  String get settingsRemindersSectionRefueling => 'Refueling notifications';

  @override
  String settingsRemindersSectionRefuelingBody(Object vehicle, Object days) {
    return 'No refueling has been logged for $vehicle for $days days. If you refueled, add it to your log.';
  }

  @override
  String get settingsRemindersSectionRefuelingHint =>
      'Reminds you to log a refueling after 7 days without an entry, at your chosen notification time.';

  @override
  String get settingsRemindersSectionRefuelingTitle =>
      'Time to log a refueling';

  @override
  String get settingsRemindersSectionTirePressure =>
      'Tire pressure notifications';

  @override
  String get settingsRowsAboutMessage =>
      'Track fuel, expenses and maintenance for your cars.';

  @override
  String get settingsRowsAboutVehico => 'About myMovo';

  @override
  String get settingsRowsAppAssets => 'Application assets';

  @override
  String get settingsRowsAppAssetsHint => 'Manage lists used when logging';

  @override
  String get settingsRowsChecklists => 'Checklists';

  @override
  String get settingsRowsChecklistsHint => 'Templates and filled checklists';

  @override
  String get settingsRowsExportData => 'Back up and restore';

  @override
  String get settingsRowsExportDataHint =>
      'Save or restore everything in one file';

  @override
  String get settingsRowsFleetAnalytics => 'Fleet analytics';

  @override
  String get settingsRowsFleetAnalyticsHint =>
      'EV charging, battery, hour-meter and driver reports';

  @override
  String get settingsRowsLinkCopied =>
      'App link copied. Paste it into a message.';

  @override
  String get settingsRowsManageCars => 'Manage cars';

  @override
  String get settingsRowsManageCarsHint => 'Add, edit or remove vehicles';

  @override
  String get settingsRowsReminderSettings => 'Reminder settings';

  @override
  String get settingsRowsReminderSettingsHint => 'Intervals and notifications';

  @override
  String get settingsRowsServiceHistory => 'Service history';

  @override
  String get settingsRowsServiceHistoryHint => 'Maintenance records';

  @override
  String get settingsRowsSettings => 'Settings';

  @override
  String get settingsRowsSettingsHint => 'Formats, units and reminders';

  @override
  String get settingsRowsShareApp => 'Share app';

  @override
  String get settingsRowsShareAppHint => 'Share myMovo with friends';

  @override
  String get settingsRowsShareFailed =>
      'Could not share the app. Please try again.';

  @override
  String get settingsRowsShareMessage => 'Track your vehicle with myMovo.';

  @override
  String settingsRowsVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get settingsThemeAuto => 'Auto';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsUnits => 'Units';

  @override
  String get settingsVehicle => 'Vehicle';

  @override
  String get vehiclesAddCar => 'Add car';

  @override
  String get vehiclesAddVehicle => 'Add Vehicle';

  @override
  String get vehiclesCars => 'Cars';

  @override
  String get vehiclesDashboardAllCaughtUp => 'All caught up';

  @override
  String get vehiclesDashboardAllNormal => 'Reminders on track';

  @override
  String get vehiclesDashboardAway => 'away';

  @override
  String get vehiclesDashboardChargeReadingsNeeded =>
      'Needs two charging records with odometer readings';

  @override
  String get vehiclesDashboardChargingConsumption => 'Charging consumption';

  @override
  String get vehiclesDashboardChargingEstimate =>
      'Estimate · includes charging losses and all driving';

  @override
  String get vehiclesDashboardChecklistHint => 'Pre-trip, fuel stop and more';

  @override
  String vehiclesDashboardChecklists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Checklists ($count)',
      one: 'Checklist ($count)',
    );
    return '$_temp0';
  }

  @override
  String vehiclesDashboardDueOn(Object date) {
    return 'Due $date';
  }

  @override
  String vehiclesDashboardDueSoon(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders due soon',
      one: '$count reminder due soon',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesDashboardEfficiency => 'Efficiency';

  @override
  String get vehiclesDashboardEfficiencyEstimate =>
      'Estimated between fill-ups';

  @override
  String get vehiclesDashboardEfficiencyMissing =>
      'Needs two readings with fuel or energy recorded';

  @override
  String get vehiclesDashboardFiltered => 'filtered';

  @override
  String get vehiclesDashboardFirstFillUp => 'Log your first fill-up';

  @override
  String get vehiclesDashboardFullTankInterval => 'Full-tank interval';

  @override
  String get vehiclesDashboardFullTanksNeeded =>
      'Needs two full-tank records with odometer readings';

  @override
  String get vehiclesDashboardHybridFuel => 'Fuel consumption';

  @override
  String vehiclesDashboardInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'in $count day',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesDashboardIncludesElectric => 'Includes electric driving';

  @override
  String get vehiclesDashboardLastReading => 'Last known reading';

  @override
  String get vehiclesDashboardLastTank => 'last tank';

  @override
  String get vehiclesDashboardLogFuel => 'Log fuel';

  @override
  String get vehiclesDashboardMarkAsDone => 'Mark as done';

  @override
  String get vehiclesDashboardNextRefueling => 'Next refueling';

  @override
  String get vehiclesDashboardNextService => 'Next service';

  @override
  String get vehiclesDashboardNoActivity => 'No activity yet';

  @override
  String get vehiclesDashboardNoActivityHint =>
      'Log your first fill-up to see it here.';

  @override
  String get vehiclesDashboardOdometer => 'Odometer';

  @override
  String vehiclesDashboardOverdue(Object due) {
    return 'Overdue · $due';
  }

  @override
  String vehiclesDashboardOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue reminders',
      one: '$count overdue reminder',
    );
    return '$_temp0';
  }

  @override
  String get vehiclesDashboardRecentActivity => 'Recent activity';

  @override
  String vehiclesDashboardRefuelBy(Object date) {
    return 'Next fill $date';
  }

  @override
  String get vehiclesDashboardReminders => 'Reminders';

  @override
  String vehiclesDashboardResults(int count) {
    return 'Results ($count)';
  }

  @override
  String get vehiclesDashboardSpend => 'Spend';

  @override
  String get vehiclesDashboardStartChecklist => 'Start a checklist';

  @override
  String get vehiclesDashboardThisMonth => 'this month';

  @override
  String get vehiclesDashboardToNextFill => 'to next fill';

  @override
  String get vehiclesDashboardToday => 'Today';

  @override
  String get vehiclesDashboardVehicleHealth => 'Vehicle health';

  @override
  String get vehiclesDashboardViewAll => 'View all';

  @override
  String get vehiclesDashboardVsAvg => 'vs avg';

  @override
  String get vehiclesDashboardVsLastMonth => 'vs last month';

  @override
  String get vehiclesDashboardYesterday => 'Yesterday';

  @override
  String get vehiclesDeleteAllRecords => 'Delete vehicle and records';

  @override
  String get vehiclesDeleteConfirmAgain => 'This vehicle has saved records';

  @override
  String get vehiclesDeleteFailed =>
      'Could not delete the vehicle. Please try again.';

  @override
  String vehiclesDeleteFirstPrompt(Object name) {
    return 'Delete \"$name\"? This permanently removes the vehicle and its related data.';
  }

  @override
  String get vehiclesDeleteIrreversible =>
      'This cannot be undone. Cancel to keep the vehicle and its records.';

  @override
  String get vehiclesDeleteVehicle => 'Delete vehicle';

  @override
  String vehiclesDeleteVehicleMessage(Object name) {
    return 'Delete \"$name\"? This also removes all of its fuel logs and expenses.';
  }

  @override
  String vehiclesDeleteWithRecords(Object name, int count) {
    return '\"$name\" has $count saved records, including logs, reminders, policies or service schedules. Delete the vehicle and these records?';
  }

  @override
  String get vehiclesDetailActive => 'Active';

  @override
  String get vehiclesDetailAdblueSystem => 'AdBlue / DEF system';

  @override
  String get vehiclesDetailAdded => 'Added';

  @override
  String get vehiclesDetailDelete => 'Delete';

  @override
  String get vehiclesDetailEdit => 'Edit';

  @override
  String get vehiclesDetailFuelType => 'Fuel type';

  @override
  String get vehiclesDetailGarage => 'Garage';

  @override
  String get vehiclesDetailMake => 'Make';

  @override
  String get vehiclesDetailModel => 'Model';

  @override
  String get vehiclesDetailOdometer => 'Odometer';

  @override
  String get vehiclesDetailPlate => 'Plate';

  @override
  String get vehiclesDetailYear => 'Year';

  @override
  String get vehiclesDropdownAddCar => 'Add car';

  @override
  String get vehiclesDropdownGoToGarage => 'Go to Garage';

  @override
  String get vehiclesDropdownNoPlate => 'No plate';

  @override
  String get vehiclesDropdownSearchCars => 'Search cars…';

  @override
  String get vehiclesDropdownSelectVehicle => 'Select vehicle';

  @override
  String get vehiclesDropdownYourCars => 'Your cars';

  @override
  String get vehiclesEditVehicle => 'Edit Vehicle';

  @override
  String get vehiclesEmptyGarageDescription =>
      'Add your first car to start tracking fuel, expenses and services.';

  @override
  String get vehiclesEmptyGarageTitle => 'Add your first car in myMovo.';

  @override
  String get vehiclesFirstVehicleAction => 'Add vehicle';

  @override
  String get vehiclesFirstVehicleHint =>
      'Start tracking fuel, expenses and services in myMovo.';

  @override
  String get vehiclesFirstVehicleTitle => 'Add your first Vehicle';

  @override
  String get vehiclesFormAdblueHint =>
      'Enable a level-check reminder every 3 logs or 30 days. Adjust it in Reminders.';

  @override
  String get vehiclesFormAdblueNo => 'No';

  @override
  String get vehiclesFormAdblueQuestion =>
      'Does this vehicle have an AdBlue/DEF system?';

  @override
  String get vehiclesFormAdblueYes => 'Yes, available';

  @override
  String get vehiclesFormAddPhoto => 'Add photo';

  @override
  String get vehiclesFormAddVehicle => 'Add vehicle';

  @override
  String get vehiclesFormCamera => 'Camera';

  @override
  String get vehiclesFormChangePhoto => 'Change photo';

  @override
  String get vehiclesFormCouldNotSavePhoto =>
      'There was a problem saving that image. Please try another one.';

  @override
  String get vehiclesFormFuelType => 'Fuel type';

  @override
  String get vehiclesFormFuelTypeRequired =>
      'Select a fuel type before saving this vehicle.';

  @override
  String get vehiclesFormInitialReadingHint =>
      'Initial reading — updates automatically with your latest record';

  @override
  String get vehiclesFormLibrary => 'Library';

  @override
  String get vehiclesFormLockedOdometer =>
      'Locked — odometer is driven by log records. Use Add Reading or edit a record to change it.';

  @override
  String get vehiclesFormMake => 'Make';

  @override
  String get vehiclesFormMakePlaceholder => 'e.g. Toyota';

  @override
  String get vehiclesFormMakeRequired => 'Make is required.';

  @override
  String get vehiclesFormModel => 'Model';

  @override
  String get vehiclesFormModelPlaceholder => 'e.g. Corolla';

  @override
  String get vehiclesFormModelRequired => 'Model is required.';

  @override
  String get vehiclesFormName => 'Name (optional)';

  @override
  String get vehiclesFormNamePlaceholder => 'e.g. My Daily Car';

  @override
  String vehiclesFormOdometer(Object unit) {
    return 'Odometer ($unit)';
  }

  @override
  String get vehiclesFormOdometerPlaceholder => 'e.g. 45000';

  @override
  String get vehiclesFormOdometerUnit => 'Odometer unit';

  @override
  String get vehiclesFormPhotoCameraAccess =>
      'Camera access is needed to take a vehicle photo.';

  @override
  String get vehiclesFormPhotoLibraryAccess =>
      'Photo access is needed to add a vehicle photo.';

  @override
  String get vehiclesFormPlate => 'Plate';

  @override
  String get vehiclesFormPlatePlaceholder => 'e.g. ABC-1234';

  @override
  String get vehiclesFormPluginHybrid => 'Plug-in hybrid';

  @override
  String get vehiclesFormPluginHybridHint => 'Can be charged with electricity';

  @override
  String get vehiclesFormRemovePhoto => 'Remove photo';

  @override
  String get vehiclesFormSaveChanges => 'Save changes';

  @override
  String get vehiclesFormUnitHrs => 'hrs';

  @override
  String get vehiclesFormUnitKm => 'km';

  @override
  String get vehiclesFormUnitMi => 'mi';

  @override
  String get vehiclesFormVehicleType => 'Vehicle type';

  @override
  String get vehiclesFormYear => 'Year';

  @override
  String get vehiclesFormYearPlaceholder => 'e.g. 2020';

  @override
  String get vehiclesFuelTypeOptionCNG => 'CNG';

  @override
  String get vehiclesFuelTypeOptionDEF => 'DEF';

  @override
  String get vehiclesFuelTypeOptionDiesel => 'Diesel';

  @override
  String get vehiclesFuelTypeOptionElectric => 'Electric';

  @override
  String get vehiclesFuelTypeOptionGasoline => 'Gasoline';

  @override
  String get vehiclesFuelTypeOptionHybrid => 'Hybrid';

  @override
  String get vehiclesFuelTypeOptionHybridDiesel => 'Hybrid Diesel';

  @override
  String get vehiclesFuelTypeOptionHybridGasoline => 'Hybrid Gasoline';

  @override
  String get vehiclesFuelTypeOptionHydrogen => 'Hydrogen';

  @override
  String get vehiclesFuelTypeOptionLPG => 'LPG';

  @override
  String get vehiclesGarage => 'Garage';

  @override
  String get vehiclesGarageActionsView => 'View';

  @override
  String get vehiclesGarageLoadFailed =>
      'Could not load your garage. Please try again.';

  @override
  String get vehiclesInactiveLoggingEnable => 'Enable Vehicle';

  @override
  String vehiclesInactiveLoggingMessage(Object name) {
    return '$name is inactive. Enable it to continue adding this record, or close without saving.';
  }

  @override
  String get vehiclesInactiveLoggingMissing =>
      'This vehicle no longer exists. Close this form and select another vehicle.';

  @override
  String get vehiclesInactiveLoggingTitle => 'Vehicle is inactive';

  @override
  String get vehiclesNoCarsDescription =>
      'Add your first car to start tracking.';

  @override
  String get vehiclesNoCarsTitle => 'No cars yet';

  @override
  String get vehiclesRemoveCar => 'Remove car';

  @override
  String vehiclesRemoveCarMessage(Object name) {
    return 'Remove \"$name\"? This deletes all of its fuel logs, expenses and service records.';
  }

  @override
  String vehiclesServiceDue(Object vehicle, Object date) {
    return 'Service for $vehicle is due on $date';
  }

  @override
  String get vehiclesStatusActive => 'Active';

  @override
  String get vehiclesStatusInactive => 'Inactive';

  @override
  String get vehiclesStatusMaintenance => 'In maintenance';

  @override
  String get vehiclesTypeAirplane => 'Airplane';

  @override
  String get vehiclesTypeBoat => 'Boat';

  @override
  String get vehiclesTypeBus => 'Bus';

  @override
  String get vehiclesTypeCar => 'Car';

  @override
  String get vehiclesTypeGenerator => 'Generator';

  @override
  String get vehiclesTypeMotorcycle => 'Motorcycle';

  @override
  String get vehiclesTypeOther => 'Other';

  @override
  String get vehiclesTypeTractor => 'Tractor';

  @override
  String get vehiclesTypeTruck => 'Truck';

  @override
  String get vehiclesVehicleFallback => 'Vehicle';

  @override
  String get vehiclesWidgetUnavailable =>
      'This vehicle is no longer available. Choose another car in the widget settings.';

  @override
  String get commonError => 'Error';

  @override
  String get settingsColorThemeTitle => 'Colour theme';

  @override
  String get settingsColorThemeClassic => 'Classic';

  @override
  String get settingsColorThemeHint =>
      'Pick the colours the app uses. Light and dark follow the Theme setting.';

  @override
  String get settingsColorThemeLocked => 'Colour themes come with Pro.';

  @override
  String get settingsColorThemeTeal => 'Teal';

  @override
  String get settingsColorThemeRoadBlue => 'Road-sign blue';

  @override
  String get settingsColorThemeAsphalt => 'Asphalt';

  @override
  String get settingsColorThemeRacing => 'Racing green';

  @override
  String get settingsColorThemePlum => 'Plum';

  @override
  String get statusNothingDue => 'Nothing due';

  @override
  String statusOverdueCount(int count) {
    return '$count overdue';
  }

  @override
  String statusDueSoonCount(int count) {
    return '$count due soon';
  }

  @override
  String statusOnTrackCount(int count) {
    return '$count on track';
  }

  @override
  String get settingsRowsFormats => 'Formats and units';

  @override
  String reportsAnswerLoss(String amount) {
    return 'You spent $amount more than you earned.';
  }

  @override
  String reportsAnswerProfit(String amount) {
    return 'You earned $amount more than you spent.';
  }

  @override
  String get reportsAnswerEven => 'Income and costs are even.';

  @override
  String odometerPadSince(String distance) {
    return '$distance since the last reading';
  }

  @override
  String get odometerPadDeleteDigit => 'Delete digit';

  @override
  String maintenanceTotalYear(String amount) {
    return '$amount in 12 months';
  }

  @override
  String garageDistanceThisMonth(String distance) {
    return '$distance this month';
  }

  @override
  String garageSpentIn(String month) {
    return 'Spent in $month';
  }

  @override
  String garageRecordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '$count record',
    );
    return '$_temp0';
  }

  @override
  String get garageFuelUse => 'Fuel use';

  @override
  String get expenseFormWhatFor => 'What was it for?';

  @override
  String get expenseFormNewType => '+ New type';

  @override
  String get serviceFormWorkDone => 'Work done';

  @override
  String get readingFormQuestion => 'What does the odometer say?';

  @override
  String get readingFormQuestionHours => 'What does the hour meter say?';

  @override
  String readingFormMoreThanLast(String distance) {
    return '$distance more than last time';
  }

  @override
  String get vehiclesDetailAddReading => 'Add reading';

  @override
  String get vehiclesDetailActiveHint =>
      'Inactive vehicles keep their records but can\'t take new ones.';

  @override
  String get vehiclesCarsTapToEdit => 'Tap a car to edit it.';

  @override
  String get vehiclesCarsDeleteNote =>
      'Removing a car also deletes its logs, reminders and other records.';

  @override
  String get maintenanceFleetWhoEarned => 'Who earned, who spent';

  @override
  String get schedulesFormWhicheverFirst => 'Whichever comes first';

  @override
  String maintenanceChecklistsToGo(int count) {
    return '$count to go';
  }

  @override
  String get maintenanceChecklistsSavedAsYouTick => 'Saved as you tick.';

  @override
  String get logsSwipeToDelete => 'Swipe a row to delete it.';

  @override
  String get insuranceListPastPolicies => 'Past policies';

  @override
  String get insuranceListPerYear => 'a year';

  @override
  String get maintenanceUsersWhatRolesCan => 'What each role can do';

  @override
  String backupLastBackup(String when) {
    return 'Last backup $when';
  }

  @override
  String get backupNoneYet => 'No backup on this phone yet';

  @override
  String reportsBiggestShare(String name) {
    return '$name was the biggest share.';
  }

  @override
  String get settingsProHeadline => 'Pro, for every vehicle you run.';

  @override
  String get settingsProBilledYearly => 'Billed once a year';

  @override
  String get settingsProBilledMonthly => 'Billed every month';

  @override
  String get settingsProBilledWeekly => 'Billed every week';

  @override
  String get reportsBudgetTitle => 'Budget';

  @override
  String reportsBudgetLeft(String left, String budget) {
    return '$left left of your $budget budget.';
  }

  @override
  String reportsBudgetOver(String over, String budget) {
    return '$over over your $budget budget.';
  }

  @override
  String reportsBudgetSpent(String amount) {
    return '$amount spent';
  }

  @override
  String reportsBudgetPerMonth(String amount, int months) {
    return '$amount a month × $months months';
  }

  @override
  String get reportsBudgetEmpty =>
      'Set a monthly budget to see how your spending compares.';

  @override
  String get reportsBudgetSet => 'Set budget';

  @override
  String get reportsBudgetMonthly => 'Monthly budget';

  @override
  String get reportsBudgetHint =>
      'Costs (fuel, expenses and services) of the vehicles in a report are compared with this amount for each month.';

  @override
  String get reportsBudgetNotSet => 'Not set';

  @override
  String get logViewShareExpense => 'Share expense';

  @override
  String get logViewShareFailed => 'Couldn\'t open sharing. Try again.';

  @override
  String shareExpensePaidAt(
    String amount,
    String place,
    String date,
    String category,
  ) {
    return 'Paid $amount at $place on $date, category: $category';
  }

  @override
  String shareExpensePaid(String amount, String date, String category) {
    return 'Paid $amount on $date, category: $category';
  }

  @override
  String shareIncomeReceived(String amount, String date, String category) {
    return 'Received $amount on $date, category: $category';
  }

  @override
  String get logViewShareIncome => 'Share income';

  @override
  String get logViewShareFuel => 'Share fill-up';

  @override
  String get logViewShareService => 'Share service';
}
