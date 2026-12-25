import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('es'),
    Locale('ru'),
  ];

  /// Legacy key: about.footer
  ///
  /// In en, this message translates to:
  /// **'myMovo works offline. Export a backup at any time to keep your own copy of your data.'**
  String get aboutFooter;

  /// Legacy key: about.highlights.local.body
  ///
  /// In en, this message translates to:
  /// **'Vehicles, fuel, expenses, service records, reminders and photos are written to the private storage of the app on this device.'**
  String get aboutHighlightsLocalBody;

  /// Legacy key: about.highlights.local.title
  ///
  /// In en, this message translates to:
  /// **'Stored only on your device'**
  String get aboutHighlightsLocalTitle;

  /// Legacy key: about.highlights.noAccounts.body
  ///
  /// In en, this message translates to:
  /// **'No e-mail address, phone number or password is needed, so there is no personal profile that could be exposed.'**
  String get aboutHighlightsNoAccountsBody;

  /// Legacy key: about.highlights.noAccounts.title
  ///
  /// In en, this message translates to:
  /// **'No account, no sign-up'**
  String get aboutHighlightsNoAccountsTitle;

  /// Legacy key: about.highlights.noCollection.body
  ///
  /// In en, this message translates to:
  /// **'The developer does not receive your database, photos or backup files. Google AdMob processes advertising-related device, network and interaction data as described under Advertising and privacy.'**
  String get aboutHighlightsNoCollectionBody;

  /// Legacy key: about.highlights.noCollection.title
  ///
  /// In en, this message translates to:
  /// **'The developer collects nothing'**
  String get aboutHighlightsNoCollectionTitle;

  /// Legacy key: about.highlights.noTracking.body
  ///
  /// In en, this message translates to:
  /// **'The Android app uses Google AdMob to show non-personalized ads. Google may process IP addresses, device or advertising identifiers, ad interactions and diagnostics to deliver ads, measure performance and prevent fraud, according to your privacy choices. Vehicle records, plates, routes, photos and backup files are not supplied to AdMob. Consent is requested where required before ads are initialized. You can reopen Ad privacy choices in Settings when available. Google privacy policy: https://policies.google.com/privacy'**
  String get aboutHighlightsNoTrackingBody;

  /// Legacy key: about.highlights.noTracking.title
  ///
  /// In en, this message translates to:
  /// **'Advertising and privacy'**
  String get aboutHighlightsNoTrackingTitle;

  /// Legacy key: about.highlightsIntro
  ///
  /// In en, this message translates to:
  /// **'Your vehicle records stay on this device. Android advertising uses Google services separately; your vehicle records are not sent to AdMob.'**
  String get aboutHighlightsIntro;

  /// Legacy key: about.policy.effectiveDate
  ///
  /// In en, this message translates to:
  /// **'Effective date: 6 November 2026'**
  String get aboutPolicyEffectiveDate;

  /// Legacy key: about.policy.intro
  ///
  /// In en, this message translates to:
  /// **'This policy describes local vehicle data and the Google AdMob advertising service used by the Android app.'**
  String get aboutPolicyIntro;

  /// Legacy key: about.policy.sections.access.body
  ///
  /// In en, this message translates to:
  /// **'Only what you give it, and only when you act: local storage to save your records; the notification system, so the reminders you set up can appear; the camera or photo library when you add a photo; and the clipboard when you use the share action on a report, which copies the report text you asked to share. No permission is required to use the core features of the app.'**
  String get aboutPolicySectionsAccessBody;

  /// Legacy key: about.policy.sections.access.title
  ///
  /// In en, this message translates to:
  /// **'What the app can access'**
  String get aboutPolicySectionsAccessTitle;

  /// Legacy key: about.policy.sections.backups.body
  ///
  /// In en, this message translates to:
  /// **'An export is a single encrypted file that you choose where to save, in your device\'s files or in your browser\'s downloads. You can protect it with a password: the file is encrypted with AES-256-GCM and the key is derived from your password with PBKDF2-HMAC-SHA256 using 600,000 iterations. The developer has no copy of it, cannot open it and cannot recover a password you forget.'**
  String get aboutPolicySectionsBackupsBody;

  /// Legacy key: about.policy.sections.backups.title
  ///
  /// In en, this message translates to:
  /// **'Backups and exports'**
  String get aboutPolicySectionsBackupsTitle;

  /// Legacy key: about.policy.sections.changes.body
  ///
  /// In en, this message translates to:
  /// **'If a future version changes how data is handled, this text is updated together with the app and the effective date above changes. A version that started transmitting your data would be a different product, and would not be shipped quietly as a small update.'**
  String get aboutPolicySectionsChangesBody;

  /// Legacy key: about.policy.sections.changes.title
  ///
  /// In en, this message translates to:
  /// **'Changes to this policy'**
  String get aboutPolicySectionsChangesTitle;

  /// Legacy key: about.policy.sections.children.body
  ///
  /// In en, this message translates to:
  /// **'myMovo is a general-purpose vehicle log and does not knowingly collect personal data from anyone, including children, because it does not collect personal data at all.'**
  String get aboutPolicySectionsChildrenBody;

  /// Legacy key: about.policy.sections.children.title
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get aboutPolicySectionsChildrenTitle;

  /// Legacy key: about.policy.sections.collection.body
  ///
  /// In en, this message translates to:
  /// **'The developer does not receive your database, photos or backup files. Google AdMob processes advertising-related device, network and interaction data as described under Advertising and privacy.'**
  String get aboutPolicySectionsCollectionBody;

  /// Legacy key: about.policy.sections.collection.title
  ///
  /// In en, this message translates to:
  /// **'What the developer collects'**
  String get aboutPolicySectionsCollectionTitle;

  /// Legacy key: about.policy.sections.deletion.body
  ///
  /// In en, this message translates to:
  /// **'You can delete any record, list, checklist or vehicle from inside the app. Uninstalling the app removes its private storage. In a browser, clearing site data removes everything the app has stored. Exported backup files are ordinary files, so delete them from your device or downloads folder whenever you want.'**
  String get aboutPolicySectionsDeletionBody;

  /// Legacy key: about.policy.sections.deletion.title
  ///
  /// In en, this message translates to:
  /// **'Deleting your data'**
  String get aboutPolicySectionsDeletionTitle;

  /// Legacy key: about.policy.sections.multiDevice.body
  ///
  /// In en, this message translates to:
  /// **'Because there is no account and no server, data does not sync automatically between devices or browsers. To move your data, export a backup on one device and restore it on the other. Keep the password safe: without it the file cannot be opened by anyone, including you.'**
  String get aboutPolicySectionsMultiDeviceBody;

  /// Legacy key: about.policy.sections.multiDevice.title
  ///
  /// In en, this message translates to:
  /// **'Devices and transfers'**
  String get aboutPolicySectionsMultiDeviceTitle;

  /// Legacy key: about.policy.sections.noTracking.body
  ///
  /// In en, this message translates to:
  /// **'The Android app uses Google AdMob to show non-personalized ads. Google may process IP addresses, device or advertising identifiers, ad interactions and diagnostics to deliver ads, measure performance and prevent fraud, according to your privacy choices. Vehicle records, plates, routes, photos and backup files are not supplied to AdMob. Consent is requested where required before ads are initialized. You can reopen Ad privacy choices in Settings when available. Google privacy policy: https://policies.google.com/privacy'**
  String get aboutPolicySectionsNoTrackingBody;

  /// Legacy key: about.policy.sections.noTracking.title
  ///
  /// In en, this message translates to:
  /// **'Advertising and privacy'**
  String get aboutPolicySectionsNoTrackingTitle;

  /// Legacy key: about.policy.sections.notifications.body
  ///
  /// In en, this message translates to:
  /// **'Reminders are stored in your local database, and notifications are scheduled on your device by the operating system. Notification text comes from the reminders you created. Nothing is sent to a server, and switching notifications off in your device settings does not affect the rest of the app.'**
  String get aboutPolicySectionsNotificationsBody;

  /// Legacy key: about.policy.sections.notifications.title
  ///
  /// In en, this message translates to:
  /// **'Reminders and notifications'**
  String get aboutPolicySectionsNotificationsTitle;

  /// Legacy key: about.policy.sections.permissions.body
  ///
  /// In en, this message translates to:
  /// **'Notification permission is optional and is requested so reminders can appear. Camera and photo access are requested only when you add a photo. You can revoke any permission in your device settings at any time; the app keeps working, with only the affected feature disabled.'**
  String get aboutPolicySectionsPermissionsBody;

  /// Legacy key: about.policy.sections.permissions.title
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get aboutPolicySectionsPermissionsTitle;

  /// Legacy key: about.policy.sections.photos.body
  ///
  /// In en, this message translates to:
  /// **'Photos you attach are read from your device, stored in the app\'s private storage and referenced from your records. They are never uploaded. Deleting the record or uninstalling the app removes them.'**
  String get aboutPolicySectionsPhotosBody;

  /// Legacy key: about.policy.sections.photos.title
  ///
  /// In en, this message translates to:
  /// **'Photos and attachments'**
  String get aboutPolicySectionsPhotosTitle;

  /// Legacy key: about.policy.sections.purchases.body
  ///
  /// In en, this message translates to:
  /// **'Google Play processes subscriptions. RevenueCat validates purchases and receives an anonymous app user identifier, purchase history, subscription status and technical device information. Your vehicle records, photos, app-lock PIN and backup contents are not sent to RevenueCat. Purchases can be restored with the same Google Play account. Manage or cancel your subscription in Google Play.'**
  String get aboutPolicySectionsPurchasesBody;

  /// Legacy key: about.policy.sections.purchases.title
  ///
  /// In en, this message translates to:
  /// **'Pro purchases'**
  String get aboutPolicySectionsPurchasesTitle;

  /// Legacy key: about.policy.sections.summary.body
  ///
  /// In en, this message translates to:
  /// **'Vehicle records, fuel logs, expenses, income, service records, readings, routes, reminders, checklists, photos and documents are stored locally. The app has no backend for these records. The Android app can display Google AdMob ads, which use an internet connection and process advertising-related data separately.'**
  String get aboutPolicySectionsSummaryBody;

  /// Legacy key: about.policy.sections.summary.title
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get aboutPolicySectionsSummaryTitle;

  /// Legacy key: about.policy.sections.where.body
  ///
  /// In en, this message translates to:
  /// **'Records are kept in a local SQLite database called vehico.db inside the app\'s private storage. Your language choice and app preferences are kept in the device\'s local key–value storage (AsyncStorage on mobile, browser local storage on the web). Vehicle photos and exported backup files are written to the app\'s private documents folder; on the web, backup files are kept in the browser\'s IndexedDB. Because storage is local, opening the web version in a different browser or profile starts with an empty app.'**
  String get aboutPolicySectionsWhereBody;

  /// Legacy key: about.policy.sections.where.title
  ///
  /// In en, this message translates to:
  /// **'Where your data is stored'**
  String get aboutPolicySectionsWhereTitle;

  /// Legacy key: about.policy.title
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPolicyTitle;

  /// Legacy key: about.rows.privacyPolicy
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutRowsPrivacyPolicy;

  /// Legacy key: about.rows.privacyPolicyHint
  ///
  /// In en, this message translates to:
  /// **'Read what is stored, where, and what is never collected'**
  String get aboutRowsPrivacyPolicyHint;

  /// Legacy key: about.sections.privacy
  ///
  /// In en, this message translates to:
  /// **'Your privacy'**
  String get aboutSectionsPrivacy;

  /// Legacy key: about.tagline
  ///
  /// In en, this message translates to:
  /// **'Track fuel, expenses and maintenance for your cars.'**
  String get aboutTagline;

  /// Legacy key: about.title
  ///
  /// In en, this message translates to:
  /// **'About myMovo'**
  String get aboutTitle;

  /// Legacy key: auth.account
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get authAccount;

  /// Legacy key: auth.continueAsGuest
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get authContinueAsGuest;

  /// Legacy key: auth.email
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// Legacy key: auth.forgotPassword
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// Legacy key: auth.login
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get authLogin;

  /// Legacy key: auth.logout
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get authLogout;

  /// Legacy key: auth.password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// Legacy key: auth.profile
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get authProfile;

  /// Legacy key: auth.signIn
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// Legacy key: auth.signUp
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authSignUp;

  /// Legacy key: auth.welcome
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get authWelcome;

  /// Legacy key: backup.errors.corrupt_file
  ///
  /// In en, this message translates to:
  /// **'This file is damaged or is not a myMovo backup.'**
  String get backupErrorsCorruptFile;

  /// Legacy key: backup.errors.decrypt_failed
  ///
  /// In en, this message translates to:
  /// **'Wrong password, or the file has been changed since it was created.'**
  String get backupErrorsDecryptFailed;

  /// Legacy key: backup.errors.delete_failed
  ///
  /// In en, this message translates to:
  /// **'Could not delete the backup file. Please try again.'**
  String get backupErrorsDeleteFailed;

  /// Legacy key: backup.errors.empty_password
  ///
  /// In en, this message translates to:
  /// **'Enter a password to encrypt the backup.'**
  String get backupErrorsEmptyPassword;

  /// Legacy key: backup.errors.file_missing
  ///
  /// In en, this message translates to:
  /// **'That file no longer exists.'**
  String get backupErrorsFileMissing;

  /// Legacy key: backup.errors.invalid_schema
  ///
  /// In en, this message translates to:
  /// **'This backup does not contain readable data.'**
  String get backupErrorsInvalidSchema;

  /// Legacy key: backup.errors.password_required
  ///
  /// In en, this message translates to:
  /// **'This backup is encrypted. Enter its password to restore it.'**
  String get backupErrorsPasswordRequired;

  /// Legacy key: backup.errors.restore_failed
  ///
  /// In en, this message translates to:
  /// **'The restore failed and was rolled back. Nothing was changed.'**
  String get backupErrorsRestoreFailed;

  /// Legacy key: backup.errors.share_unavailable
  ///
  /// In en, this message translates to:
  /// **'Sharing is not available on this device. The backup is in the app\'s backup folder.'**
  String get backupErrorsShareUnavailable;

  /// Legacy key: backup.errors.unknown
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get backupErrorsUnknown;

  /// Legacy key: backup.errors.unsupported_version
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer version of myMovo. Update the app before restoring it.'**
  String get backupErrorsUnsupportedVersion;

  /// Legacy key: backup.errors.validation_failed
  ///
  /// In en, this message translates to:
  /// **'This backup failed its safety checks, so nothing was changed.'**
  String get backupErrorsValidationFailed;

  /// Legacy key: backup.errors.weak_iterations
  ///
  /// In en, this message translates to:
  /// **'This backup is protected with an older, weaker password method, so it cannot be opened by this version of the app.'**
  String get backupErrorsWeakIterations;

  /// Legacy key: backup.export.action
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get backupExportAction;

  /// Legacy key: backup.export.encrypted
  ///
  /// In en, this message translates to:
  /// **'Encrypted'**
  String get backupExportEncrypted;

  /// Legacy key: backup.export.encryptedHint
  ///
  /// In en, this message translates to:
  /// **'AES-256 with a password. You will need that password to restore this file.'**
  String get backupExportEncryptedHint;

  /// Legacy key: backup.export.plain
  ///
  /// In en, this message translates to:
  /// **'Not encrypted'**
  String get backupExportPlain;

  /// Legacy key: backup.export.plainHint
  ///
  /// In en, this message translates to:
  /// **'Anyone with this file can read its contents. Keep it somewhere private.'**
  String get backupExportPlainHint;

  /// Legacy key: backup.export.shareTitle
  ///
  /// In en, this message translates to:
  /// **'Share backup'**
  String get backupExportShareTitle;

  /// Legacy key: backup.export.title
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get backupExportTitle;

  /// Legacy key: backup.import.action
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get backupImportAction;

  /// Legacy key: backup.import.appVersion
  ///
  /// In en, this message translates to:
  /// **'App {version}'**
  String backupImportAppVersion(Object version);

  /// Legacy key: backup.import.chooseMode
  ///
  /// In en, this message translates to:
  /// **'Choose how to restore {name}.'**
  String backupImportChooseMode(Object name);

  /// Legacy key: backup.import.confirm
  ///
  /// In en, this message translates to:
  /// **'Restore this file'**
  String get backupImportConfirm;

  /// Legacy key: backup.import.confirmMode
  ///
  /// In en, this message translates to:
  /// **'Confirm restore mode'**
  String get backupImportConfirmMode;

  /// Legacy key: backup.import.continue
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get backupImportContinue;

  /// Legacy key: backup.import.discard
  ///
  /// In en, this message translates to:
  /// **'Choose a different file'**
  String get backupImportDiscard;

  /// Legacy key: backup.import.encryptedHint
  ///
  /// In en, this message translates to:
  /// **'This backup is encrypted. Enter its password to restore it.'**
  String get backupImportEncryptedHint;

  /// Legacy key: backup.import.finalConfirm
  ///
  /// In en, this message translates to:
  /// **'Final confirmation'**
  String get backupImportFinalConfirm;

  /// Legacy key: backup.import.merge
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get backupImportMerge;

  /// Legacy key: backup.import.mergeConfirm
  ///
  /// In en, this message translates to:
  /// **'Merge adds missing records and keeps your current data. A safety backup is created first.'**
  String get backupImportMergeConfirm;

  /// Legacy key: backup.import.mergeHint
  ///
  /// In en, this message translates to:
  /// **'Keep what is here and add anything missing.'**
  String get backupImportMergeHint;

  /// Legacy key: backup.import.replace
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get backupImportReplace;

  /// Legacy key: backup.import.replaceConfirm
  ///
  /// In en, this message translates to:
  /// **'Replace clears your current app data and restores this file. A safety backup is created first.'**
  String get backupImportReplaceConfirm;

  /// Legacy key: backup.import.replaceHint
  ///
  /// In en, this message translates to:
  /// **'Delete everything here and use the file instead.'**
  String get backupImportReplaceHint;

  /// Legacy key: backup.import.replaceWarning
  ///
  /// In en, this message translates to:
  /// **'Replace erases all current data. A safety backup is taken first.'**
  String get backupImportReplaceWarning;

  /// Legacy key: backup.import.title
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupImportTitle;

  /// Legacy key: backup.password.importLabel
  ///
  /// In en, this message translates to:
  /// **'Backup password, if the file is encrypted'**
  String get backupPasswordImportLabel;

  /// Legacy key: backup.password.importPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Password (leave empty if not encrypted)'**
  String get backupPasswordImportPlaceholder;

  /// Legacy key: backup.password.label
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPasswordLabel;

  /// Legacy key: backup.password.placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get backupPasswordPlaceholder;

  /// Legacy key: backup.password.title
  ///
  /// In en, this message translates to:
  /// **'Password required'**
  String get backupPasswordTitle;

  /// Legacy key: backup.saved.deleteFile
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String backupSavedDeleteFile(Object name);

  /// Legacy key: backup.saved.deleteMessage
  ///
  /// In en, this message translates to:
  /// **'Delete {name} from this device? Your current app data will not be changed.'**
  String backupSavedDeleteMessage(Object name);

  /// Legacy key: backup.saved.deleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete backup file?'**
  String get backupSavedDeleteTitle;

  /// Legacy key: backup.saved.restoreFile
  ///
  /// In en, this message translates to:
  /// **'Restore {name}'**
  String backupSavedRestoreFile(Object name);

  /// Legacy key: backup.saved.title
  ///
  /// In en, this message translates to:
  /// **'Backups on this device'**
  String get backupSavedTitle;

  /// Legacy key: backup.status.exported
  ///
  /// In en, this message translates to:
  /// **'Backup created ({size}).'**
  String backupStatusExported(Object size);

  /// Legacy key: backup.status.exportedSaved
  ///
  /// In en, this message translates to:
  /// **'Backup created ({size}) and saved as {name}.'**
  String backupStatusExportedSaved(Object size, Object name);

  /// Legacy key: backup.status.exporting
  ///
  /// In en, this message translates to:
  /// **'Creating backup…'**
  String get backupStatusExporting;

  /// Legacy key: backup.status.imported
  ///
  /// In en, this message translates to:
  /// **'Restore complete: {inserted} added, {skipped} already present.'**
  String backupStatusImported(Object inserted, Object skipped);

  /// Legacy key: backup.status.importing
  ///
  /// In en, this message translates to:
  /// **'Restoring… this can take a moment.'**
  String get backupStatusImporting;

  /// Legacy key: backup.status.inspecting
  ///
  /// In en, this message translates to:
  /// **'Reading backup…'**
  String get backupStatusInspecting;

  /// Legacy key: backup.status.moreWarnings
  ///
  /// In en, this message translates to:
  /// **'…and {count} more notes.'**
  String backupStatusMoreWarnings(int count);

  /// Legacy key: backup.status.passwordRequired
  ///
  /// In en, this message translates to:
  /// **'This backup is encrypted. Enter its password, then tap Restore.'**
  String get backupStatusPasswordRequired;

  /// Legacy key: backup.status.restartRequired
  ///
  /// In en, this message translates to:
  /// **'The data was restored. Close and reopen the app to refresh all settings.'**
  String get backupStatusRestartRequired;

  /// Legacy key: backup.subtitle
  ///
  /// In en, this message translates to:
  /// **'Save everything in one file you can move between devices. Encrypted backups are protected with your password.'**
  String get backupSubtitle;

  /// Legacy key: backup.title
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupTitle;

  /// Legacy key: common.add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// Legacy key: common.addLog
  ///
  /// In en, this message translates to:
  /// **'Add log'**
  String get commonAddLog;

  /// Legacy key: common.addRecord.checklist
  ///
  /// In en, this message translates to:
  /// **'Check list'**
  String get commonAddRecordChecklist;

  /// Legacy key: common.addRecord.closeMenu
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get commonAddRecordCloseMenu;

  /// Legacy key: common.addRecord.comingSoon
  ///
  /// In en, this message translates to:
  /// **'{label}, coming soon'**
  String commonAddRecordComingSoon(Object label);

  /// Legacy key: common.addRecord.dismiss. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonAddRecordDismiss;

  /// Legacy key: common.addRecord.expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get commonAddRecordExpense;

  /// Legacy key: common.addRecord.fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get commonAddRecordFuel;

  /// Legacy key: common.addRecord.income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get commonAddRecordIncome;

  /// Legacy key: common.addRecord.localNote. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Stored locally on your device'**
  String get commonAddRecordLocalNote;

  /// Legacy key: common.addRecord.menu.checklist.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get commonAddRecordMenuChecklistCategory;

  /// Legacy key: common.addRecord.menu.checklist.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Pre-trip safety & vehicle inspection'**
  String get commonAddRecordMenuChecklistDescription;

  /// Legacy key: common.addRecord.menu.checklist.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Checklist Run'**
  String get commonAddRecordMenuChecklistLabel;

  /// Legacy key: common.addRecord.menu.expense.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get commonAddRecordMenuExpenseCategory;

  /// Legacy key: common.addRecord.menu.expense.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Tolls, parking, fees & supplies'**
  String get commonAddRecordMenuExpenseDescription;

  /// Legacy key: common.addRecord.menu.expense.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Expense Log'**
  String get commonAddRecordMenuExpenseLabel;

  /// Legacy key: common.addRecord.menu.fuel.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get commonAddRecordMenuFuelCategory;

  /// Legacy key: common.addRecord.menu.fuel.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Refuel or EV charging session'**
  String get commonAddRecordMenuFuelDescription;

  /// Legacy key: common.addRecord.menu.fuel.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Fuel / Charging'**
  String get commonAddRecordMenuFuelLabel;

  /// Legacy key: common.addRecord.menu.income.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get commonAddRecordMenuIncomeCategory;

  /// Legacy key: common.addRecord.menu.income.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Trip payout, contract or earnings'**
  String get commonAddRecordMenuIncomeDescription;

  /// Legacy key: common.addRecord.menu.income.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Income Record'**
  String get commonAddRecordMenuIncomeLabel;

  /// Legacy key: common.addRecord.menu.reading.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Mileage'**
  String get commonAddRecordMenuReadingCategory;

  /// Legacy key: common.addRecord.menu.reading.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Explicit mileage/hour meter'**
  String get commonAddRecordMenuReadingDescription;

  /// Legacy key: common.addRecord.menu.reading.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Meter Reading'**
  String get commonAddRecordMenuReadingLabel;

  /// Legacy key: common.addRecord.menu.reminder.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get commonAddRecordMenuReminderCategory;

  /// Legacy key: common.addRecord.menu.reminder.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Time or odometer triggered alert'**
  String get commonAddRecordMenuReminderDescription;

  /// Legacy key: common.addRecord.menu.reminder.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get commonAddRecordMenuReminderLabel;

  /// Legacy key: common.addRecord.menu.route.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Dispatch'**
  String get commonAddRecordMenuRouteCategory;

  /// Legacy key: common.addRecord.menu.route.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Passenger trip or cargo freight'**
  String get commonAddRecordMenuRouteDescription;

  /// Legacy key: common.addRecord.menu.route.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Route / Trip'**
  String get commonAddRecordMenuRouteLabel;

  /// Legacy key: common.addRecord.menu.service.category. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get commonAddRecordMenuServiceCategory;

  /// Legacy key: common.addRecord.menu.service.description. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Preventive & corrective repair'**
  String get commonAddRecordMenuServiceDescription;

  /// Legacy key: common.addRecord.menu.service.label. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Service / Maintenance'**
  String get commonAddRecordMenuServiceLabel;

  /// Legacy key: common.addRecord.menuTitle. Legacy ar/es/ru lacked it and showed English; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Add Operational Record'**
  String get commonAddRecordMenuTitle;

  /// Legacy key: common.addRecord.reading
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get commonAddRecordReading;

  /// Legacy key: common.addRecord.reminder
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get commonAddRecordReminder;

  /// Legacy key: common.addRecord.route
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get commonAddRecordRoute;

  /// Legacy key: common.addRecord.service
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get commonAddRecordService;

  /// Legacy key: common.addRecord.soon
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get commonAddRecordSoon;

  /// Legacy key: common.addRecord.subtitle
  ///
  /// In en, this message translates to:
  /// **'Choose what to log'**
  String get commonAddRecordSubtitle;

  /// Legacy key: common.addRecord.title
  ///
  /// In en, this message translates to:
  /// **'Add record'**
  String get commonAddRecordTitle;

  /// Legacy key: common.appName
  ///
  /// In en, this message translates to:
  /// **'myMovo'**
  String get commonAppName;

  /// Legacy key: common.appSlogan
  ///
  /// In en, this message translates to:
  /// **'MOVE SMARTER. MANAGE EASIER.'**
  String get commonAppSlogan;

  /// Legacy key: common.attachments.add
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get commonAttachmentsAdd;

  /// Legacy key: common.attachments.cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonAttachmentsCancel;

  /// Legacy key: common.attachments.chooseFromLibrary
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get commonAttachmentsChooseFromLibrary;

  /// Legacy key: common.attachments.download
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get commonAttachmentsDownload;

  /// Legacy key: common.attachments.downloaded
  ///
  /// In en, this message translates to:
  /// **'Attachment saved.'**
  String get commonAttachmentsDownloaded;

  /// Legacy key: common.attachments.exportFailed
  ///
  /// In en, this message translates to:
  /// **'Could not open this attachment. Check that the file is still available and try again.'**
  String get commonAttachmentsExportFailed;

  /// Legacy key: common.attachments.none
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get commonAttachmentsNone;

  /// Legacy key: common.attachments.preview
  ///
  /// In en, this message translates to:
  /// **'View attachment'**
  String get commonAttachmentsPreview;

  /// Legacy key: common.attachments.remove
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get commonAttachmentsRemove;

  /// Legacy key: common.attachments.saveWithFiles
  ///
  /// In en, this message translates to:
  /// **'Choose Save to Files in the share sheet to save a copy.'**
  String get commonAttachmentsSaveWithFiles;

  /// Legacy key: common.attachments.share
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonAttachmentsShare;

  /// Legacy key: common.attachments.shareUnavailable
  ///
  /// In en, this message translates to:
  /// **'File sharing is not supported here. Use Download instead.'**
  String get commonAttachmentsShareUnavailable;

  /// Legacy key: common.attachments.shared
  ///
  /// In en, this message translates to:
  /// **'Sharing options opened.'**
  String get commonAttachmentsShared;

  /// Legacy key: common.attachments.takePhoto
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get commonAttachmentsTakePhoto;

  /// Legacy key: common.attachments.title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Attachment ({count})} other{Attachments ({count})}}'**
  String commonAttachmentsTitle(int count);

  /// Legacy key: common.attachments.unavailable
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get commonAttachmentsUnavailable;

  /// Legacy key: common.back
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// Legacy key: common.cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Legacy key: common.clear
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Legacy key: common.clearSelection
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get commonClearSelection;

  /// Legacy key: common.close
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Legacy key: common.database.busy
  ///
  /// In en, this message translates to:
  /// **'Another tab or window already has the database open. Close the other one, then reload.'**
  String get commonDatabaseBusy;

  /// Legacy key: common.database.error
  ///
  /// In en, this message translates to:
  /// **'The local database could not be opened. Reload to try again.'**
  String get commonDatabaseError;

  /// Legacy key: common.database.nativeError
  ///
  /// In en, this message translates to:
  /// **'Could not open the local database. Please close the app completely and reopen it.'**
  String get commonDatabaseNativeError;

  /// Legacy key: common.database.reload
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get commonDatabaseReload;

  /// Legacy key: common.database.title
  ///
  /// In en, this message translates to:
  /// **'Database unavailable'**
  String get commonDatabaseTitle;

  /// Legacy key: common.dateTime.date
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get commonDateTimeDate;

  /// Legacy key: common.dateTime.done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDateTimeDone;

  /// Legacy key: common.dateTime.dueDate
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get commonDateTimeDueDate;

  /// Legacy key: common.dateTime.endDate
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get commonDateTimeEndDate;

  /// Legacy key: common.dateTime.endTime
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get commonDateTimeEndTime;

  /// Legacy key: common.dateTime.hours
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get commonDateTimeHours;

  /// Legacy key: common.dateTime.minutes
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get commonDateTimeMinutes;

  /// Legacy key: common.dateTime.next
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonDateTimeNext;

  /// Legacy key: common.dateTime.now
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get commonDateTimeNow;

  /// Legacy key: common.dateTime.pickTime
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get commonDateTimePickTime;

  /// Legacy key: common.dateTime.prev
  ///
  /// In en, this message translates to:
  /// **'Prev'**
  String get commonDateTimePrev;

  /// Legacy key: common.dateTime.selectDate
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get commonDateTimeSelectDate;

  /// Legacy key: common.dateTime.selectTime
  ///
  /// In en, this message translates to:
  /// **'Select time'**
  String get commonDateTimeSelectTime;

  /// Legacy key: common.dateTime.startDate
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get commonDateTimeStartDate;

  /// Legacy key: common.dateTime.startTime
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get commonDateTimeStartTime;

  /// Legacy key: common.dateTime.time
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get commonDateTimeTime;

  /// Legacy key: common.dayCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day} few{{count} days} many{{count} days} other{{count} days}}'**
  String commonDayCount(int count);

  /// Legacy key: common.delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Legacy key: common.dialog.cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonDialogCancel;

  /// Legacy key: common.dialog.comingSoonMessage
  ///
  /// In en, this message translates to:
  /// **'This is not available yet.'**
  String get commonDialogComingSoonMessage;

  /// Legacy key: common.dialog.comingSoonTitle
  ///
  /// In en, this message translates to:
  /// **'{label}'**
  String commonDialogComingSoonTitle(Object label);

  /// Legacy key: common.dialog.delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDialogDelete;

  /// Legacy key: common.dialog.deleteChecklistMessage
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" and its items? Saved runs keep their own copy.'**
  String commonDialogDeleteChecklistMessage(Object name);

  /// Legacy key: common.dialog.deleteChecklistTitle
  ///
  /// In en, this message translates to:
  /// **'Delete checklist'**
  String get commonDialogDeleteChecklistTitle;

  /// Legacy key: common.dialog.deleteEntryMessage
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\" from the {list} list? Existing records keep their value.'**
  String commonDialogDeleteEntryMessage(Object name, Object list);

  /// Legacy key: common.dialog.deleteEntryTitle
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDialogDeleteEntryTitle;

  /// Legacy key: common.dialog.deleteRecordMessage
  ///
  /// In en, this message translates to:
  /// **'Delete this {type}? This cannot be undone.'**
  String commonDialogDeleteRecordMessage(Object type);

  /// Legacy key: common.dialog.deleteRecordTitle
  ///
  /// In en, this message translates to:
  /// **'Delete record'**
  String get commonDialogDeleteRecordTitle;

  /// Legacy key: common.dialog.deleteReminderMessage
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? This cannot be undone.'**
  String commonDialogDeleteReminderMessage(Object title);

  /// Legacy key: common.dialog.deleteReminderTitle
  ///
  /// In en, this message translates to:
  /// **'Delete reminder'**
  String get commonDialogDeleteReminderTitle;

  /// Legacy key: common.dialog.notAvailable
  ///
  /// In en, this message translates to:
  /// **'This is not available yet.'**
  String get commonDialogNotAvailable;

  /// Legacy key: common.dialog.permissionRequired
  ///
  /// In en, this message translates to:
  /// **'Permission required'**
  String get commonDialogPermissionRequired;

  /// Legacy key: common.dialog.remove
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonDialogRemove;

  /// Legacy key: common.done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// Legacy key: common.edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// Legacy key: common.empty.noActivityDescription
  ///
  /// In en, this message translates to:
  /// **'Log your first fill-up to see it here.'**
  String get commonEmptyNoActivityDescription;

  /// Legacy key: common.empty.noActivityTitle
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get commonEmptyNoActivityTitle;

  /// Legacy key: common.expenseCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} expense} few{{count} expenses} many{{count} expenses} other{{count} expenses}}'**
  String commonExpenseCount(int count);

  /// Legacy key: common.listSelect.addNew
  ///
  /// In en, this message translates to:
  /// **'Add new…'**
  String get commonListSelectAddNew;

  /// Legacy key: common.listSelect.addNewFor
  ///
  /// In en, this message translates to:
  /// **'Add new {label}'**
  String commonListSelectAddNewFor(Object label);

  /// Legacy key: common.listSelect.addNewType
  ///
  /// In en, this message translates to:
  /// **'Add a new type…'**
  String get commonListSelectAddNewType;

  /// Legacy key: common.listSelect.clearSelection
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get commonListSelectClearSelection;

  /// Legacy key: common.listSelect.decrease
  ///
  /// In en, this message translates to:
  /// **'Decrease {label}'**
  String commonListSelectDecrease(Object label);

  /// Legacy key: common.listSelect.done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonListSelectDone;

  /// Legacy key: common.listSelect.duplicateWarning
  ///
  /// In en, this message translates to:
  /// **'Already exists — selecting existing'**
  String get commonListSelectDuplicateWarning;

  /// Legacy key: common.listSelect.existingHint
  ///
  /// In en, this message translates to:
  /// **'Already available — Enter or ✓ selects this item.'**
  String get commonListSelectExistingHint;

  /// Legacy key: common.listSelect.increase
  ///
  /// In en, this message translates to:
  /// **'Increase {label}'**
  String commonListSelectIncrease(Object label);

  /// Legacy key: common.listSelect.noMatches
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get commonListSelectNoMatches;

  /// Legacy key: common.listSelect.saveFailed
  ///
  /// In en, this message translates to:
  /// **'Could not save this item. Please try again.'**
  String get commonListSelectSaveFailed;

  /// Legacy key: common.listSelect.searchOrAdd
  ///
  /// In en, this message translates to:
  /// **'Search or add an item…'**
  String get commonListSelectSearchOrAdd;

  /// Legacy key: common.listSelect.searchOrAddFor
  ///
  /// In en, this message translates to:
  /// **'Search or add {label}'**
  String commonListSelectSearchOrAddFor(Object label);

  /// Legacy key: common.listSelect.searchOrAddHint
  ///
  /// In en, this message translates to:
  /// **'Type to filter. Press Enter or + to add a new item.'**
  String get commonListSelectSearchOrAddHint;

  /// Legacy key: common.listSelect.searchPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Search…'**
  String get commonListSelectSearchPlaceholder;

  /// Legacy key: common.listSelect.select
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get commonListSelectSelect;

  /// Legacy key: common.listSelect.selectedCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} selected} other{{count} selected}}'**
  String commonListSelectSelectedCount(int count);

  /// Legacy key: common.listSelect.tapToSelect
  ///
  /// In en, this message translates to:
  /// **'Tap to select one or more'**
  String get commonListSelectTapToSelect;

  /// Legacy key: common.listSelect.useExisting
  ///
  /// In en, this message translates to:
  /// **'Use existing {name}'**
  String commonListSelectUseExisting(Object name);

  /// Legacy key: common.listSeparator
  ///
  /// In en, this message translates to:
  /// **', '**
  String get commonListSeparator;

  /// Legacy key: common.loadFailed
  ///
  /// In en, this message translates to:
  /// **'Could not load the data. Please try again.'**
  String get commonLoadFailed;

  /// Legacy key: common.loading
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// Legacy key: common.logValidation.checking
  ///
  /// In en, this message translates to:
  /// **'Checking this vehicle’s history…'**
  String get commonLogValidationChecking;

  /// Legacy key: common.logValidation.description
  ///
  /// In en, this message translates to:
  /// **'Review the flagged values. Unusual entries can be saved after confirmation. Invalid numbers must be corrected.'**
  String get commonLogValidationDescription;

  /// Legacy key: common.logValidation.fields.amount
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get commonLogValidationFieldsAmount;

  /// Legacy key: common.logValidation.fields.capacity
  ///
  /// In en, this message translates to:
  /// **'Battery capacity'**
  String get commonLogValidationFieldsCapacity;

  /// Legacy key: common.logValidation.fields.date
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get commonLogValidationFieldsDate;

  /// Legacy key: common.logValidation.fields.distance
  ///
  /// In en, this message translates to:
  /// **'Trip distance'**
  String get commonLogValidationFieldsDistance;

  /// Legacy key: common.logValidation.fields.driverPay
  ///
  /// In en, this message translates to:
  /// **'Driver payment'**
  String get commonLogValidationFieldsDriverPay;

  /// Legacy key: common.logValidation.fields.freightValue
  ///
  /// In en, this message translates to:
  /// **'Freight value'**
  String get commonLogValidationFieldsFreightValue;

  /// Legacy key: common.logValidation.fields.income
  ///
  /// In en, this message translates to:
  /// **'Trip income'**
  String get commonLogValidationFieldsIncome;

  /// Legacy key: common.logValidation.fields.interval
  ///
  /// In en, this message translates to:
  /// **'Repeat interval'**
  String get commonLogValidationFieldsInterval;

  /// Legacy key: common.logValidation.fields.odometer
  ///
  /// In en, this message translates to:
  /// **'Meter reading'**
  String get commonLogValidationFieldsOdometer;

  /// Legacy key: common.logValidation.fields.quantity
  ///
  /// In en, this message translates to:
  /// **'Fuel / energy quantity'**
  String get commonLogValidationFieldsQuantity;

  /// Legacy key: common.logValidation.fields.record
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get commonLogValidationFieldsRecord;

  /// Legacy key: common.logValidation.fields.repeatCount
  ///
  /// In en, this message translates to:
  /// **'Repeat count'**
  String get commonLogValidationFieldsRepeatCount;

  /// Legacy key: common.logValidation.fields.startOdometer
  ///
  /// In en, this message translates to:
  /// **'Starting meter reading'**
  String get commonLogValidationFieldsStartOdometer;

  /// Legacy key: common.logValidation.fields.unitPrice
  ///
  /// In en, this message translates to:
  /// **'Price per unit'**
  String get commonLogValidationFieldsUnitPrice;

  /// Legacy key: common.logValidation.fields.volume
  ///
  /// In en, this message translates to:
  /// **'Cargo volume'**
  String get commonLogValidationFieldsVolume;

  /// Legacy key: common.logValidation.fields.weight
  ///
  /// In en, this message translates to:
  /// **'Cargo weight'**
  String get commonLogValidationFieldsWeight;

  /// Legacy key: common.logValidation.fixTitle
  ///
  /// In en, this message translates to:
  /// **'Correct this entry'**
  String get commonLogValidationFixTitle;

  /// Legacy key: common.logValidation.issues.capacity
  ///
  /// In en, this message translates to:
  /// **'Entered energy: {value} kWh, above the stated battery capacity of {capacity} kWh.'**
  String commonLogValidationIssuesCapacity(Object value, Object capacity);

  /// Legacy key: common.logValidation.issues.checkFailed
  ///
  /// In en, this message translates to:
  /// **'History could not be checked. Please review and try saving again.'**
  String get commonLogValidationIssuesCheckFailed;

  /// Legacy key: common.logValidation.issues.duplicate
  ///
  /// In en, this message translates to:
  /// **'A similar entry already exists for this vehicle, type, date, amount and meter reading. Check that this is not a duplicate.'**
  String get commonLogValidationIssuesDuplicate;

  /// Legacy key: common.logValidation.issues.endBeforeStart
  ///
  /// In en, this message translates to:
  /// **'The ending meter reading must be greater than the starting reading.'**
  String get commonLogValidationIssuesEndBeforeStart;

  /// Legacy key: common.logValidation.issues.futureDate
  ///
  /// In en, this message translates to:
  /// **'This log is dated in the future.'**
  String get commonLogValidationIssuesFutureDate;

  /// Legacy key: common.logValidation.issues.invalidNumber
  ///
  /// In en, this message translates to:
  /// **'Enter a finite, non-negative number. Quantity, price per unit and capacity must be greater than zero.'**
  String get commonLogValidationIssuesInvalidNumber;

  /// Legacy key: common.logValidation.issues.largeMileage
  ///
  /// In en, this message translates to:
  /// **'The meter increased by more than {limit} units per day. Check for an extra digit or incorrect date.'**
  String commonLogValidationIssuesLargeMileage(Object limit);

  /// Legacy key: common.logValidation.issues.odometerOrder
  ///
  /// In en, this message translates to:
  /// **'This reading conflicts with a record before or after it. Check the date and meter reading.'**
  String get commonLogValidationIssuesOdometerOrder;

  /// Legacy key: common.logValidation.issues.tripSpeed
  ///
  /// In en, this message translates to:
  /// **'Distance and duration imply a speed above {limit} distance units per hour. Check the readings and times.'**
  String commonLogValidationIssuesTripSpeed(Object limit);

  /// Legacy key: common.logValidation.issues.unusualValue
  ///
  /// In en, this message translates to:
  /// **'Entered: {value}. Usual median: {usual} from {count} comparable entries. This is outside half to twice the usual value.'**
  String commonLogValidationIssuesUnusualValue(
    Object value,
    Object usual,
    int count,
  );

  /// Legacy key: common.logValidation.issues.zeroCost
  ///
  /// In en, this message translates to:
  /// **'Total cost is <bold>ZERO</bold>. Save anyway or cancel to enter costs.'**
  String get commonLogValidationIssuesZeroCost;

  /// Legacy key: common.logValidation.review
  ///
  /// In en, this message translates to:
  /// **'Review entry'**
  String get commonLogValidationReview;

  /// Legacy key: common.logValidation.saveAnyway
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get commonLogValidationSaveAnyway;

  /// Legacy key: common.logValidation.title
  ///
  /// In en, this message translates to:
  /// **'Check before saving'**
  String get commonLogValidationTitle;

  /// Legacy key: common.meter.hourMeter
  ///
  /// In en, this message translates to:
  /// **'Hour meter'**
  String get commonMeterHourMeter;

  /// Legacy key: common.meter.hoursSinceLast
  ///
  /// In en, this message translates to:
  /// **'{value} since last reading'**
  String commonMeterHoursSinceLast(Object value);

  /// Legacy key: common.meter.labelWithUnit
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String commonMeterLabelWithUnit(Object unit);

  /// Legacy key: common.meter.labelWithUnitHours
  ///
  /// In en, this message translates to:
  /// **'Hour meter ({unit})'**
  String commonMeterLabelWithUnitHours(Object unit);

  /// Legacy key: common.meter.logHours
  ///
  /// In en, this message translates to:
  /// **'Log hours'**
  String get commonMeterLogHours;

  /// Legacy key: common.meter.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get commonMeterOdometer;

  /// Legacy key: common.next
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// Legacy key: common.now
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get commonNow;

  /// Legacy key: common.onboarding.features.checklists.description
  ///
  /// In en, this message translates to:
  /// **'Pre-trip and post-trip checklists you can run anytime.'**
  String get commonOnboardingFeaturesChecklistsDescription;

  /// Legacy key: common.onboarding.features.checklists.title
  ///
  /// In en, this message translates to:
  /// **'Checklists'**
  String get commonOnboardingFeaturesChecklistsTitle;

  /// Legacy key: common.onboarding.features.expenses.description
  ///
  /// In en, this message translates to:
  /// **'Log repairs, insurance, parking, and other vehicle costs.'**
  String get commonOnboardingFeaturesExpensesDescription;

  /// Legacy key: common.onboarding.features.expenses.title
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get commonOnboardingFeaturesExpensesTitle;

  /// Legacy key: common.onboarding.features.finish
  ///
  /// In en, this message translates to:
  /// **'Finish & add vehicle'**
  String get commonOnboardingFeaturesFinish;

  /// Legacy key: common.onboarding.features.fleet.description
  ///
  /// In en, this message translates to:
  /// **'Track an entire fleet from one place.'**
  String get commonOnboardingFeaturesFleetDescription;

  /// Legacy key: common.onboarding.features.fleet.title
  ///
  /// In en, this message translates to:
  /// **'Multiple vehicles'**
  String get commonOnboardingFeaturesFleetTitle;

  /// Legacy key: common.onboarding.features.fuel.description
  ///
  /// In en, this message translates to:
  /// **'Record fill-ups, cost, and odometer to track fuel efficiency over time.'**
  String get commonOnboardingFeaturesFuelDescription;

  /// Legacy key: common.onboarding.features.fuel.title
  ///
  /// In en, this message translates to:
  /// **'Fuel logs'**
  String get commonOnboardingFeaturesFuelTitle;

  /// Legacy key: common.onboarding.features.maintenance.description
  ///
  /// In en, this message translates to:
  /// **'Set service schedules and get reminded before they\'re due.'**
  String get commonOnboardingFeaturesMaintenanceDescription;

  /// Legacy key: common.onboarding.features.maintenance.title
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get commonOnboardingFeaturesMaintenanceTitle;

  /// Legacy key: common.onboarding.features.progress
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String commonOnboardingFeaturesProgress(Object step, Object total);

  /// Legacy key: common.onboarding.features.reports.description
  ///
  /// In en, this message translates to:
  /// **'Spend, efficiency, and usage trends for each vehicle.'**
  String get commonOnboardingFeaturesReportsDescription;

  /// Legacy key: common.onboarding.features.reports.title
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get commonOnboardingFeaturesReportsTitle;

  /// Legacy key: common.onboarding.features.skip
  ///
  /// In en, this message translates to:
  /// **'Skip tour'**
  String get commonOnboardingFeaturesSkip;

  /// Legacy key: common.onboarding.features.skipHint
  ///
  /// In en, this message translates to:
  /// **'Skip the feature tour and go straight to vehicle setup.'**
  String get commonOnboardingFeaturesSkipHint;

  /// Legacy key: common.onboarding.language.continue
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonOnboardingLanguageContinue;

  /// Legacy key: common.onboarding.language.skip
  ///
  /// In en, this message translates to:
  /// **'Skip setup'**
  String get commonOnboardingLanguageSkip;

  /// Legacy key: common.onboarding.language.skipHint
  ///
  /// In en, this message translates to:
  /// **'Go straight into the app. You can add a vehicle later.'**
  String get commonOnboardingLanguageSkipHint;

  /// Legacy key: common.onboarding.language.subtitle
  ///
  /// In en, this message translates to:
  /// **'The app and layout direction follow your choice.'**
  String get commonOnboardingLanguageSubtitle;

  /// Legacy key: common.onboarding.language.title
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get commonOnboardingLanguageTitle;

  /// Legacy key: common.onboarding.vehicle.create
  ///
  /// In en, this message translates to:
  /// **'Save & Go'**
  String get commonOnboardingVehicleCreate;

  /// Legacy key: common.onboarding.vehicle.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String commonOnboardingVehicleOdometer(Object unit);

  /// Legacy key: common.onboarding.vehicle.skip
  ///
  /// In en, this message translates to:
  /// **'Skip — add your first car later'**
  String get commonOnboardingVehicleSkip;

  /// Legacy key: common.onboarding.vehicle.skipHint
  ///
  /// In en, this message translates to:
  /// **'Continue without a vehicle. You can add one later from the garage.'**
  String get commonOnboardingVehicleSkipHint;

  /// Legacy key: common.onboarding.vehicle.subtitle
  ///
  /// In en, this message translates to:
  /// **'Start by adding the vehicle you want to track.'**
  String get commonOnboardingVehicleSubtitle;

  /// Legacy key: common.onboarding.vehicle.title
  ///
  /// In en, this message translates to:
  /// **'Add your first vehicle'**
  String get commonOnboardingVehicleTitle;

  /// Legacy key: common.onboarding.welcome.addAnotherCar
  ///
  /// In en, this message translates to:
  /// **'Add another car'**
  String get commonOnboardingWelcomeAddAnotherCar;

  /// Legacy key: common.onboarding.welcome.continue
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonOnboardingWelcomeContinue;

  /// Legacy key: common.onboarding.welcome.finishAndEnterApp
  ///
  /// In en, this message translates to:
  /// **'Finish & enter app'**
  String get commonOnboardingWelcomeFinishAndEnterApp;

  /// Legacy key: common.onboarding.welcome.intro
  ///
  /// In en, this message translates to:
  /// **'Track your vehicles, fuel, expenses and more — everything stays private on your device.'**
  String get commonOnboardingWelcomeIntro;

  /// Legacy key: common.onboarding.welcome.noUploads
  ///
  /// In en, this message translates to:
  /// **'Your vehicle records stay on this device. Android advertising uses Google services separately; your vehicle records are not sent to AdMob.'**
  String get commonOnboardingWelcomeNoUploads;

  /// Legacy key: common.onboarding.welcome.privacyBody
  ///
  /// In en, this message translates to:
  /// **'All your data stays on your device. We never upload your vehicle records, fuel logs, or photos to any server. Nothing leaves your phone without your explicit permission.'**
  String get commonOnboardingWelcomePrivacyBody;

  /// Legacy key: common.onboarding.welcome.returningBody
  ///
  /// In en, this message translates to:
  /// **'You already have {count} vehicle(s). Add another one, or finish and enter the app.'**
  String commonOnboardingWelcomeReturningBody(int count);

  /// Legacy key: common.onboarding.welcome.title
  ///
  /// In en, this message translates to:
  /// **'Welcome to myMovo'**
  String get commonOnboardingWelcomeTitle;

  /// Legacy key: common.permissions.cameraAccess
  ///
  /// In en, this message translates to:
  /// **'myMovo needs camera access to take a photo for your vehicle.'**
  String get commonPermissionsCameraAccess;

  /// Legacy key: common.permissions.couldNotAddPhoto
  ///
  /// In en, this message translates to:
  /// **'Could not add photo'**
  String get commonPermissionsCouldNotAddPhoto;

  /// Legacy key: common.permissions.photoAccess
  ///
  /// In en, this message translates to:
  /// **'myMovo needs photo access so you can add photos to your vehicles.'**
  String get commonPermissionsPhotoAccess;

  /// Legacy key: common.permissions.required
  ///
  /// In en, this message translates to:
  /// **'Permission required'**
  String get commonPermissionsRequired;

  /// Legacy key: common.permissions.tryAnother
  ///
  /// In en, this message translates to:
  /// **'There was a problem adding the photo. Please try another one.'**
  String get commonPermissionsTryAnother;

  /// Legacy key: common.recordCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} record} few{{count} records} many{{count} records} other{{count} records}}'**
  String commonRecordCount(int count);

  /// Legacy key: common.remove
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// Legacy key: common.retry
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Legacy key: common.save
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Legacy key: common.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get commonSaveChanges;

  /// Legacy key: common.saveLog
  ///
  /// In en, this message translates to:
  /// **'Save log'**
  String get commonSaveLog;

  /// Legacy key: common.saving
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get commonSaving;

  /// Legacy key: common.search.clearSearch
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get commonSearchClearSearch;

  /// Legacy key: common.search.closeSearch
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get commonSearchCloseSearch;

  /// Legacy key: common.search.noMatches
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get commonSearchNoMatches;

  /// Legacy key: common.search.placeholder
  ///
  /// In en, this message translates to:
  /// **'Search records…'**
  String get commonSearchPlaceholder;

  /// Legacy key: common.search.searchRecords
  ///
  /// In en, this message translates to:
  /// **'Search records'**
  String get commonSearchSearchRecords;

  /// Legacy key: common.search.showingOf
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} records'**
  String commonSearchShowingOf(Object shown, Object total);

  /// Legacy key: common.search.tryDifferent
  ///
  /// In en, this message translates to:
  /// **'Try a different search term…'**
  String get commonSearchTryDifferent;

  /// Legacy key: common.soon
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get commonSoon;

  /// Legacy key: common.status.aboveTarget
  ///
  /// In en, this message translates to:
  /// **'Above target'**
  String get commonStatusAboveTarget;

  /// Legacy key: common.status.belowTarget
  ///
  /// In en, this message translates to:
  /// **'Below target'**
  String get commonStatusBelowTarget;

  /// Legacy key: common.status.onTarget
  ///
  /// In en, this message translates to:
  /// **'On target'**
  String get commonStatusOnTarget;

  /// Legacy key: common.tabs.garage
  ///
  /// In en, this message translates to:
  /// **'myMovo'**
  String get commonTabsGarage;

  /// Legacy key: common.tabs.logs
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get commonTabsLogs;

  /// Legacy key: common.tabs.maintenance
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get commonTabsMaintenance;

  /// Legacy key: common.tabs.more
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get commonTabsMore;

  /// Legacy key: common.tabs.reminders
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get commonTabsReminders;

  /// Legacy key: common.tabs.reports
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get commonTabsReports;

  /// Legacy key: common.tabs.settings
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonTabsSettings;

  /// Legacy key: common.timeRange.allTime
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get commonTimeRangeAllTime;

  /// Legacy key: common.timeRange.currentMonth
  ///
  /// In en, this message translates to:
  /// **'Current month'**
  String get commonTimeRangeCurrentMonth;

  /// Legacy key: common.timeRange.currentYear
  ///
  /// In en, this message translates to:
  /// **'Current year'**
  String get commonTimeRangeCurrentYear;

  /// Legacy key: common.timeRange.customRange
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get commonTimeRangeCustomRange;

  /// Legacy key: common.timeRange.done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonTimeRangeDone;

  /// Legacy key: common.timeRange.endDate
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get commonTimeRangeEndDate;

  /// Legacy key: common.timeRange.label
  ///
  /// In en, this message translates to:
  /// **'Time range'**
  String get commonTimeRangeLabel;

  /// Legacy key: common.timeRange.last3Months
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get commonTimeRangeLast3Months;

  /// Legacy key: common.timeRange.last6Months
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get commonTimeRangeLast6Months;

  /// Legacy key: common.timeRange.lastYear
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get commonTimeRangeLastYear;

  /// Legacy key: common.timeRange.previousMonth
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get commonTimeRangePreviousMonth;

  /// Legacy key: common.timeRange.startDate
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get commonTimeRangeStartDate;

  /// Legacy key: common.timeRange.thisWeek
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get commonTimeRangeThisWeek;

  /// Legacy key: common.timeRange.today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonTimeRangeToday;

  /// Legacy key: common.typeName.others
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{name} + {count} other} few{{name} + {count} others} many{{name} + {count} others} other{{name} + {count} others}}'**
  String commonTypeNameOthers(int count, Object name);

  /// Legacy key: common.units.gallonImperial
  ///
  /// In en, this message translates to:
  /// **'Imp gal'**
  String get commonUnitsGallonImperial;

  /// Legacy key: common.units.gallonUs
  ///
  /// In en, this message translates to:
  /// **'US gal'**
  String get commonUnitsGallonUs;

  /// Legacy key: common.units.gge
  ///
  /// In en, this message translates to:
  /// **'GGE'**
  String get commonUnitsGge;

  /// Legacy key: common.units.hrs
  ///
  /// In en, this message translates to:
  /// **'hrs'**
  String get commonUnitsHrs;

  /// Legacy key: common.units.kg
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get commonUnitsKg;

  /// Legacy key: common.units.km
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get commonUnitsKm;

  /// Legacy key: common.units.liter
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get commonUnitsLiter;

  /// Legacy key: common.units.m3
  ///
  /// In en, this message translates to:
  /// **'m³'**
  String get commonUnitsM3;

  /// Legacy key: common.units.mi
  ///
  /// In en, this message translates to:
  /// **'mi'**
  String get commonUnitsMi;

  /// Legacy key: common.validation.costGreaterThanZero
  ///
  /// In en, this message translates to:
  /// **'Enter a cost greater than 0.'**
  String get commonValidationCostGreaterThanZero;

  /// Legacy key: common.validation.costsMustBeNumbers
  ///
  /// In en, this message translates to:
  /// **'Costs must be valid numbers.'**
  String get commonValidationCostsMustBeNumbers;

  /// Legacy key: common.validation.discountTooHigh
  ///
  /// In en, this message translates to:
  /// **'Discount cannot exceed the total cost.'**
  String get commonValidationDiscountTooHigh;

  /// Legacy key: common.validation.endBeforeStart
  ///
  /// In en, this message translates to:
  /// **'End must not be before start.'**
  String get commonValidationEndBeforeStart;

  /// Legacy key: common.validation.endOdometerGreater
  ///
  /// In en, this message translates to:
  /// **'End odometer must be greater than start odometer.'**
  String get commonValidationEndOdometerGreater;

  /// Legacy key: common.validation.invalidDate
  ///
  /// In en, this message translates to:
  /// **'Use format YYYY-MM-DD.'**
  String get commonValidationInvalidDate;

  /// Legacy key: common.validation.invalidDiscount
  ///
  /// In en, this message translates to:
  /// **'Enter a valid discount.'**
  String get commonValidationInvalidDiscount;

  /// Legacy key: common.validation.invalidNumber
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get commonValidationInvalidNumber;

  /// Legacy key: common.validation.invalidOdometer
  ///
  /// In en, this message translates to:
  /// **'Enter a valid odometer reading.'**
  String get commonValidationInvalidOdometer;

  /// Legacy key: common.validation.invalidTime
  ///
  /// In en, this message translates to:
  /// **'Use format HH:MM.'**
  String get commonValidationInvalidTime;

  /// Legacy key: common.validation.invalidYear
  ///
  /// In en, this message translates to:
  /// **'Enter a valid year (e.g. 2020).'**
  String get commonValidationInvalidYear;

  /// Legacy key: common.validation.itemPriceRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a price for each item. Enter 0 if it is free.'**
  String get commonValidationItemPriceRequired;

  /// Legacy key: common.validation.required
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get commonValidationRequired;

  /// Legacy key: common.validation.selectAtLeastOne
  ///
  /// In en, this message translates to:
  /// **'Select at least one {type}.'**
  String commonValidationSelectAtLeastOne(Object type);

  /// Legacy key: common.vehicleCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} vehicle} few{{count} vehicles} many{{count} vehicles} other{{count} vehicles}}'**
  String commonVehicleCount(int count);

  /// Legacy key: common.view
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get commonView;

  /// Legacy key: insurance.form.addPolicy
  ///
  /// In en, this message translates to:
  /// **'Add policy'**
  String get insuranceFormAddPolicy;

  /// Legacy key: insurance.form.addVehicle
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get insuranceFormAddVehicle;

  /// Legacy key: insurance.form.clearEndDate
  ///
  /// In en, this message translates to:
  /// **'Clear end date'**
  String get insuranceFormClearEndDate;

  /// Legacy key: insurance.form.coverageAmount
  ///
  /// In en, this message translates to:
  /// **'Coverage amount'**
  String get insuranceFormCoverageAmount;

  /// Legacy key: insurance.form.deductible
  ///
  /// In en, this message translates to:
  /// **'Deductible'**
  String get insuranceFormDeductible;

  /// Legacy key: insurance.form.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Policy'**
  String get insuranceFormEdit;

  /// Legacy key: insurance.form.endDate
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get insuranceFormEndDate;

  /// Legacy key: insurance.form.endDateOptional
  ///
  /// In en, this message translates to:
  /// **'Optional — leave empty for an open-ended policy'**
  String get insuranceFormEndDateOptional;

  /// Legacy key: insurance.form.new
  ///
  /// In en, this message translates to:
  /// **'New Policy'**
  String get insuranceFormNew;

  /// Legacy key: insurance.form.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get insuranceFormNotes;

  /// Legacy key: insurance.form.notesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional notes…'**
  String get insuranceFormNotesPlaceholder;

  /// Legacy key: insurance.form.policyNumber
  ///
  /// In en, this message translates to:
  /// **'Policy number'**
  String get insuranceFormPolicyNumber;

  /// Legacy key: insurance.form.policyNumberPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. POL-12345'**
  String get insuranceFormPolicyNumberPlaceholder;

  /// Legacy key: insurance.form.policyType
  ///
  /// In en, this message translates to:
  /// **'Policy type'**
  String get insuranceFormPolicyType;

  /// Legacy key: insurance.form.premium
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get insuranceFormPremium;

  /// Legacy key: insurance.form.premiumPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 450.00'**
  String get insuranceFormPremiumPlaceholder;

  /// Legacy key: insurance.form.provider
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get insuranceFormProvider;

  /// Legacy key: insurance.form.providerPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Allianz'**
  String get insuranceFormProviderPlaceholder;

  /// Legacy key: insurance.form.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get insuranceFormSaveChanges;

  /// Legacy key: insurance.form.saving
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get insuranceFormSaving;

  /// Legacy key: insurance.form.startDate
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get insuranceFormStartDate;

  /// Legacy key: insurance.form.status
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get insuranceFormStatus;

  /// Legacy key: insurance.form.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get insuranceFormVehicle;

  /// Legacy key: insurance.list.activePolicies
  ///
  /// In en, this message translates to:
  /// **'Active policies'**
  String get insuranceListActivePolicies;

  /// Legacy key: insurance.list.allVehicles
  ///
  /// In en, this message translates to:
  /// **'All vehicles'**
  String get insuranceListAllVehicles;

  /// Legacy key: insurance.list.annualPremium
  ///
  /// In en, this message translates to:
  /// **'Annual premium'**
  String get insuranceListAnnualPremium;

  /// Legacy key: insurance.list.cancelMessage
  ///
  /// In en, this message translates to:
  /// **'Cancel \"{provider}\"? The policy stays on record as cancelled.'**
  String insuranceListCancelMessage(Object provider);

  /// Legacy key: insurance.list.cancelPolicy
  ///
  /// In en, this message translates to:
  /// **'Cancel policy'**
  String get insuranceListCancelPolicy;

  /// Legacy key: insurance.list.cancelTitle
  ///
  /// In en, this message translates to:
  /// **'Cancel policy'**
  String get insuranceListCancelTitle;

  /// Legacy key: insurance.list.cheapestPremium
  ///
  /// In en, this message translates to:
  /// **'Cheapest premium'**
  String get insuranceListCheapestPremium;

  /// Legacy key: insurance.list.daysAgo
  ///
  /// In en, this message translates to:
  /// **'{days} d ago'**
  String insuranceListDaysAgo(Object days);

  /// Legacy key: insurance.list.daysLeft
  ///
  /// In en, this message translates to:
  /// **'{days} d left'**
  String insuranceListDaysLeft(Object days);

  /// Legacy key: insurance.list.deleteMessage
  ///
  /// In en, this message translates to:
  /// **'Delete \"{provider}\"? This cannot be undone.'**
  String insuranceListDeleteMessage(Object provider);

  /// Legacy key: insurance.list.deleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete policy'**
  String get insuranceListDeleteTitle;

  /// Legacy key: insurance.list.emptyHint
  ///
  /// In en, this message translates to:
  /// **'Tap + to add your first policy.'**
  String get insuranceListEmptyHint;

  /// Legacy key: insurance.list.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'No policies recorded'**
  String get insuranceListEmptyTitle;

  /// Legacy key: insurance.list.entryHint
  ///
  /// In en, this message translates to:
  /// **'Policies and renewals'**
  String get insuranceListEntryHint;

  /// Legacy key: insurance.list.expiringSoon
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get insuranceListExpiringSoon;

  /// Legacy key: insurance.list.noVehiclesHint
  ///
  /// In en, this message translates to:
  /// **'Add a car in the Garage to see its policies.'**
  String get insuranceListNoVehiclesHint;

  /// Legacy key: insurance.list.noVehiclesTitle
  ///
  /// In en, this message translates to:
  /// **'No cars yet'**
  String get insuranceListNoVehiclesTitle;

  /// Legacy key: insurance.list.openEnded
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get insuranceListOpenEnded;

  /// Legacy key: insurance.status.active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get insuranceStatusActive;

  /// Legacy key: insurance.status.cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get insuranceStatusCancelled;

  /// Legacy key: insurance.status.expired
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get insuranceStatusExpired;

  /// Legacy key: insurance.status.expiringSoon
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get insuranceStatusExpiringSoon;

  /// Legacy key: insurance.status.pending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get insuranceStatusPending;

  /// Legacy key: insurance.title
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get insuranceTitle;

  /// Legacy key: insurance.type.Collision
  ///
  /// In en, this message translates to:
  /// **'Collision'**
  String get insuranceTypeCollision;

  /// Legacy key: insurance.type.Comprehensive
  ///
  /// In en, this message translates to:
  /// **'Comprehensive'**
  String get insuranceTypeComprehensive;

  /// Legacy key: insurance.type.Liability
  ///
  /// In en, this message translates to:
  /// **'Liability'**
  String get insuranceTypeLiability;

  /// Legacy key: insurance.type.Other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get insuranceTypeOther;

  /// Legacy key: insurance.type.ThirdParty
  ///
  /// In en, this message translates to:
  /// **'Third party'**
  String get insuranceTypeThirdParty;

  /// Legacy key: maintenance.activity.destination
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get maintenanceActivityDestination;

  /// Legacy key: maintenance.activity.distance
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get maintenanceActivityDistance;

  /// Legacy key: maintenance.activity.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceActivityDriver;

  /// Legacy key: maintenance.activity.dueDate
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get maintenanceActivityDueDate;

  /// Legacy key: maintenance.activity.end
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get maintenanceActivityEnd;

  /// Legacy key: maintenance.activity.origin
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get maintenanceActivityOrigin;

  /// Legacy key: maintenance.activity.start
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get maintenanceActivityStart;

  /// Legacy key: maintenance.activity.status
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get maintenanceActivityStatus;

  /// Legacy key: maintenance.activityStatus.done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get maintenanceActivityStatusDone;

  /// Legacy key: maintenance.activityStatus.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get maintenanceActivityStatusOverdue;

  /// Legacy key: maintenance.activityStatus.pending
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get maintenanceActivityStatusPending;

  /// Legacy key: maintenance.addReminder
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get maintenanceAddReminder;

  /// Legacy key: maintenance.addVehicleFirst
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle in Garage first.'**
  String get maintenanceAddVehicleFirst;

  /// Legacy key: maintenance.addVehicleHint
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle to see its records.'**
  String get maintenanceAddVehicleHint;

  /// Legacy key: maintenance.banner.dueSoon
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" due soon'**
  String maintenanceBannerDueSoon(Object title);

  /// Legacy key: maintenance.banner.nearestAt
  ///
  /// In en, this message translates to:
  /// **'Within {distance} — nearest at {value}'**
  String maintenanceBannerNearestAt(Object distance, Object value);

  /// Legacy key: maintenance.banner.tasksDue
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} maintenance task due} few{{count} maintenance tasks due} many{{count} maintenance tasks due} other{{count} maintenance tasks due}}'**
  String maintenanceBannerTasksDue(int count);

  /// Legacy key: maintenance.banner.withinInterval
  ///
  /// In en, this message translates to:
  /// **'Within {distance} of the service interval'**
  String maintenanceBannerWithinInterval(Object distance);

  /// Legacy key: maintenance.card.amount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get maintenanceCardAmount;

  /// Legacy key: maintenance.card.amountWithUnit
  ///
  /// In en, this message translates to:
  /// **'Amount ({unit})'**
  String maintenanceCardAmountWithUnit(Object unit);

  /// Legacy key: maintenance.card.category
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get maintenanceCardCategory;

  /// Legacy key: maintenance.card.chargeNote
  ///
  /// In en, this message translates to:
  /// **'Electric charge'**
  String get maintenanceCardChargeNote;

  /// Legacy key: maintenance.card.charging
  ///
  /// In en, this message translates to:
  /// **'Charging'**
  String get maintenanceCardCharging;

  /// Legacy key: maintenance.card.cost
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get maintenanceCardCost;

  /// Legacy key: maintenance.card.daysLeft
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} day left} few{{count} days left} many{{count} days left} other{{count} days left}}'**
  String maintenanceCardDaysLeft(int count);

  /// Legacy key: maintenance.card.efficiency
  ///
  /// In en, this message translates to:
  /// **'Efficiency'**
  String get maintenanceCardEfficiency;

  /// Legacy key: maintenance.card.electricCharge
  ///
  /// In en, this message translates to:
  /// **'Electric charge'**
  String get maintenanceCardElectricCharge;

  /// Legacy key: maintenance.card.everyDays
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{every {count} day} few{every {count} days} many{every {count} days} other{every {count} days}}'**
  String maintenanceCardEveryDays(int count);

  /// Legacy key: maintenance.card.everyKm
  ///
  /// In en, this message translates to:
  /// **'every {distance}'**
  String maintenanceCardEveryKm(Object distance);

  /// Legacy key: maintenance.card.fuelNote
  ///
  /// In en, this message translates to:
  /// **'Fuel stop'**
  String get maintenanceCardFuelNote;

  /// Legacy key: maintenance.card.fuelStop
  ///
  /// In en, this message translates to:
  /// **'Fuel stop'**
  String get maintenanceCardFuelStop;

  /// Legacy key: maintenance.card.fullTank
  ///
  /// In en, this message translates to:
  /// **'Full tank'**
  String get maintenanceCardFullTank;

  /// Legacy key: maintenance.card.kmLeft
  ///
  /// In en, this message translates to:
  /// **'{distance} left'**
  String maintenanceCardKmLeft(Object distance);

  /// Legacy key: maintenance.card.litersFilled
  ///
  /// In en, this message translates to:
  /// **'Liters filled'**
  String get maintenanceCardLitersFilled;

  /// Legacy key: maintenance.card.logReminder
  ///
  /// In en, this message translates to:
  /// **'Log {title}'**
  String maintenanceCardLogReminder(Object title);

  /// Legacy key: maintenance.card.markAsDone
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get maintenanceCardMarkAsDone;

  /// Legacy key: maintenance.card.next
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get maintenanceCardNext;

  /// Legacy key: maintenance.card.noDescription
  ///
  /// In en, this message translates to:
  /// **'No description'**
  String get maintenanceCardNoDescription;

  /// Legacy key: maintenance.card.noNote
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get maintenanceCardNoNote;

  /// Legacy key: maintenance.card.note
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get maintenanceCardNote;

  /// Legacy key: maintenance.card.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get maintenanceCardOdometer;

  /// Legacy key: maintenance.card.openForm
  ///
  /// In en, this message translates to:
  /// **'Log it'**
  String get maintenanceCardOpenForm;

  /// Legacy key: maintenance.card.pricePerUnit
  ///
  /// In en, this message translates to:
  /// **'Price per unit'**
  String get maintenanceCardPricePerUnit;

  /// Legacy key: maintenance.card.totalCost
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get maintenanceCardTotalCost;

  /// Legacy key: maintenance.card.type
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get maintenanceCardType;

  /// Legacy key: maintenance.checklistForm.checklist
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get maintenanceChecklistFormChecklist;

  /// Legacy key: maintenance.checklistForm.items
  ///
  /// In en, this message translates to:
  /// **'Items ({done}/{total})'**
  String maintenanceChecklistFormItems(Object done, Object total);

  /// Legacy key: maintenance.checklistForm.new
  ///
  /// In en, this message translates to:
  /// **'New Checklist'**
  String get maintenanceChecklistFormNew;

  /// Legacy key: maintenance.checklistForm.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceChecklistFormNotes;

  /// Legacy key: maintenance.checklistForm.save
  ///
  /// In en, this message translates to:
  /// **'Save checklist ({done}/{total})'**
  String maintenanceChecklistFormSave(Object done, Object total);

  /// Legacy key: maintenance.checklistForm.selectChecklist
  ///
  /// In en, this message translates to:
  /// **'Select a checklist.'**
  String get maintenanceChecklistFormSelectChecklist;

  /// Legacy key: maintenance.checklistForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceChecklistFormVehicle;

  /// Legacy key: maintenance.checklists.add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get maintenanceChecklistsAdd;

  /// Legacy key: maintenance.checklists.addItem
  ///
  /// In en, this message translates to:
  /// **'Add item…'**
  String get maintenanceChecklistsAddItem;

  /// Legacy key: maintenance.checklists.addTemplate
  ///
  /// In en, this message translates to:
  /// **'Add template'**
  String get maintenanceChecklistsAddTemplate;

  /// Legacy key: maintenance.checklists.allDone
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get maintenanceChecklistsAllDone;

  /// Legacy key: maintenance.checklists.cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get maintenanceChecklistsCancel;

  /// Legacy key: maintenance.checklists.completed
  ///
  /// In en, this message translates to:
  /// **'Completed ({count})'**
  String maintenanceChecklistsCompleted(int count);

  /// Legacy key: maintenance.checklists.delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get maintenanceChecklistsDelete;

  /// Legacy key: maintenance.checklists.deleteTemplate
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String maintenanceChecklistsDeleteTemplate(Object name);

  /// Legacy key: maintenance.checklists.itemsCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} few{{count} items} many{{count} items} other{{count} items}}'**
  String maintenanceChecklistsItemsCount(int count);

  /// Legacy key: maintenance.checklists.newTemplate
  ///
  /// In en, this message translates to:
  /// **'New template name…'**
  String get maintenanceChecklistsNewTemplate;

  /// Legacy key: maintenance.checklists.nothingPending
  ///
  /// In en, this message translates to:
  /// **'Nothing pending. Tap + to start a checklist.'**
  String get maintenanceChecklistsNothingPending;

  /// Legacy key: maintenance.checklists.pending
  ///
  /// In en, this message translates to:
  /// **'Pending ({count})'**
  String maintenanceChecklistsPending(int count);

  /// Legacy key: maintenance.checklists.removeItem
  ///
  /// In en, this message translates to:
  /// **'Remove {label}'**
  String maintenanceChecklistsRemoveItem(Object label);

  /// Legacy key: maintenance.checklists.runProgress
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} checked'**
  String maintenanceChecklistsRunProgress(Object done, Object total);

  /// Legacy key: maintenance.checklists.save
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get maintenanceChecklistsSave;

  /// Legacy key: maintenance.checklists.templates
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get maintenanceChecklistsTemplates;

  /// Legacy key: maintenance.checklists.title
  ///
  /// In en, this message translates to:
  /// **'Checklists'**
  String get maintenanceChecklistsTitle;

  /// Legacy key: maintenance.checklists.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceChecklistsVehicle;

  /// Legacy key: maintenance.createVehicleFirst
  ///
  /// In en, this message translates to:
  /// **'Create a vehicle in the Garage first.'**
  String get maintenanceCreateVehicleFirst;

  /// Legacy key: maintenance.detailBoard.completions
  ///
  /// In en, this message translates to:
  /// **'Completions'**
  String get maintenanceDetailBoardCompletions;

  /// Legacy key: maintenance.detailBoard.due
  ///
  /// In en, this message translates to:
  /// **'Due details'**
  String get maintenanceDetailBoardDue;

  /// Legacy key: maintenance.detailBoard.dueMeter
  ///
  /// In en, this message translates to:
  /// **'Due odometer'**
  String get maintenanceDetailBoardDueMeter;

  /// Legacy key: maintenance.detailBoard.lastCompleted
  ///
  /// In en, this message translates to:
  /// **'Last completed / serviced'**
  String get maintenanceDetailBoardLastCompleted;

  /// Legacy key: maintenance.detailBoard.noNotes
  ///
  /// In en, this message translates to:
  /// **'No notes added.'**
  String get maintenanceDetailBoardNoNotes;

  /// Legacy key: maintenance.detailBoard.overview
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get maintenanceDetailBoardOverview;

  /// Legacy key: maintenance.detailBoard.repeat
  ///
  /// In en, this message translates to:
  /// **'Repeat settings'**
  String get maintenanceDetailBoardRepeat;

  /// Legacy key: maintenance.drivers.active
  ///
  /// In en, this message translates to:
  /// **'Active driver'**
  String get maintenanceDriversActive;

  /// Legacy key: maintenance.drivers.add
  ///
  /// In en, this message translates to:
  /// **'New driver'**
  String get maintenanceDriversAdd;

  /// Legacy key: maintenance.drivers.assign
  ///
  /// In en, this message translates to:
  /// **'Assigned driver'**
  String get maintenanceDriversAssign;

  /// Legacy key: maintenance.drivers.assignPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Select driver'**
  String get maintenanceDriversAssignPlaceholder;

  /// Legacy key: maintenance.drivers.assignedCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} driver} other{{count} drivers}}'**
  String maintenanceDriversAssignedCount(int count);

  /// Legacy key: maintenance.drivers.deleteMessage
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? Their records stay, but lose the driver assignment.'**
  String maintenanceDriversDeleteMessage(Object name);

  /// Legacy key: maintenance.drivers.edit
  ///
  /// In en, this message translates to:
  /// **'Edit driver'**
  String get maintenanceDriversEdit;

  /// Legacy key: maintenance.drivers.email
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get maintenanceDriversEmail;

  /// Legacy key: maintenance.drivers.emptyHint
  ///
  /// In en, this message translates to:
  /// **'Add your drivers to assign them to vehicles, routes, expenses and services.'**
  String get maintenanceDriversEmptyHint;

  /// Legacy key: maintenance.drivers.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'No drivers yet'**
  String get maintenanceDriversEmptyTitle;

  /// Legacy key: maintenance.drivers.expiryInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid expiry date.'**
  String get maintenanceDriversExpiryInvalid;

  /// Legacy key: maintenance.drivers.expiryLabel
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String maintenanceDriversExpiryLabel(Object date);

  /// Legacy key: maintenance.drivers.inactive
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get maintenanceDriversInactive;

  /// Legacy key: maintenance.drivers.licenseClass
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get maintenanceDriversLicenseClass;

  /// Legacy key: maintenance.drivers.licenseExpired
  ///
  /// In en, this message translates to:
  /// **'License expired'**
  String get maintenanceDriversLicenseExpired;

  /// Legacy key: maintenance.drivers.licenseExpiry
  ///
  /// In en, this message translates to:
  /// **'License expiry'**
  String get maintenanceDriversLicenseExpiry;

  /// Legacy key: maintenance.drivers.licenseNumber
  ///
  /// In en, this message translates to:
  /// **'License number'**
  String get maintenanceDriversLicenseNumber;

  /// Legacy key: maintenance.drivers.licenseReminder
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Expires in {count} day} other{Expires in {count} days}}'**
  String maintenanceDriversLicenseReminder(int count);

  /// Legacy key: maintenance.drivers.licenseSection
  ///
  /// In en, this message translates to:
  /// **'Driver licenses'**
  String get maintenanceDriversLicenseSection;

  /// Legacy key: maintenance.drivers.licenseSoon
  ///
  /// In en, this message translates to:
  /// **'License expiring'**
  String get maintenanceDriversLicenseSoon;

  /// Legacy key: maintenance.drivers.linkedWarning
  ///
  /// In en, this message translates to:
  /// **'{name} is linked to {count} records or vehicle assignments. Deleting this driver keeps all logs and their recorded driver name, but removes the driver link. Continue?'**
  String maintenanceDriversLinkedWarning(Object name, int count);

  /// Legacy key: maintenance.drivers.linkedWarningTitle
  ///
  /// In en, this message translates to:
  /// **'Driver has linked records'**
  String get maintenanceDriversLinkedWarningTitle;

  /// Legacy key: maintenance.drivers.name
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get maintenanceDriversName;

  /// Legacy key: maintenance.drivers.namePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Ahmed Hassan'**
  String get maintenanceDriversNamePlaceholder;

  /// Legacy key: maintenance.drivers.nameRequired
  ///
  /// In en, this message translates to:
  /// **'Enter the driver\'s name.'**
  String get maintenanceDriversNameRequired;

  /// Legacy key: maintenance.drivers.noContact
  ///
  /// In en, this message translates to:
  /// **'No contact details'**
  String get maintenanceDriversNoContact;

  /// Legacy key: maintenance.drivers.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceDriversNotes;

  /// Legacy key: maintenance.drivers.notesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional notes…'**
  String get maintenanceDriversNotesPlaceholder;

  /// Legacy key: maintenance.drivers.phone
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get maintenanceDriversPhone;

  /// Legacy key: maintenance.drivers.removeAssignment
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from this vehicle'**
  String maintenanceDriversRemoveAssignment(Object name);

  /// Legacy key: maintenance.drivers.subtitle
  ///
  /// In en, this message translates to:
  /// **'Profiles, licenses and assignments'**
  String get maintenanceDriversSubtitle;

  /// Legacy key: maintenance.drivers.title
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get maintenanceDriversTitle;

  /// Legacy key: maintenance.drivers.usageCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} record} other{{count} records}}'**
  String maintenanceDriversUsageCount(int count);

  /// Legacy key: maintenance.emptyExpensesHint
  ///
  /// In en, this message translates to:
  /// **'Tap + to record your first expense.'**
  String get maintenanceEmptyExpensesHint;

  /// Legacy key: maintenance.emptyExpensesTitle
  ///
  /// In en, this message translates to:
  /// **'No expenses'**
  String get maintenanceEmptyExpensesTitle;

  /// Legacy key: maintenance.emptyFuelHint
  ///
  /// In en, this message translates to:
  /// **'Tap + to record your first fill-up.'**
  String get maintenanceEmptyFuelHint;

  /// Legacy key: maintenance.emptyFuelTitle
  ///
  /// In en, this message translates to:
  /// **'No fuel logs'**
  String get maintenanceEmptyFuelTitle;

  /// Legacy key: maintenance.emptyHistoryHint
  ///
  /// In en, this message translates to:
  /// **'Fuel, expenses, services, reminders, meter readings, routes, checklists and income appear here.'**
  String get maintenanceEmptyHistoryHint;

  /// Legacy key: maintenance.emptyHistoryTitle
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get maintenanceEmptyHistoryTitle;

  /// Legacy key: maintenance.emptyMaintenanceHint
  ///
  /// In en, this message translates to:
  /// **'Tap + to record your first service.'**
  String get maintenanceEmptyMaintenanceHint;

  /// Legacy key: maintenance.emptyMaintenanceTitle
  ///
  /// In en, this message translates to:
  /// **'No maintenance records'**
  String get maintenanceEmptyMaintenanceTitle;

  /// Legacy key: maintenance.emptyRemindersHint
  ///
  /// In en, this message translates to:
  /// **'Create a reminder by date or odometer reading.'**
  String get maintenanceEmptyRemindersHint;

  /// Legacy key: maintenance.emptyRemindersTitle
  ///
  /// In en, this message translates to:
  /// **'No active reminders'**
  String get maintenanceEmptyRemindersTitle;

  /// Legacy key: maintenance.expenseForm.addExpense
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get maintenanceExpenseFormAddExpense;

  /// Legacy key: maintenance.expenseForm.addType
  ///
  /// In en, this message translates to:
  /// **'Add a new type…'**
  String get maintenanceExpenseFormAddType;

  /// Legacy key: maintenance.expenseForm.costPerType
  ///
  /// In en, this message translates to:
  /// **'Cost per type'**
  String get maintenanceExpenseFormCostPerType;

  /// Legacy key: maintenance.expenseForm.costPlaceholder
  ///
  /// In en, this message translates to:
  /// **'0.00'**
  String get maintenanceExpenseFormCostPlaceholder;

  /// Legacy key: maintenance.expenseForm.date
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get maintenanceExpenseFormDate;

  /// Legacy key: maintenance.expenseForm.discount
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get maintenanceExpenseFormDiscount;

  /// Legacy key: maintenance.expenseForm.discountPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 5.00'**
  String get maintenanceExpenseFormDiscountPlaceholder;

  /// Legacy key: maintenance.expenseForm.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceExpenseFormDriver;

  /// Legacy key: maintenance.expenseForm.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Expense'**
  String get maintenanceExpenseFormEdit;

  /// Legacy key: maintenance.expenseForm.expenseType
  ///
  /// In en, this message translates to:
  /// **'Expense type ({count} selected)'**
  String maintenanceExpenseFormExpenseType(int count);

  /// Legacy key: maintenance.expenseForm.expenseTypeLabel
  ///
  /// In en, this message translates to:
  /// **'Expense type'**
  String get maintenanceExpenseFormExpenseTypeLabel;

  /// Legacy key: maintenance.expenseForm.lastRecorded
  ///
  /// In en, this message translates to:
  /// **'Last recorded: {value}'**
  String maintenanceExpenseFormLastRecorded(Object value);

  /// Legacy key: maintenance.expenseForm.location
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get maintenanceExpenseFormLocation;

  /// Legacy key: maintenance.expenseForm.new
  ///
  /// In en, this message translates to:
  /// **'New Expense'**
  String get maintenanceExpenseFormNew;

  /// Legacy key: maintenance.expenseForm.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceExpenseFormNotes;

  /// Legacy key: maintenance.expenseForm.notesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional notes…'**
  String get maintenanceExpenseFormNotesPlaceholder;

  /// Legacy key: maintenance.expenseForm.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer reading'**
  String get maintenanceExpenseFormOdometer;

  /// Legacy key: maintenance.expenseForm.odometerPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 45000'**
  String get maintenanceExpenseFormOdometerPlaceholder;

  /// Legacy key: maintenance.expenseForm.payment
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get maintenanceExpenseFormPayment;

  /// Legacy key: maintenance.expenseForm.removeType
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String maintenanceExpenseFormRemoveType(Object name);

  /// Legacy key: maintenance.expenseForm.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get maintenanceExpenseFormSaveChanges;

  /// Legacy key: maintenance.expenseForm.saving
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get maintenanceExpenseFormSaving;

  /// Legacy key: maintenance.expenseForm.selectDriver
  ///
  /// In en, this message translates to:
  /// **'Select driver'**
  String get maintenanceExpenseFormSelectDriver;

  /// Legacy key: maintenance.expenseForm.selectExpenseTypes
  ///
  /// In en, this message translates to:
  /// **'Select expense types'**
  String get maintenanceExpenseFormSelectExpenseTypes;

  /// Legacy key: maintenance.expenseForm.selectLocation
  ///
  /// In en, this message translates to:
  /// **'Select location'**
  String get maintenanceExpenseFormSelectLocation;

  /// Legacy key: maintenance.expenseForm.selectPayment
  ///
  /// In en, this message translates to:
  /// **'Select payment method'**
  String get maintenanceExpenseFormSelectPayment;

  /// Legacy key: maintenance.expenseForm.selectType
  ///
  /// In en, this message translates to:
  /// **'Select at least one expense type.'**
  String get maintenanceExpenseFormSelectType;

  /// Legacy key: maintenance.expenseForm.time
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get maintenanceExpenseFormTime;

  /// Legacy key: maintenance.expenseForm.title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get maintenanceExpenseFormTitle;

  /// Legacy key: maintenance.expenseForm.titlePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Monthly service visit'**
  String get maintenanceExpenseFormTitlePlaceholder;

  /// Legacy key: maintenance.expenseForm.total
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get maintenanceExpenseFormTotal;

  /// Legacy key: maintenance.expenseForm.typesTitle
  ///
  /// In en, this message translates to:
  /// **'Expense types'**
  String get maintenanceExpenseFormTypesTitle;

  /// Legacy key: maintenance.expenseForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceExpenseFormVehicle;

  /// Legacy key: maintenance.expenseReport.report
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get maintenanceExpenseReportReport;

  /// Legacy key: maintenance.fleet.breakdown
  ///
  /// In en, this message translates to:
  /// **'fuel {fuel} · service {service} · other {expense}'**
  String maintenanceFleetBreakdown(Object fuel, Object service, Object expense);

  /// Legacy key: maintenance.fleet.costPerUnit
  ///
  /// In en, this message translates to:
  /// **'Cost / {unit}'**
  String maintenanceFleetCostPerUnit(Object unit);

  /// Legacy key: maintenance.fleet.costPerUnitShort
  ///
  /// In en, this message translates to:
  /// **'{value} / {unit}'**
  String maintenanceFleetCostPerUnitShort(Object value, Object unit);

  /// Legacy key: maintenance.fleet.driverRollup
  ///
  /// In en, this message translates to:
  /// **'Driver rollup'**
  String get maintenanceFleetDriverRollup;

  /// Legacy key: maintenance.fleet.emptyHint
  ///
  /// In en, this message translates to:
  /// **'Add vehicles to see fleet-wide income, spend and reminders.'**
  String get maintenanceFleetEmptyHint;

  /// Legacy key: maintenance.fleet.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'No vehicles in the fleet'**
  String get maintenanceFleetEmptyTitle;

  /// Legacy key: maintenance.fleet.fleetIncome
  ///
  /// In en, this message translates to:
  /// **'Fleet income'**
  String get maintenanceFleetFleetIncome;

  /// Legacy key: maintenance.fleet.fleetNet
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get maintenanceFleetFleetNet;

  /// Legacy key: maintenance.fleet.fleetSpend
  ///
  /// In en, this message translates to:
  /// **'Fleet spend'**
  String get maintenanceFleetFleetSpend;

  /// Legacy key: maintenance.fleet.income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get maintenanceFleetIncome;

  /// Legacy key: maintenance.fleet.incomeVsSpend
  ///
  /// In en, this message translates to:
  /// **'income minus spend'**
  String get maintenanceFleetIncomeVsSpend;

  /// Legacy key: maintenance.fleet.lastService
  ///
  /// In en, this message translates to:
  /// **'Last service {date}'**
  String maintenanceFleetLastService(Object date);

  /// Legacy key: maintenance.fleet.monthNet
  ///
  /// In en, this message translates to:
  /// **'Month net'**
  String get maintenanceFleetMonthNet;

  /// Legacy key: maintenance.fleet.monthlySpend
  ///
  /// In en, this message translates to:
  /// **'Fleet monthly spend'**
  String get maintenanceFleetMonthlySpend;

  /// Legacy key: maintenance.fleet.openReminders
  ///
  /// In en, this message translates to:
  /// **'Open reminders'**
  String get maintenanceFleetOpenReminders;

  /// Legacy key: maintenance.fleet.perVehicle
  ///
  /// In en, this message translates to:
  /// **'Per vehicle'**
  String get maintenanceFleetPerVehicle;

  /// Legacy key: maintenance.fleet.rangeAll
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get maintenanceFleetRangeAll;

  /// Legacy key: maintenance.fleet.rangeMonth
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get maintenanceFleetRangeMonth;

  /// Legacy key: maintenance.fleet.rangeQuarter
  ///
  /// In en, this message translates to:
  /// **'3 months'**
  String get maintenanceFleetRangeQuarter;

  /// Legacy key: maintenance.fleet.rangeYear
  ///
  /// In en, this message translates to:
  /// **'12 months'**
  String get maintenanceFleetRangeYear;

  /// Legacy key: maintenance.fleet.ranges.cost.atLimit
  ///
  /// In en, this message translates to:
  /// **'At limit'**
  String get maintenanceFleetRangesCostAtLimit;

  /// Legacy key: maintenance.fleet.ranges.cost.over
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get maintenanceFleetRangesCostOver;

  /// Legacy key: maintenance.fleet.ranges.cost.under
  ///
  /// In en, this message translates to:
  /// **'Under budget'**
  String get maintenanceFleetRangesCostUnder;

  /// Legacy key: maintenance.fleet.ranges.distance.high
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get maintenanceFleetRangesDistanceHigh;

  /// Legacy key: maintenance.fleet.ranges.distance.low
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get maintenanceFleetRangesDistanceLow;

  /// Legacy key: maintenance.fleet.ranges.distance.typical
  ///
  /// In en, this message translates to:
  /// **'Typical'**
  String get maintenanceFleetRangesDistanceTypical;

  /// Legacy key: maintenance.fleet.ranges.income.aboveCost
  ///
  /// In en, this message translates to:
  /// **'Above cost'**
  String get maintenanceFleetRangesIncomeAboveCost;

  /// Legacy key: maintenance.fleet.ranges.income.belowCost
  ///
  /// In en, this message translates to:
  /// **'Below cost'**
  String get maintenanceFleetRangesIncomeBelowCost;

  /// Legacy key: maintenance.fleet.ranges.income.breakEven
  ///
  /// In en, this message translates to:
  /// **'Break-even'**
  String get maintenanceFleetRangesIncomeBreakEven;

  /// Legacy key: maintenance.fleet.ranges.net.breakEven
  ///
  /// In en, this message translates to:
  /// **'Break-even'**
  String get maintenanceFleetRangesNetBreakEven;

  /// Legacy key: maintenance.fleet.ranges.net.loss
  ///
  /// In en, this message translates to:
  /// **'Loss'**
  String get maintenanceFleetRangesNetLoss;

  /// Legacy key: maintenance.fleet.ranges.net.profit
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get maintenanceFleetRangesNetProfit;

  /// Legacy key: maintenance.fleet.ranges.reminders.clear
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get maintenanceFleetRangesRemindersClear;

  /// Legacy key: maintenance.fleet.ranges.reminders.dueSoon
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get maintenanceFleetRangesRemindersDueSoon;

  /// Legacy key: maintenance.fleet.ranges.reminders.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get maintenanceFleetRangesRemindersOverdue;

  /// Legacy key: maintenance.fleet.ranking
  ///
  /// In en, this message translates to:
  /// **'Net ranking'**
  String get maintenanceFleetRanking;

  /// Legacy key: maintenance.fleet.remindersDue
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} reminder} other{{count} reminders}}'**
  String maintenanceFleetRemindersDue(int count);

  /// Legacy key: maintenance.fleet.report
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get maintenanceFleetReport;

  /// Legacy key: maintenance.fleet.reportTitle
  ///
  /// In en, this message translates to:
  /// **'Fleet report'**
  String get maintenanceFleetReportTitle;

  /// Legacy key: maintenance.fleet.spend
  ///
  /// In en, this message translates to:
  /// **'Spend'**
  String get maintenanceFleetSpend;

  /// Legacy key: maintenance.fleet.spendSplit
  ///
  /// In en, this message translates to:
  /// **'Spend by vehicle'**
  String get maintenanceFleetSpendSplit;

  /// Legacy key: maintenance.fleet.subtitle
  ///
  /// In en, this message translates to:
  /// **'All vehicles at a glance'**
  String get maintenanceFleetSubtitle;

  /// Legacy key: maintenance.fleet.title
  ///
  /// In en, this message translates to:
  /// **'Fleet'**
  String get maintenanceFleetTitle;

  /// Legacy key: maintenance.fleet.unassigned
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get maintenanceFleetUnassigned;

  /// Legacy key: maintenance.fleet.vehicles
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} vehicle} other{{count} vehicles}}'**
  String maintenanceFleetVehicles(int count);

  /// Legacy key: maintenance.form.notesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional notes…'**
  String get maintenanceFormNotesPlaceholder;

  /// Legacy key: maintenance.fuelForm.addFuelLog
  ///
  /// In en, this message translates to:
  /// **'Add fuel log'**
  String get maintenanceFuelFormAddFuelLog;

  /// Legacy key: maintenance.fuelForm.amount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get maintenanceFuelFormAmount;

  /// Legacy key: maintenance.fuelForm.amountLitersGreater
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0.'**
  String get maintenanceFuelFormAmountLitersGreater;

  /// Legacy key: maintenance.fuelForm.amountRequired
  ///
  /// In en, this message translates to:
  /// **'Amount is required — total cost is computed from it.'**
  String get maintenanceFuelFormAmountRequired;

  /// Legacy key: maintenance.fuelForm.amountWithUnit
  ///
  /// In en, this message translates to:
  /// **'Amount ({unit})'**
  String maintenanceFuelFormAmountWithUnit(Object unit);

  /// Legacy key: maintenance.fuelForm.batteryCapacity
  ///
  /// In en, this message translates to:
  /// **'Battery capacity (kWh)'**
  String get maintenanceFuelFormBatteryCapacity;

  /// Legacy key: maintenance.fuelForm.batteryCapacityHint
  ///
  /// In en, this message translates to:
  /// **'Usable capacity measured now — feeds the battery health chart'**
  String get maintenanceFuelFormBatteryCapacityHint;

  /// Legacy key: maintenance.fuelForm.batteryCapacityInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid battery capacity in kWh.'**
  String get maintenanceFuelFormBatteryCapacityInvalid;

  /// Legacy key: maintenance.fuelForm.calculatedHint
  ///
  /// In en, this message translates to:
  /// **'Edit the total to recalculate the price, or type the price to set the total'**
  String get maintenanceFuelFormCalculatedHint;

  /// Legacy key: maintenance.fuelForm.chargingAutoHint
  ///
  /// In en, this message translates to:
  /// **'Enter any two of kWh, kW or minutes — the third is calculated.'**
  String get maintenanceFuelFormChargingAutoHint;

  /// Legacy key: maintenance.fuelForm.chargingCost
  ///
  /// In en, this message translates to:
  /// **'Charging cost'**
  String get maintenanceFuelFormChargingCost;

  /// Legacy key: maintenance.fuelForm.chargingCostAutoHint
  ///
  /// In en, this message translates to:
  /// **'Calculated from energy × cost per kWh.'**
  String get maintenanceFuelFormChargingCostAutoHint;

  /// Legacy key: maintenance.fuelForm.chargingCostHint
  ///
  /// In en, this message translates to:
  /// **'Electricity cost — required'**
  String get maintenanceFuelFormChargingCostHint;

  /// Legacy key: maintenance.fuelForm.chargingCostPerKwhInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid cost per kWh.'**
  String get maintenanceFuelFormChargingCostPerKwhInvalid;

  /// Legacy key: maintenance.fuelForm.chargingCostRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a charging cost greater than 0.'**
  String get maintenanceFuelFormChargingCostRequired;

  /// Legacy key: maintenance.fuelForm.chargingDurationInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid duration in minutes.'**
  String get maintenanceFuelFormChargingDurationInvalid;

  /// Legacy key: maintenance.fuelForm.chargingFast
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get maintenanceFuelFormChargingFast;

  /// Legacy key: maintenance.fuelForm.chargingKwhRequired
  ///
  /// In en, this message translates to:
  /// **'Enter energy charged in kWh greater than 0.'**
  String get maintenanceFuelFormChargingKwhRequired;

  /// Legacy key: maintenance.fuelForm.chargingLocation
  ///
  /// In en, this message translates to:
  /// **'Charging at'**
  String get maintenanceFuelFormChargingLocation;

  /// Legacy key: maintenance.fuelForm.chargingNetwork
  ///
  /// In en, this message translates to:
  /// **'Charging network'**
  String get maintenanceFuelFormChargingNetwork;

  /// Legacy key: maintenance.fuelForm.chargingNetworkPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Select or add a network'**
  String get maintenanceFuelFormChargingNetworkPlaceholder;

  /// Legacy key: maintenance.fuelForm.chargingRapid
  ///
  /// In en, this message translates to:
  /// **'Rapid'**
  String get maintenanceFuelFormChargingRapid;

  /// Legacy key: maintenance.fuelForm.chargingSlow
  ///
  /// In en, this message translates to:
  /// **'Slow (AC)'**
  String get maintenanceFuelFormChargingSlow;

  /// Legacy key: maintenance.fuelForm.chargingSpeed
  ///
  /// In en, this message translates to:
  /// **'Charging speed (kW)'**
  String get maintenanceFuelFormChargingSpeed;

  /// Legacy key: maintenance.fuelForm.chargingSpeedInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid charging speed in kW.'**
  String get maintenanceFuelFormChargingSpeedInvalid;

  /// Legacy key: maintenance.fuelForm.chargingStation
  ///
  /// In en, this message translates to:
  /// **'Charging station'**
  String get maintenanceFuelFormChargingStation;

  /// Legacy key: maintenance.fuelForm.chargingStationPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Tesla Supercharger, Ionity, home'**
  String get maintenanceFuelFormChargingStationPlaceholder;

  /// Legacy key: maintenance.fuelForm.chargingType
  ///
  /// In en, this message translates to:
  /// **'Charging type'**
  String get maintenanceFuelFormChargingType;

  /// Legacy key: maintenance.fuelForm.chargingUltra
  ///
  /// In en, this message translates to:
  /// **'Ultra rapid'**
  String get maintenanceFuelFormChargingUltra;

  /// Legacy key: maintenance.fuelForm.clashDate
  ///
  /// In en, this message translates to:
  /// **'Another fuel record already exists on {date}. Change the date or time.'**
  String maintenanceFuelFormClashDate(Object date);

  /// Legacy key: maintenance.fuelForm.clashDateTime
  ///
  /// In en, this message translates to:
  /// **'Another fuel record already exists on {date} at {time}. Change the date or time.'**
  String maintenanceFuelFormClashDateTime(Object date, Object time);

  /// Legacy key: maintenance.fuelForm.costPerKwh
  ///
  /// In en, this message translates to:
  /// **'Cost per kWh'**
  String get maintenanceFuelFormCostPerKwh;

  /// Legacy key: maintenance.fuelForm.costPerKwhHint
  ///
  /// In en, this message translates to:
  /// **'Price per kWh in your currency'**
  String get maintenanceFuelFormCostPerKwhHint;

  /// Legacy key: maintenance.fuelForm.dateBeforeLast
  ///
  /// In en, this message translates to:
  /// **'Must not be before the last record\'s date ({date}).'**
  String maintenanceFuelFormDateBeforeLast(Object date);

  /// Legacy key: maintenance.fuelForm.durationHint
  ///
  /// In en, this message translates to:
  /// **'Charging session duration'**
  String get maintenanceFuelFormDurationHint;

  /// Legacy key: maintenance.fuelForm.durationMin
  ///
  /// In en, this message translates to:
  /// **'Duration (min)'**
  String get maintenanceFuelFormDurationMin;

  /// Legacy key: maintenance.fuelForm.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Fuel Log'**
  String get maintenanceFuelFormEdit;

  /// Legacy key: maintenance.fuelForm.efficiencyPreview
  ///
  /// In en, this message translates to:
  /// **'Efficiency preview: {value} {unit}'**
  String maintenanceFuelFormEfficiencyPreview(Object value, Object unit);

  /// Legacy key: maintenance.fuelForm.efficiencyPreviewHint
  ///
  /// In en, this message translates to:
  /// **'Add odometer and energy to preview efficiency since the last log.'**
  String get maintenanceFuelFormEfficiencyPreviewHint;

  /// Legacy key: maintenance.fuelForm.electricCharge
  ///
  /// In en, this message translates to:
  /// **'Electric charge'**
  String get maintenanceFuelFormElectricCharge;

  /// Legacy key: maintenance.fuelForm.energyCharged
  ///
  /// In en, this message translates to:
  /// **'Energy charged (kWh)'**
  String get maintenanceFuelFormEnergyCharged;

  /// Legacy key: maintenance.fuelForm.energyHint
  ///
  /// In en, this message translates to:
  /// **'Energy delivered to the battery'**
  String get maintenanceFuelFormEnergyHint;

  /// Legacy key: maintenance.fuelForm.fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get maintenanceFuelFormFuel;

  /// Legacy key: maintenance.fuelForm.fuelFillup
  ///
  /// In en, this message translates to:
  /// **'Fuel fill-up'**
  String get maintenanceFuelFormFuelFillup;

  /// Legacy key: maintenance.fuelForm.fullTank
  ///
  /// In en, this message translates to:
  /// **'Full tank'**
  String get maintenanceFuelFormFullTank;

  /// Legacy key: maintenance.fuelForm.homeStationDefault
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get maintenanceFuelFormHomeStationDefault;

  /// Legacy key: maintenance.fuelForm.lastRecordDate
  ///
  /// In en, this message translates to:
  /// **'Last record: {date} (must be on/after)'**
  String maintenanceFuelFormLastRecordDate(Object date);

  /// Legacy key: maintenance.fuelForm.lastRecorded
  ///
  /// In en, this message translates to:
  /// **'Last recorded: {value} (must be greater)'**
  String maintenanceFuelFormLastRecorded(Object value);

  /// Legacy key: maintenance.fuelForm.liveAvgPower
  ///
  /// In en, this message translates to:
  /// **'Average power so far: {value} kW'**
  String maintenanceFuelFormLiveAvgPower(Object value);

  /// Legacy key: maintenance.fuelForm.locationHome
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get maintenanceFuelFormLocationHome;

  /// Legacy key: maintenance.fuelForm.locationPublic
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get maintenanceFuelFormLocationPublic;

  /// Legacy key: maintenance.fuelForm.mode
  ///
  /// In en, this message translates to:
  /// **'Fill-up or charging'**
  String get maintenanceFuelFormMode;

  /// Legacy key: maintenance.fuelForm.networkPresets
  ///
  /// In en, this message translates to:
  /// **'Networks'**
  String get maintenanceFuelFormNetworkPresets;

  /// Legacy key: maintenance.fuelForm.new
  ///
  /// In en, this message translates to:
  /// **'New Fuel Log'**
  String get maintenanceFuelFormNew;

  /// Legacy key: maintenance.fuelForm.notBeforeLast
  ///
  /// In en, this message translates to:
  /// **'Must not be before the last record.'**
  String get maintenanceFuelFormNotBeforeLast;

  /// Legacy key: maintenance.fuelForm.odoNext
  ///
  /// In en, this message translates to:
  /// **'Odometer conflicts with the next reading ({value} on {date}). Enter a smaller value or fix the date/time.'**
  String maintenanceFuelFormOdoNext(Object value, Object date);

  /// Legacy key: maintenance.fuelForm.odoNextTime
  ///
  /// In en, this message translates to:
  /// **'Odometer conflicts with the next reading ({value} on {date} at {time}). Enter a smaller value or fix the date/time.'**
  String maintenanceFuelFormOdoNextTime(Object value, Object date, Object time);

  /// Legacy key: maintenance.fuelForm.odoPrev
  ///
  /// In en, this message translates to:
  /// **'Odometer conflicts with the previous reading ({value} on {date}). Enter a greater value or fix the date/time.'**
  String maintenanceFuelFormOdoPrev(Object value, Object date);

  /// Legacy key: maintenance.fuelForm.odoPrevTime
  ///
  /// In en, this message translates to:
  /// **'Odometer conflicts with the previous reading ({value} on {date} at {time}). Enter a greater value or fix the date/time.'**
  String maintenanceFuelFormOdoPrevTime(Object value, Object date, Object time);

  /// Legacy key: maintenance.fuelForm.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get maintenanceFuelFormOdometer;

  /// Legacy key: maintenance.fuelForm.odometerGreater
  ///
  /// In en, this message translates to:
  /// **'Must be greater than the last recorded value ({value}).'**
  String maintenanceFuelFormOdometerGreater(Object value);

  /// Legacy key: maintenance.fuelForm.odometerRequired
  ///
  /// In en, this message translates to:
  /// **'Odometer is required.'**
  String get maintenanceFuelFormOdometerRequired;

  /// Legacy key: maintenance.fuelForm.odometerWithUnit
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String maintenanceFuelFormOdometerWithUnit(Object unit);

  /// Legacy key: maintenance.fuelForm.priceHint
  ///
  /// In en, this message translates to:
  /// **'Optional — leave it empty and it is calculated from the total'**
  String get maintenanceFuelFormPriceHint;

  /// Legacy key: maintenance.fuelForm.pricePer
  ///
  /// In en, this message translates to:
  /// **'Price per {unit}'**
  String maintenanceFuelFormPricePer(Object unit);

  /// Legacy key: maintenance.fuelForm.pricePerUnit
  ///
  /// In en, this message translates to:
  /// **'Price per unit'**
  String get maintenanceFuelFormPricePerUnit;

  /// Legacy key: maintenance.fuelForm.pricePerUnitLabel
  ///
  /// In en, this message translates to:
  /// **'Price per {unit}'**
  String maintenanceFuelFormPricePerUnitLabel(Object unit);

  /// Legacy key: maintenance.fuelForm.priceRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a price greater than 0.'**
  String get maintenanceFuelFormPriceRequired;

  /// Legacy key: maintenance.fuelForm.resetTimer
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get maintenanceFuelFormResetTimer;

  /// Legacy key: maintenance.fuelForm.sessionTimer
  ///
  /// In en, this message translates to:
  /// **'Charging session timer'**
  String get maintenanceFuelFormSessionTimer;

  /// Legacy key: maintenance.fuelForm.speedHint
  ///
  /// In en, this message translates to:
  /// **'Charging power in kW'**
  String get maintenanceFuelFormSpeedHint;

  /// Legacy key: maintenance.fuelForm.startTimer
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get maintenanceFuelFormStartTimer;

  /// Legacy key: maintenance.fuelForm.stationName
  ///
  /// In en, this message translates to:
  /// **'Station name'**
  String get maintenanceFuelFormStationName;

  /// Legacy key: maintenance.fuelForm.stationPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Shell'**
  String get maintenanceFuelFormStationPlaceholder;

  /// Legacy key: maintenance.fuelForm.stopTimer
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get maintenanceFuelFormStopTimer;

  /// Legacy key: maintenance.fuelForm.total
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get maintenanceFuelFormTotal;

  /// Legacy key: maintenance.fuelForm.totalCost
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get maintenanceFuelFormTotalCost;

  /// Legacy key: maintenance.fuelForm.totalWithUnit
  ///
  /// In en, this message translates to:
  /// **'Total ({unit})'**
  String maintenanceFuelFormTotalWithUnit(Object unit);

  /// Legacy key: maintenance.fuelForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceFuelFormVehicle;

  /// Legacy key: maintenance.history
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get maintenanceHistory;

  /// Legacy key: maintenance.income.add
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get maintenanceIncomeAdd;

  /// Legacy key: maintenance.income.amount
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get maintenanceIncomeAmount;

  /// Legacy key: maintenance.income.amountRequired
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0.'**
  String get maintenanceIncomeAmountRequired;

  /// Legacy key: maintenance.income.description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get maintenanceIncomeDescription;

  /// Legacy key: maintenance.income.descriptionPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Client payment — Airport run'**
  String get maintenanceIncomeDescriptionPlaceholder;

  /// Legacy key: maintenance.income.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceIncomeDriver;

  /// Legacy key: maintenance.income.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Income'**
  String get maintenanceIncomeEdit;

  /// Legacy key: maintenance.income.emptyHint
  ///
  /// In en, this message translates to:
  /// **'Log payments, freight and rental income to see profit and driver payouts.'**
  String get maintenanceIncomeEmptyHint;

  /// Legacy key: maintenance.income.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'No income recorded'**
  String get maintenanceIncomeEmptyTitle;

  /// Legacy key: maintenance.income.lastRecorded
  ///
  /// In en, this message translates to:
  /// **'Last recorded: {value}'**
  String maintenanceIncomeLastRecorded(Object value);

  /// Legacy key: maintenance.income.new
  ///
  /// In en, this message translates to:
  /// **'New Income'**
  String get maintenanceIncomeNew;

  /// Legacy key: maintenance.income.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceIncomeNotes;

  /// Legacy key: maintenance.income.notesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional notes…'**
  String get maintenanceIncomeNotesPlaceholder;

  /// Legacy key: maintenance.income.odometerWithUnit
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String maintenanceIncomeOdometerWithUnit(Object unit);

  /// Legacy key: maintenance.income.paymentMethod
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get maintenanceIncomePaymentMethod;

  /// Legacy key: maintenance.income.perTrip
  ///
  /// In en, this message translates to:
  /// **'Avg per trip'**
  String get maintenanceIncomePerTrip;

  /// Legacy key: maintenance.income.route
  ///
  /// In en, this message translates to:
  /// **'Trip / route'**
  String get maintenanceIncomeRoute;

  /// Legacy key: maintenance.income.routeLabel
  ///
  /// In en, this message translates to:
  /// **'{date} · {distance} km'**
  String maintenanceIncomeRouteLabel(Object date, Object distance);

  /// Legacy key: maintenance.income.selectDriver
  ///
  /// In en, this message translates to:
  /// **'Select driver'**
  String get maintenanceIncomeSelectDriver;

  /// Legacy key: maintenance.income.selectPayment
  ///
  /// In en, this message translates to:
  /// **'Select payment method'**
  String get maintenanceIncomeSelectPayment;

  /// Legacy key: maintenance.income.selectRoute
  ///
  /// In en, this message translates to:
  /// **'Link a trip (optional)'**
  String get maintenanceIncomeSelectRoute;

  /// Legacy key: maintenance.income.selectSource
  ///
  /// In en, this message translates to:
  /// **'Select source'**
  String get maintenanceIncomeSelectSource;

  /// Legacy key: maintenance.income.source
  ///
  /// In en, this message translates to:
  /// **'Income source'**
  String get maintenanceIncomeSource;

  /// Legacy key: maintenance.income.title
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get maintenanceIncomeTitle;

  /// Legacy key: maintenance.income.totalIncome
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get maintenanceIncomeTotalIncome;

  /// Legacy key: maintenance.income.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceIncomeVehicle;

  /// Legacy key: maintenance.listEditor.addEntry
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get maintenanceListEditorAddEntry;

  /// Legacy key: maintenance.listEditor.editEntry
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get maintenanceListEditorEditEntry;

  /// Legacy key: maintenance.listEditor.emptyHint
  ///
  /// In en, this message translates to:
  /// **'Tap + to add an entry.'**
  String get maintenanceListEditorEmptyHint;

  /// Legacy key: maintenance.listEditor.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet'**
  String get maintenanceListEditorEmptyTitle;

  /// Legacy key: maintenance.listEditor.list
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get maintenanceListEditorList;

  /// Legacy key: maintenance.listEditor.name
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get maintenanceListEditorName;

  /// Legacy key: maintenance.listEditor.notUsed
  ///
  /// In en, this message translates to:
  /// **'Not used yet'**
  String get maintenanceListEditorNotUsed;

  /// Legacy key: maintenance.listEditor.tapToReport
  ///
  /// In en, this message translates to:
  /// **'Tap to open the report'**
  String get maintenanceListEditorTapToReport;

  /// Legacy key: maintenance.listEditor.usedCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} record uses it} few{{count} records use it} many{{count} records use it} other{{count} records use it}}'**
  String maintenanceListEditorUsedCount(int count);

  /// Legacy key: maintenance.lock.cancelled
  ///
  /// In en, this message translates to:
  /// **'Verification was cancelled or unsuccessful. Your PIN was not changed.'**
  String get maintenanceLockCancelled;

  /// Legacy key: maintenance.lock.confirmPin
  ///
  /// In en, this message translates to:
  /// **'Confirm new PIN'**
  String get maintenanceLockConfirmPin;

  /// Legacy key: maintenance.lock.invalidPin
  ///
  /// In en, this message translates to:
  /// **'Enter a PIN containing 4–12 digits.'**
  String get maintenanceLockInvalidPin;

  /// Legacy key: maintenance.lock.newPin
  ///
  /// In en, this message translates to:
  /// **'New PIN (4–12 digits)'**
  String get maintenanceLockNewPin;

  /// Legacy key: maintenance.lock.notOwner
  ///
  /// In en, this message translates to:
  /// **'Only an active Owner profile can reset the app PIN.'**
  String get maintenanceLockNotOwner;

  /// Legacy key: maintenance.lock.pin
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get maintenanceLockPin;

  /// Legacy key: maintenance.lock.pinMismatch
  ///
  /// In en, this message translates to:
  /// **'The PINs do not match.'**
  String get maintenanceLockPinMismatch;

  /// Legacy key: maintenance.lock.resetFailed
  ///
  /// In en, this message translates to:
  /// **'Could not reset the PIN. Please try again.'**
  String get maintenanceLockResetFailed;

  /// Legacy key: maintenance.lock.resetHint
  ///
  /// In en, this message translates to:
  /// **'Verify with your phone’s biometrics or device passcode to reset the Owner PIN. Your vehicles and logs are kept, and App Lock stays enabled.'**
  String get maintenanceLockResetHint;

  /// Legacy key: maintenance.lock.resetPin
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN? Reset PIN'**
  String get maintenanceLockResetPin;

  /// Legacy key: maintenance.lock.resetPrompt
  ///
  /// In en, this message translates to:
  /// **'Verify identity to reset your myMovo PIN'**
  String get maintenanceLockResetPrompt;

  /// Legacy key: maintenance.lock.resetSuccess
  ///
  /// In en, this message translates to:
  /// **'PIN reset. Use your new PIN to unlock.'**
  String get maintenanceLockResetSuccess;

  /// Legacy key: maintenance.lock.subtitle
  ///
  /// In en, this message translates to:
  /// **'Choose your profile and enter your PIN'**
  String get maintenanceLockSubtitle;

  /// Legacy key: maintenance.lock.title
  ///
  /// In en, this message translates to:
  /// **'myMovo is locked'**
  String get maintenanceLockTitle;

  /// Legacy key: maintenance.lock.unavailable
  ///
  /// In en, this message translates to:
  /// **'Set up a device passcode or biometrics to use PIN recovery. This requires an updated app build.'**
  String get maintenanceLockUnavailable;

  /// Legacy key: maintenance.lock.unlock
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get maintenanceLockUnlock;

  /// Legacy key: maintenance.lock.verifying
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get maintenanceLockVerifying;

  /// Legacy key: maintenance.lock.wrongPin
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Try again.'**
  String get maintenanceLockWrongPin;

  /// Legacy key: maintenance.logMissing
  ///
  /// In en, this message translates to:
  /// **'This log no longer exists. Close this form and open another log.'**
  String get maintenanceLogMissing;

  /// Legacy key: maintenance.logSaveFailed
  ///
  /// In en, this message translates to:
  /// **'Could not save the log. Please try again.'**
  String get maintenanceLogSaveFailed;

  /// Legacy key: maintenance.logView.amount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get maintenanceLogViewAmount;

  /// Legacy key: maintenance.logView.attachments
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Attachment ({count})} other{Attachments ({count})}}'**
  String maintenanceLogViewAttachments(int count);

  /// Legacy key: maintenance.logView.batteryCapacity
  ///
  /// In en, this message translates to:
  /// **'Battery capacity'**
  String get maintenanceLogViewBatteryCapacity;

  /// Legacy key: maintenance.logView.charging
  ///
  /// In en, this message translates to:
  /// **'Charging'**
  String get maintenanceLogViewCharging;

  /// Legacy key: maintenance.logView.chargingCost
  ///
  /// In en, this message translates to:
  /// **'Charging cost'**
  String get maintenanceLogViewChargingCost;

  /// Legacy key: maintenance.logView.chargingDetails
  ///
  /// In en, this message translates to:
  /// **'Charging details'**
  String get maintenanceLogViewChargingDetails;

  /// Legacy key: maintenance.logView.chargingStation
  ///
  /// In en, this message translates to:
  /// **'Charging station'**
  String get maintenanceLogViewChargingStation;

  /// Legacy key: maintenance.logView.checklist
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get maintenanceLogViewChecklist;

  /// Legacy key: maintenance.logView.costPerKwh
  ///
  /// In en, this message translates to:
  /// **'Cost/kWh'**
  String get maintenanceLogViewCostPerKwh;

  /// Legacy key: maintenance.logView.costSummary
  ///
  /// In en, this message translates to:
  /// **'Cost summary'**
  String get maintenanceLogViewCostSummary;

  /// Legacy key: maintenance.logView.description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get maintenanceLogViewDescription;

  /// Legacy key: maintenance.logView.details
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get maintenanceLogViewDetails;

  /// Legacy key: maintenance.logView.discount
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get maintenanceLogViewDiscount;

  /// Legacy key: maintenance.logView.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceLogViewDriver;

  /// Legacy key: maintenance.logView.duration
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get maintenanceLogViewDuration;

  /// Legacy key: maintenance.logView.edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get maintenanceLogViewEdit;

  /// Legacy key: maintenance.logView.editService
  ///
  /// In en, this message translates to:
  /// **'Edit service'**
  String get maintenanceLogViewEditService;

  /// Legacy key: maintenance.logView.energy
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get maintenanceLogViewEnergy;

  /// Legacy key: maintenance.logView.fillupDetails
  ///
  /// In en, this message translates to:
  /// **'Fill-up details'**
  String get maintenanceLogViewFillupDetails;

  /// Legacy key: maintenance.logView.fuelStop
  ///
  /// In en, this message translates to:
  /// **'Fuel stop'**
  String get maintenanceLogViewFuelStop;

  /// Legacy key: maintenance.logView.full
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get maintenanceLogViewFull;

  /// Legacy key: maintenance.logView.items
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get maintenanceLogViewItems;

  /// Legacy key: maintenance.logView.location
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get maintenanceLogViewLocation;

  /// Legacy key: maintenance.logView.locationHome
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get maintenanceLogViewLocationHome;

  /// Legacy key: maintenance.logView.locationPublic
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get maintenanceLogViewLocationPublic;

  /// Legacy key: maintenance.logView.nature
  ///
  /// In en, this message translates to:
  /// **'Maintenance nature'**
  String get maintenanceLogViewNature;

  /// Legacy key: maintenance.logView.notFound
  ///
  /// In en, this message translates to:
  /// **'Record not found'**
  String get maintenanceLogViewNotFound;

  /// Legacy key: maintenance.logView.notFoundHint
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get maintenanceLogViewNotFoundHint;

  /// Legacy key: maintenance.logView.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceLogViewNotes;

  /// Legacy key: maintenance.logView.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get maintenanceLogViewOdometer;

  /// Legacy key: maintenance.logView.payment
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get maintenanceLogViewPayment;

  /// Legacy key: maintenance.logView.pricePerLiter
  ///
  /// In en, this message translates to:
  /// **'Price per liter'**
  String get maintenanceLogViewPricePerLiter;

  /// Legacy key: maintenance.logView.progress
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get maintenanceLogViewProgress;

  /// Legacy key: maintenance.logView.record
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get maintenanceLogViewRecord;

  /// Legacy key: maintenance.logView.service
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get maintenanceLogViewService;

  /// Legacy key: maintenance.logView.speed
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get maintenanceLogViewSpeed;

  /// Legacy key: maintenance.logView.station
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get maintenanceLogViewStation;

  /// Legacy key: maintenance.logView.tank
  ///
  /// In en, this message translates to:
  /// **'Tank'**
  String get maintenanceLogViewTank;

  /// Legacy key: maintenance.logView.tankFull
  ///
  /// In en, this message translates to:
  /// **'Tank: Full'**
  String get maintenanceLogViewTankFull;

  /// Legacy key: maintenance.logView.title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get maintenanceLogViewTitle;

  /// Legacy key: maintenance.logView.totalCost
  ///
  /// In en, this message translates to:
  /// **'Total Cost'**
  String get maintenanceLogViewTotalCost;

  /// Legacy key: maintenance.logView.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceLogViewVehicle;

  /// Legacy key: maintenance.manageData.categories.cargo_type
  ///
  /// In en, this message translates to:
  /// **'Cargo types'**
  String get maintenanceManageDataCategoriesCargoType;

  /// Legacy key: maintenance.manageData.categories.driver
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get maintenanceManageDataCategoriesDriver;

  /// Legacy key: maintenance.manageData.categories.expense_category
  ///
  /// In en, this message translates to:
  /// **'Expense categories'**
  String get maintenanceManageDataCategoriesExpenseCategory;

  /// Legacy key: maintenance.manageData.categories.fuel_type
  ///
  /// In en, this message translates to:
  /// **'Fuel types'**
  String get maintenanceManageDataCategoriesFuelType;

  /// Legacy key: maintenance.manageData.categories.gas_station
  ///
  /// In en, this message translates to:
  /// **'Gas stations'**
  String get maintenanceManageDataCategoriesGasStation;

  /// Legacy key: maintenance.manageData.categories.payment_method
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get maintenanceManageDataCategoriesPaymentMethod;

  /// Legacy key: maintenance.manageData.categories.place
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get maintenanceManageDataCategoriesPlace;

  /// Legacy key: maintenance.manageData.categories.reason
  ///
  /// In en, this message translates to:
  /// **'Reasons'**
  String get maintenanceManageDataCategoriesReason;

  /// Legacy key: maintenance.manageData.categories.service_type
  ///
  /// In en, this message translates to:
  /// **'Service types'**
  String get maintenanceManageDataCategoriesServiceType;

  /// Legacy key: maintenance.manageData.categories.unit
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get maintenanceManageDataCategoriesUnit;

  /// Legacy key: maintenance.manageData.fixedFuelTypes
  ///
  /// In en, this message translates to:
  /// **'Fuel types are predefined and cannot be changed. Select one when setting up a vehicle.'**
  String get maintenanceManageDataFixedFuelTypes;

  /// Legacy key: maintenance.manageData.lists
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get maintenanceManageDataLists;

  /// Legacy key: maintenance.manageData.savedCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} saved} few{{count} saved} many{{count} saved} other{{count} saved}}'**
  String maintenanceManageDataSavedCount(int count);

  /// Legacy key: maintenance.manageData.subtitle
  ///
  /// In en, this message translates to:
  /// **'Manage the lists used when logging fuel, expenses and services.'**
  String get maintenanceManageDataSubtitle;

  /// Legacy key: maintenance.manageData.title
  ///
  /// In en, this message translates to:
  /// **'Manage data'**
  String get maintenanceManageDataTitle;

  /// Legacy key: maintenance.monthlyRecap.better
  ///
  /// In en, this message translates to:
  /// **'Fuel consumption {percent}% lower than the previous month'**
  String maintenanceMonthlyRecapBetter(Object percent);

  /// Legacy key: maintenance.monthlyRecap.income
  ///
  /// In en, this message translates to:
  /// **'Income: {value}'**
  String maintenanceMonthlyRecapIncome(Object value);

  /// Legacy key: maintenance.monthlyRecap.same
  ///
  /// In en, this message translates to:
  /// **'Fuel consumption unchanged from the previous month'**
  String get maintenanceMonthlyRecapSame;

  /// Legacy key: maintenance.monthlyRecap.summary
  ///
  /// In en, this message translates to:
  /// **'Monthly spending · recorded distance · fuel consumption'**
  String get maintenanceMonthlyRecapSummary;

  /// Legacy key: maintenance.monthlyRecap.worse
  ///
  /// In en, this message translates to:
  /// **'Fuel consumption {percent}% higher than the previous month'**
  String maintenanceMonthlyRecapWorse(Object percent);

  /// Legacy key: maintenance.noVehicle
  ///
  /// In en, this message translates to:
  /// **'No vehicle'**
  String get maintenanceNoVehicle;

  /// Legacy key: maintenance.quickLog.amount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get maintenanceQuickLogAmount;

  /// Legacy key: maintenance.quickLog.amountGreater
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than 0.'**
  String get maintenanceQuickLogAmountGreater;

  /// Legacy key: maintenance.quickLog.amountPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 25.50'**
  String get maintenanceQuickLogAmountPlaceholder;

  /// Legacy key: maintenance.quickLog.categories.Cleaning
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get maintenanceQuickLogCategoriesCleaning;

  /// Legacy key: maintenance.quickLog.categories.Fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get maintenanceQuickLogCategoriesFuel;

  /// Legacy key: maintenance.quickLog.categories.Insurance
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get maintenanceQuickLogCategoriesInsurance;

  /// Legacy key: maintenance.quickLog.categories.Maintenance
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenanceQuickLogCategoriesMaintenance;

  /// Legacy key: maintenance.quickLog.categories.Other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get maintenanceQuickLogCategoriesOther;

  /// Legacy key: maintenance.quickLog.categories.Parking
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get maintenanceQuickLogCategoriesParking;

  /// Legacy key: maintenance.quickLog.categories.Tolls
  ///
  /// In en, this message translates to:
  /// **'Tolls'**
  String get maintenanceQuickLogCategoriesTolls;

  /// Legacy key: maintenance.quickLog.category
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get maintenanceQuickLogCategory;

  /// Legacy key: maintenance.quickLog.categoryRequired
  ///
  /// In en, this message translates to:
  /// **'Category is required.'**
  String get maintenanceQuickLogCategoryRequired;

  /// Legacy key: maintenance.quickLog.customCategory
  ///
  /// In en, this message translates to:
  /// **'Or type a custom category'**
  String get maintenanceQuickLogCustomCategory;

  /// Legacy key: maintenance.quickLog.description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get maintenanceQuickLogDescription;

  /// Legacy key: maintenance.quickLog.descriptionPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Oil change'**
  String get maintenanceQuickLogDescriptionPlaceholder;

  /// Legacy key: maintenance.quickLog.discount
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get maintenanceQuickLogDiscount;

  /// Legacy key: maintenance.quickLog.discountExceedsAmount
  ///
  /// In en, this message translates to:
  /// **'Discount cannot exceed the amount.'**
  String get maintenanceQuickLogDiscountExceedsAmount;

  /// Legacy key: maintenance.quickLog.expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get maintenanceQuickLogExpense;

  /// Legacy key: maintenance.quickLog.fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get maintenanceQuickLogFuel;

  /// Legacy key: maintenance.quickLog.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer reading'**
  String get maintenanceQuickLogOdometer;

  /// Legacy key: maintenance.quickLog.priceHint
  ///
  /// In en, this message translates to:
  /// **'Required — liters and total cost are calculated from it'**
  String get maintenanceQuickLogPriceHint;

  /// Legacy key: maintenance.quickLog.title
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get maintenanceQuickLogTitle;

  /// Legacy key: maintenance.quickLog.totalCost
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get maintenanceQuickLogTotalCost;

  /// Legacy key: maintenance.quickLog.totalMustBeGreater
  ///
  /// In en, this message translates to:
  /// **'Total cost must be greater than 0.'**
  String get maintenanceQuickLogTotalMustBeGreater;

  /// Legacy key: maintenance.quickLog.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceQuickLogVehicle;

  /// Legacy key: maintenance.quickLog.vehicleOdometer
  ///
  /// In en, this message translates to:
  /// **'Vehicle odometer: {value}'**
  String maintenanceQuickLogVehicleOdometer(Object value);

  /// Legacy key: maintenance.readingForm.addReading
  ///
  /// In en, this message translates to:
  /// **'Add reading'**
  String get maintenanceReadingFormAddReading;

  /// Legacy key: maintenance.readingForm.currentOdometer
  ///
  /// In en, this message translates to:
  /// **'Current odometer ({unit})'**
  String maintenanceReadingFormCurrentOdometer(Object unit);

  /// Legacy key: maintenance.readingForm.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceReadingFormDriver;

  /// Legacy key: maintenance.readingForm.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Reading'**
  String get maintenanceReadingFormEdit;

  /// Legacy key: maintenance.readingForm.lastRecorded
  ///
  /// In en, this message translates to:
  /// **'Last recorded: {value} (must be greater)'**
  String maintenanceReadingFormLastRecorded(Object value);

  /// Legacy key: maintenance.readingForm.new
  ///
  /// In en, this message translates to:
  /// **'New Reading'**
  String get maintenanceReadingFormNew;

  /// Legacy key: maintenance.readingForm.note
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get maintenanceReadingFormNote;

  /// Legacy key: maintenance.readingForm.notePlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional note…'**
  String get maintenanceReadingFormNotePlaceholder;

  /// Legacy key: maintenance.readingForm.odometerGreater
  ///
  /// In en, this message translates to:
  /// **'Must be greater than the last recorded value ({value}).'**
  String maintenanceReadingFormOdometerGreater(Object value);

  /// Legacy key: maintenance.readingForm.odometerPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 45000'**
  String get maintenanceReadingFormOdometerPlaceholder;

  /// Legacy key: maintenance.readingForm.selectDriver
  ///
  /// In en, this message translates to:
  /// **'Select driver'**
  String get maintenanceReadingFormSelectDriver;

  /// Legacy key: maintenance.readingForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceReadingFormVehicle;

  /// Legacy key: maintenance.recordTypes.checklist
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get maintenanceRecordTypesChecklist;

  /// Legacy key: maintenance.recordTypes.expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get maintenanceRecordTypesExpense;

  /// Legacy key: maintenance.recordTypes.fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get maintenanceRecordTypesFuel;

  /// Legacy key: maintenance.recordTypes.income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get maintenanceRecordTypesIncome;

  /// Legacy key: maintenance.recordTypes.reading
  ///
  /// In en, this message translates to:
  /// **'Meter Reading'**
  String get maintenanceRecordTypesReading;

  /// Legacy key: maintenance.recordTypes.reminder
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get maintenanceRecordTypesReminder;

  /// Legacy key: maintenance.recordTypes.route
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get maintenanceRecordTypesRoute;

  /// Legacy key: maintenance.recordTypes.service
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get maintenanceRecordTypesService;

  /// Legacy key: maintenance.reminderForm.byDate
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get maintenanceReminderFormByDate;

  /// Legacy key: maintenance.reminderForm.byOdometer
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String maintenanceReminderFormByOdometer(Object unit);

  /// Legacy key: maintenance.reminderForm.create
  ///
  /// In en, this message translates to:
  /// **'Create reminder'**
  String get maintenanceReminderFormCreate;

  /// Legacy key: maintenance.reminderForm.current
  ///
  /// In en, this message translates to:
  /// **'Current: {value}'**
  String maintenanceReminderFormCurrent(Object value);

  /// Legacy key: maintenance.reminderForm.days
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get maintenanceReminderFormDays;

  /// Legacy key: maintenance.reminderForm.doneHintExpense
  ///
  /// In en, this message translates to:
  /// **'Marking this reminder as done records it as a new expense.'**
  String get maintenanceReminderFormDoneHintExpense;

  /// Legacy key: maintenance.reminderForm.doneHintExpenseRecurring
  ///
  /// In en, this message translates to:
  /// **'Marking this reminder as done records it as a new expense. It then advances to the next occurrence.'**
  String get maintenanceReminderFormDoneHintExpenseRecurring;

  /// Legacy key: maintenance.reminderForm.doneHintService
  ///
  /// In en, this message translates to:
  /// **'Marking this reminder as done records it as a new service.'**
  String get maintenanceReminderFormDoneHintService;

  /// Legacy key: maintenance.reminderForm.doneHintServiceRecurring
  ///
  /// In en, this message translates to:
  /// **'Marking this reminder as done records it as a new service. It then advances to the next occurrence.'**
  String get maintenanceReminderFormDoneHintServiceRecurring;

  /// Legacy key: maintenance.reminderForm.dueOdometer
  ///
  /// In en, this message translates to:
  /// **'Due odometer'**
  String get maintenanceReminderFormDueOdometer;

  /// Legacy key: maintenance.reminderForm.dueOdometerPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 50000'**
  String get maintenanceReminderFormDueOdometerPlaceholder;

  /// Legacy key: maintenance.reminderForm.dueOdometerWithUnit
  ///
  /// In en, this message translates to:
  /// **'Due odometer ({unit})'**
  String maintenanceReminderFormDueOdometerWithUnit(Object unit);

  /// Legacy key: maintenance.reminderForm.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Reminder'**
  String get maintenanceReminderFormEdit;

  /// Legacy key: maintenance.reminderForm.every
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get maintenanceReminderFormEvery;

  /// Legacy key: maintenance.reminderForm.everyPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 2'**
  String get maintenanceReminderFormEveryPlaceholder;

  /// Legacy key: maintenance.reminderForm.expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get maintenanceReminderFormExpense;

  /// Legacy key: maintenance.reminderForm.expenseType
  ///
  /// In en, this message translates to:
  /// **'Expense type'**
  String get maintenanceReminderFormExpenseType;

  /// Legacy key: maintenance.reminderForm.frequency
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get maintenanceReminderFormFrequency;

  /// Legacy key: maintenance.reminderForm.intervalInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a repeat interval greater than 0.'**
  String get maintenanceReminderFormIntervalInvalid;

  /// Legacy key: maintenance.reminderForm.maintenance
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenanceReminderFormMaintenance;

  /// Legacy key: maintenance.reminderForm.months
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get maintenanceReminderFormMonths;

  /// Legacy key: maintenance.reminderForm.new
  ///
  /// In en, this message translates to:
  /// **'New Reminder'**
  String get maintenanceReminderFormNew;

  /// Legacy key: maintenance.reminderForm.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceReminderFormNotes;

  /// Legacy key: maintenance.reminderForm.oneTime
  ///
  /// In en, this message translates to:
  /// **'One time'**
  String get maintenanceReminderFormOneTime;

  /// Legacy key: maintenance.reminderForm.period
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get maintenanceReminderFormPeriod;

  /// Legacy key: maintenance.reminderForm.recurring
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get maintenanceReminderFormRecurring;

  /// Legacy key: maintenance.reminderForm.remindMeBy
  ///
  /// In en, this message translates to:
  /// **'Remind me by'**
  String get maintenanceReminderFormRemindMeBy;

  /// Legacy key: maintenance.reminderForm.reminderType
  ///
  /// In en, this message translates to:
  /// **'Reminder type'**
  String get maintenanceReminderFormReminderType;

  /// Legacy key: maintenance.reminderForm.repeatEvery
  ///
  /// In en, this message translates to:
  /// **'Repeat every ({unit})'**
  String maintenanceReminderFormRepeatEvery(Object unit);

  /// Legacy key: maintenance.reminderForm.repeatEveryPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 5000'**
  String get maintenanceReminderFormRepeatEveryPlaceholder;

  /// Legacy key: maintenance.reminderForm.repeatInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of times.'**
  String get maintenanceReminderFormRepeatInvalid;

  /// Legacy key: maintenance.reminderForm.repeatTimes
  ///
  /// In en, this message translates to:
  /// **'Repeat times (empty = forever)'**
  String get maintenanceReminderFormRepeatTimes;

  /// Legacy key: maintenance.reminderForm.repeatTimesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 3'**
  String get maintenanceReminderFormRepeatTimesPlaceholder;

  /// Legacy key: maintenance.reminderForm.saveAndAddAnother
  ///
  /// In en, this message translates to:
  /// **'Save and add another'**
  String get maintenanceReminderFormSaveAndAddAnother;

  /// Legacy key: maintenance.reminderForm.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get maintenanceReminderFormSaveChanges;

  /// Legacy key: maintenance.reminderForm.saving
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get maintenanceReminderFormSaving;

  /// Legacy key: maintenance.reminderForm.selectExpenseType
  ///
  /// In en, this message translates to:
  /// **'Select an expense type.'**
  String get maintenanceReminderFormSelectExpenseType;

  /// Legacy key: maintenance.reminderForm.selectServiceType
  ///
  /// In en, this message translates to:
  /// **'Select a service type.'**
  String get maintenanceReminderFormSelectServiceType;

  /// Legacy key: maintenance.reminderForm.selectTemplate
  ///
  /// In en, this message translates to:
  /// **'Select template'**
  String get maintenanceReminderFormSelectTemplate;

  /// Legacy key: maintenance.reminderForm.selectType
  ///
  /// In en, this message translates to:
  /// **'Select type'**
  String get maintenanceReminderFormSelectType;

  /// Legacy key: maintenance.reminderForm.serviceType
  ///
  /// In en, this message translates to:
  /// **'Service type'**
  String get maintenanceReminderFormServiceType;

  /// Legacy key: maintenance.reminderForm.template
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get maintenanceReminderFormTemplate;

  /// Legacy key: maintenance.reminderForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceReminderFormVehicle;

  /// Legacy key: maintenance.reminderForm.weeks
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get maintenanceReminderFormWeeks;

  /// Legacy key: maintenance.reminderLogSaveFailed
  ///
  /// In en, this message translates to:
  /// **'Could not save the log. The reminder was not changed. Please try again.'**
  String get maintenanceReminderLogSaveFailed;

  /// Legacy key: maintenance.remindersTitle
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get maintenanceRemindersTitle;

  /// Legacy key: maintenance.reports.acrossTanks
  ///
  /// In en, this message translates to:
  /// **'across tanks'**
  String get maintenanceReportsAcrossTanks;

  /// Legacy key: maintenance.reports.all
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get maintenanceReportsAll;

  /// Legacy key: maintenance.reports.avgCostPerKwh
  ///
  /// In en, this message translates to:
  /// **'Avg cost/kWh'**
  String get maintenanceReportsAvgCostPerKwh;

  /// Legacy key: maintenance.reports.avgEfficiency
  ///
  /// In en, this message translates to:
  /// **'Avg efficiency'**
  String get maintenanceReportsAvgEfficiency;

  /// Legacy key: maintenance.reports.avgElectricEfficiency
  ///
  /// In en, this message translates to:
  /// **'Avg efficiency'**
  String get maintenanceReportsAvgElectricEfficiency;

  /// Legacy key: maintenance.reports.batteryHealth
  ///
  /// In en, this message translates to:
  /// **'Battery health'**
  String get maintenanceReportsBatteryHealth;

  /// Legacy key: maintenance.reports.batteryHealthBaseline
  ///
  /// In en, this message translates to:
  /// **'Baseline'**
  String get maintenanceReportsBatteryHealthBaseline;

  /// Legacy key: maintenance.reports.batteryHealthHint
  ///
  /// In en, this message translates to:
  /// **'Record the battery capacity on a charge log to track degradation over the odometer.'**
  String get maintenanceReportsBatteryHealthHint;

  /// Legacy key: maintenance.reports.batteryHealthLatest
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get maintenanceReportsBatteryHealthLatest;

  /// Legacy key: maintenance.reports.batteryHealthLost
  ///
  /// In en, this message translates to:
  /// **'Capacity lost'**
  String get maintenanceReportsBatteryHealthLost;

  /// Legacy key: maintenance.reports.batteryHealthStable
  ///
  /// In en, this message translates to:
  /// **'No measurable loss yet'**
  String get maintenanceReportsBatteryHealthStable;

  /// Legacy key: maintenance.reports.chargingAnalytics
  ///
  /// In en, this message translates to:
  /// **'Charging analytics'**
  String get maintenanceReportsChargingAnalytics;

  /// Legacy key: maintenance.reports.chargingEffHint
  ///
  /// In en, this message translates to:
  /// **'Log at least two charges with odometer readings to see the trend.'**
  String get maintenanceReportsChargingEffHint;

  /// Legacy key: maintenance.reports.chargingEffTrend
  ///
  /// In en, this message translates to:
  /// **'Efficiency trend'**
  String get maintenanceReportsChargingEffTrend;

  /// Legacy key: maintenance.reports.costPerHour
  ///
  /// In en, this message translates to:
  /// **'Cost / hour'**
  String get maintenanceReportsCostPerHour;

  /// Legacy key: maintenance.reports.driverReports. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Driver reports'**
  String get maintenanceReportsDriverReports;

  /// Legacy key: maintenance.reports.efficiencyHint
  ///
  /// In en, this message translates to:
  /// **'Log at least two fill-ups with odometer readings to see the trend.'**
  String get maintenanceReportsEfficiencyHint;

  /// Legacy key: maintenance.reports.efficiencyTrend
  ///
  /// In en, this message translates to:
  /// **'Efficiency trend'**
  String get maintenanceReportsEfficiencyTrend;

  /// Legacy key: maintenance.reports.expense
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get maintenanceReportsExpense;

  /// Legacy key: maintenance.reports.expensesByCategory
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get maintenanceReportsExpensesByCategory;

  /// Legacy key: maintenance.reports.filterAll
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String maintenanceReportsFilterAll(int count);

  /// Legacy key: maintenance.reports.filterExpense
  ///
  /// In en, this message translates to:
  /// **'Expense ({count})'**
  String maintenanceReportsFilterExpense(int count);

  /// Legacy key: maintenance.reports.filterFuel
  ///
  /// In en, this message translates to:
  /// **'Fuel ({count})'**
  String maintenanceReportsFilterFuel(int count);

  /// Legacy key: maintenance.reports.filterService
  ///
  /// In en, this message translates to:
  /// **'Service ({count})'**
  String maintenanceReportsFilterService(int count);

  /// Legacy key: maintenance.reports.fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get maintenanceReportsFuel;

  /// Legacy key: maintenance.reports.homeCheaper
  ///
  /// In en, this message translates to:
  /// **'Home charging is {value} cheaper per kWh.'**
  String maintenanceReportsHomeCheaper(Object value);

  /// Legacy key: maintenance.reports.homeLabel
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get maintenanceReportsHomeLabel;

  /// Legacy key: maintenance.reports.hourMeterHint
  ///
  /// In en, this message translates to:
  /// **'Log readings and costs to see the cost per operating hour.'**
  String get maintenanceReportsHourMeterHint;

  /// Legacy key: maintenance.reports.hourMeterTitle
  ///
  /// In en, this message translates to:
  /// **'Hour meter'**
  String get maintenanceReportsHourMeterTitle;

  /// Legacy key: maintenance.reports.hoursTracked
  ///
  /// In en, this message translates to:
  /// **'Hours tracked'**
  String get maintenanceReportsHoursTracked;

  /// Legacy key: maintenance.reports.incomeCount. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} entry} other{{count} entries}}'**
  String maintenanceReportsIncomeCount(int count);

  /// Legacy key: maintenance.reports.incomePerHour
  ///
  /// In en, this message translates to:
  /// **'Income / hour'**
  String get maintenanceReportsIncomePerHour;

  /// Legacy key: maintenance.reports.incomePerTrip. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Per trip'**
  String get maintenanceReportsIncomePerTrip;

  /// Legacy key: maintenance.reports.incomeTitle. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Income & reimbursements'**
  String get maintenanceReportsIncomeTitle;

  /// Legacy key: maintenance.reports.incomeTotal. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get maintenanceReportsIncomeTotal;

  /// Legacy key: maintenance.reports.locationCompareHint
  ///
  /// In en, this message translates to:
  /// **'Tag charges as home or public to compare what each one costs.'**
  String get maintenanceReportsLocationCompareHint;

  /// Legacy key: maintenance.reports.locationCostCompare
  ///
  /// In en, this message translates to:
  /// **'Home vs public'**
  String get maintenanceReportsLocationCostCompare;

  /// Legacy key: maintenance.reports.logFirstRecord
  ///
  /// In en, this message translates to:
  /// **'Add a log to see your activity here.'**
  String get maintenanceReportsLogFirstRecord;

  /// Legacy key: maintenance.reports.logFuelNow
  ///
  /// In en, this message translates to:
  /// **'Log fuel now'**
  String get maintenanceReportsLogFuelNow;

  /// Legacy key: maintenance.reports.markDoneTitle
  ///
  /// In en, this message translates to:
  /// **'Mark {title} as done'**
  String maintenanceReportsMarkDoneTitle(Object title);

  /// Legacy key: maintenance.reports.monthlySpend
  ///
  /// In en, this message translates to:
  /// **'Monthly spend'**
  String get maintenanceReportsMonthlySpend;

  /// Legacy key: maintenance.reports.netAfterCosts. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get maintenanceReportsNetAfterCosts;

  /// Legacy key: maintenance.reports.noCategoryExpenses
  ///
  /// In en, this message translates to:
  /// **'No {category} expenses in this period.'**
  String maintenanceReportsNoCategoryExpenses(Object category);

  /// Legacy key: maintenance.reports.noExpenses
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded yet.'**
  String get maintenanceReportsNoExpenses;

  /// Legacy key: maintenance.reports.noServices
  ///
  /// In en, this message translates to:
  /// **'No service records in this period.'**
  String get maintenanceReportsNoServices;

  /// Legacy key: maintenance.reports.preventiveShare
  ///
  /// In en, this message translates to:
  /// **'Preventive is {value}% of service spend'**
  String maintenanceReportsPreventiveShare(Object value);

  /// Legacy key: maintenance.reports.publicCheaper
  ///
  /// In en, this message translates to:
  /// **'Public charging is {value} cheaper per kWh.'**
  String maintenanceReportsPublicCheaper(Object value);

  /// Legacy key: maintenance.reports.publicLabel
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get maintenanceReportsPublicLabel;

  /// Legacy key: maintenance.reports.range12m
  ///
  /// In en, this message translates to:
  /// **'12 months'**
  String get maintenanceReportsRange12m;

  /// Legacy key: maintenance.reports.range30
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get maintenanceReportsRange30;

  /// Legacy key: maintenance.reports.range7
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get maintenanceReportsRange7;

  /// Legacy key: maintenance.reports.rangeAll
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get maintenanceReportsRangeAll;

  /// Legacy key: maintenance.reports.serviceCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} service} other{{count} services}}'**
  String maintenanceReportsServiceCount(int count);

  /// Legacy key: maintenance.reports.serviceSpendSplit
  ///
  /// In en, this message translates to:
  /// **'Service spend split'**
  String get maintenanceReportsServiceSpendSplit;

  /// Legacy key: maintenance.reports.showing
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} records'**
  String maintenanceReportsShowing(Object shown, Object total);

  /// Legacy key: maintenance.reports.showingFiltered
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} records (filtered)'**
  String maintenanceReportsShowingFiltered(Object shown, Object total);

  /// Legacy key: maintenance.reports.thisMonth
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get maintenanceReportsThisMonth;

  /// Legacy key: maintenance.reports.title
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get maintenanceReportsTitle;

  /// Legacy key: maintenance.reports.totalEnergy
  ///
  /// In en, this message translates to:
  /// **'Total energy'**
  String get maintenanceReportsTotalEnergy;

  /// Legacy key: maintenance.reports.totalExpenses
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Total · {count} expense} few{Total · {count} expenses} many{Total · {count} expenses} other{Total · {count} expenses}}'**
  String maintenanceReportsTotalExpenses(int count);

  /// Legacy key: maintenance.reports.totalSpend
  ///
  /// In en, this message translates to:
  /// **'total spend'**
  String get maintenanceReportsTotalSpend;

  /// Legacy key: maintenance.reports.tripEconomics. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Trip economics'**
  String get maintenanceReportsTripEconomics;

  /// Legacy key: maintenance.reports.tripTotals. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Routes: {income} income · {pay} reimbursements · {net} net'**
  String maintenanceReportsTripTotals(Object income, Object pay, Object net);

  /// Legacy key: maintenance.reports.tryDifferentSearch
  ///
  /// In en, this message translates to:
  /// **'Try a different search term or filter.'**
  String get maintenanceReportsTryDifferentSearch;

  /// Legacy key: maintenance.routeForm.addRoute
  ///
  /// In en, this message translates to:
  /// **'Add route'**
  String get maintenanceRouteFormAddRoute;

  /// Legacy key: maintenance.routeForm.amount
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get maintenanceRouteFormAmount;

  /// Legacy key: maintenance.routeForm.cargoRequired
  ///
  /// In en, this message translates to:
  /// **'Select a cargo type.'**
  String get maintenanceRouteFormCargoRequired;

  /// Legacy key: maintenance.routeForm.cargoType
  ///
  /// In en, this message translates to:
  /// **'Cargo type'**
  String get maintenanceRouteFormCargoType;

  /// Legacy key: maintenance.routeForm.contractor
  ///
  /// In en, this message translates to:
  /// **'Contractor'**
  String get maintenanceRouteFormContractor;

  /// Legacy key: maintenance.routeForm.contractorPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. ABC Logistics'**
  String get maintenanceRouteFormContractorPlaceholder;

  /// Legacy key: maintenance.routeForm.destination
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get maintenanceRouteFormDestination;

  /// Legacy key: maintenance.routeForm.destinationRequired
  ///
  /// In en, this message translates to:
  /// **'Select the destination place.'**
  String get maintenanceRouteFormDestinationRequired;

  /// Legacy key: maintenance.routeForm.distance
  ///
  /// In en, this message translates to:
  /// **'Distance: {value}'**
  String maintenanceRouteFormDistance(Object value);

  /// Legacy key: maintenance.routeForm.distanceValue
  ///
  /// In en, this message translates to:
  /// **'Distance: {value} {unit}'**
  String maintenanceRouteFormDistanceValue(Object value, Object unit);

  /// Legacy key: maintenance.routeForm.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceRouteFormDriver;

  /// Legacy key: maintenance.routeForm.driverReimbursement. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Driver reimbursement'**
  String get maintenanceRouteFormDriverReimbursement;

  /// Legacy key: maintenance.routeForm.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Route'**
  String get maintenanceRouteFormEdit;

  /// Legacy key: maintenance.routeForm.endOdoInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid end odometer.'**
  String get maintenanceRouteFormEndOdoInvalid;

  /// Legacy key: maintenance.routeForm.endOdometer
  ///
  /// In en, this message translates to:
  /// **'End odometer'**
  String get maintenanceRouteFormEndOdometer;

  /// Legacy key: maintenance.routeForm.freight
  ///
  /// In en, this message translates to:
  /// **'Freight'**
  String get maintenanceRouteFormFreight;

  /// Legacy key: maintenance.routeForm.freightInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid freight value.'**
  String get maintenanceRouteFormFreightInvalid;

  /// Legacy key: maintenance.routeForm.freightPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 300.00'**
  String get maintenanceRouteFormFreightPlaceholder;

  /// Legacy key: maintenance.routeForm.freightValue
  ///
  /// In en, this message translates to:
  /// **'Freight value'**
  String get maintenanceRouteFormFreightValue;

  /// Legacy key: maintenance.routeForm.installments
  ///
  /// In en, this message translates to:
  /// **'Installments (empty = full payment)'**
  String get maintenanceRouteFormInstallments;

  /// Legacy key: maintenance.routeForm.installmentsInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of installments.'**
  String get maintenanceRouteFormInstallmentsInvalid;

  /// Legacy key: maintenance.routeForm.new
  ///
  /// In en, this message translates to:
  /// **'New Route'**
  String get maintenanceRouteFormNew;

  /// Legacy key: maintenance.routeForm.note
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get maintenanceRouteFormNote;

  /// Legacy key: maintenance.routeForm.notePlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional note…'**
  String get maintenanceRouteFormNotePlaceholder;

  /// Legacy key: maintenance.routeForm.origin
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get maintenanceRouteFormOrigin;

  /// Legacy key: maintenance.routeForm.rateInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value per unit.'**
  String get maintenanceRouteFormRateInvalid;

  /// Legacy key: maintenance.routeForm.reason
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get maintenanceRouteFormReason;

  /// Legacy key: maintenance.routeForm.routeType
  ///
  /// In en, this message translates to:
  /// **'Route type'**
  String get maintenanceRouteFormRouteType;

  /// Legacy key: maintenance.routeForm.selectCargo
  ///
  /// In en, this message translates to:
  /// **'Select cargo type'**
  String get maintenanceRouteFormSelectCargo;

  /// Legacy key: maintenance.routeForm.selectDestination
  ///
  /// In en, this message translates to:
  /// **'Select destination place'**
  String get maintenanceRouteFormSelectDestination;

  /// Legacy key: maintenance.routeForm.selectDriver
  ///
  /// In en, this message translates to:
  /// **'Select driver'**
  String get maintenanceRouteFormSelectDriver;

  /// Legacy key: maintenance.routeForm.selectOrigin
  ///
  /// In en, this message translates to:
  /// **'Select origin place'**
  String get maintenanceRouteFormSelectOrigin;

  /// Legacy key: maintenance.routeForm.selectOriginError
  ///
  /// In en, this message translates to:
  /// **'Select the origin place.'**
  String get maintenanceRouteFormSelectOriginError;

  /// Legacy key: maintenance.routeForm.selectReason
  ///
  /// In en, this message translates to:
  /// **'Select reason'**
  String get maintenanceRouteFormSelectReason;

  /// Legacy key: maintenance.routeForm.selectUnit
  ///
  /// In en, this message translates to:
  /// **'Select unit'**
  String get maintenanceRouteFormSelectUnit;

  /// Legacy key: maintenance.routeForm.startHint
  ///
  /// In en, this message translates to:
  /// **'Car\'s current odometer: {value} (start must not be less)'**
  String maintenanceRouteFormStartHint(Object value);

  /// Legacy key: maintenance.routeForm.startOdoInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a valid start odometer.'**
  String get maintenanceRouteFormStartOdoInvalid;

  /// Legacy key: maintenance.routeForm.startOdoTooSmall
  ///
  /// In en, this message translates to:
  /// **'Must not be less than the car\'s current odometer ({value}).'**
  String maintenanceRouteFormStartOdoTooSmall(Object value);

  /// Legacy key: maintenance.routeForm.startOdometer
  ///
  /// In en, this message translates to:
  /// **'Start odometer'**
  String get maintenanceRouteFormStartOdometer;

  /// Legacy key: maintenance.routeForm.total
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get maintenanceRouteFormTotal;

  /// Legacy key: maintenance.routeForm.trip
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get maintenanceRouteFormTrip;

  /// Legacy key: maintenance.routeForm.tripIncome. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Trip income'**
  String get maintenanceRouteFormTripIncome;

  /// Legacy key: maintenance.routeForm.tripNet. Legacy ar/ru lacked it; translated for UX Phase 1 (2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Trip net: {value}'**
  String maintenanceRouteFormTripNet(Object value);

  /// Legacy key: maintenance.routeForm.unit
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get maintenanceRouteFormUnit;

  /// Legacy key: maintenance.routeForm.valuePer
  ///
  /// In en, this message translates to:
  /// **'Value per {unit}'**
  String maintenanceRouteFormValuePer(Object unit);

  /// Legacy key: maintenance.routeForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceRouteFormVehicle;

  /// Legacy key: maintenance.routeForm.volume
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get maintenanceRouteFormVolume;

  /// Legacy key: maintenance.routeForm.weight
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get maintenanceRouteFormWeight;

  /// Legacy key: maintenance.safety.adblue
  ///
  /// In en, this message translates to:
  /// **'AdBlue level'**
  String get maintenanceSafetyAdblue;

  /// Legacy key: maintenance.safety.brakes
  ///
  /// In en, this message translates to:
  /// **'Brake pads'**
  String get maintenanceSafetyBrakes;

  /// Legacy key: maintenance.safety.checked
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get maintenanceSafetyChecked;

  /// Legacy key: maintenance.safety.configure
  ///
  /// In en, this message translates to:
  /// **'Adjust {name} reminder'**
  String maintenanceSafetyConfigure(Object name);

  /// Legacy key: maintenance.safety.daysLabel
  ///
  /// In en, this message translates to:
  /// **'Days (1-365)'**
  String get maintenanceSafetyDaysLabel;

  /// Legacy key: maintenance.safety.due
  ///
  /// In en, this message translates to:
  /// **'Check due now'**
  String get maintenanceSafetyDue;

  /// Legacy key: maintenance.safety.first
  ///
  /// In en, this message translates to:
  /// **'Remind me at whichever threshold comes first.'**
  String get maintenanceSafetyFirst;

  /// Legacy key: maintenance.safety.free
  ///
  /// In en, this message translates to:
  /// **'Routine inspection - a zero-cost check can be saved.'**
  String get maintenanceSafetyFree;

  /// Legacy key: maintenance.safety.guidance
  ///
  /// In en, this message translates to:
  /// **'Suggested inspection prompts, not replacement schedules. Follow your vehicle manual. Check cold tire pressure at least monthly and before long trips; a flat tire needs immediate attention.'**
  String get maintenanceSafetyGuidance;

  /// Legacy key: maintenance.safety.interval
  ///
  /// In en, this message translates to:
  /// **'Every {logs} logs or {days} days'**
  String maintenanceSafetyInterval(Object logs, Object days);

  /// Legacy key: maintenance.safety.invalid
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers within the indicated ranges.'**
  String get maintenanceSafetyInvalid;

  /// Legacy key: maintenance.safety.later
  ///
  /// In en, this message translates to:
  /// **'Remind me tomorrow'**
  String get maintenanceSafetyLater;

  /// Legacy key: maintenance.safety.log
  ///
  /// In en, this message translates to:
  /// **'Log {name} check'**
  String maintenanceSafetyLog(Object name);

  /// Legacy key: maintenance.safety.logCheck
  ///
  /// In en, this message translates to:
  /// **'Log check'**
  String get maintenanceSafetyLogCheck;

  /// Legacy key: maintenance.safety.logsLabel
  ///
  /// In en, this message translates to:
  /// **'Saved logs (1-100)'**
  String get maintenanceSafetyLogsLabel;

  /// Legacy key: maintenance.safety.openPopup
  ///
  /// In en, this message translates to:
  /// **'View checks and adjust them in vehicle settings'**
  String get maintenanceSafetyOpenPopup;

  /// Legacy key: maintenance.safety.pause
  ///
  /// In en, this message translates to:
  /// **'Pause this reminder'**
  String get maintenanceSafetyPause;

  /// Legacy key: maintenance.safety.paused
  ///
  /// In en, this message translates to:
  /// **'Paused - adjust to resume'**
  String get maintenanceSafetyPaused;

  /// Legacy key: maintenance.safety.prompt_adblue
  ///
  /// In en, this message translates to:
  /// **'Please check your AdBlue/DEF level and refill if indicated.'**
  String get maintenanceSafetyPromptAdblue;

  /// Legacy key: maintenance.safety.prompt_brakes
  ///
  /// In en, this message translates to:
  /// **'Please inspect your brake pads or arrange a service inspection.'**
  String get maintenanceSafetyPromptBrakes;

  /// Legacy key: maintenance.safety.prompt_tires
  ///
  /// In en, this message translates to:
  /// **'Please check your tire pressure and inspect the tires.'**
  String get maintenanceSafetyPromptTires;

  /// Legacy key: maintenance.safety.prompt_washer
  ///
  /// In en, this message translates to:
  /// **'Please check the windshield washer fluid and refill if needed.'**
  String get maintenanceSafetyPromptWasher;

  /// Legacy key: maintenance.safety.remaining
  ///
  /// In en, this message translates to:
  /// **'{count} logs left - by {date}'**
  String maintenanceSafetyRemaining(int count, Object date);

  /// Legacy key: maintenance.safety.settingsHint
  ///
  /// In en, this message translates to:
  /// **'Manage built-in checks for each vehicle'**
  String get maintenanceSafetySettingsHint;

  /// Legacy key: maintenance.safety.subtitle
  ///
  /// In en, this message translates to:
  /// **'Small checks, prompted by your saved logs or elapsed time.'**
  String get maintenanceSafetySubtitle;

  /// Legacy key: maintenance.safety.tires
  ///
  /// In en, this message translates to:
  /// **'Tire pressure'**
  String get maintenanceSafetyTires;

  /// Legacy key: maintenance.safety.title
  ///
  /// In en, this message translates to:
  /// **'Routine safety checks'**
  String get maintenanceSafetyTitle;

  /// Legacy key: maintenance.safety.washer
  ///
  /// In en, this message translates to:
  /// **'Windshield washer fluid'**
  String get maintenanceSafetyWasher;

  /// Legacy key: maintenance.serviceDue
  ///
  /// In en, this message translates to:
  /// **'Service for {vehicle} is due on {date}'**
  String maintenanceServiceDue(Object vehicle, Object date);

  /// Legacy key: maintenance.serviceForm.addService
  ///
  /// In en, this message translates to:
  /// **'Add service'**
  String get maintenanceServiceFormAddService;

  /// Legacy key: maintenance.serviceForm.addType
  ///
  /// In en, this message translates to:
  /// **'Add a new type…'**
  String get maintenanceServiceFormAddType;

  /// Legacy key: maintenance.serviceForm.costPerType
  ///
  /// In en, this message translates to:
  /// **'Cost per type'**
  String get maintenanceServiceFormCostPerType;

  /// Legacy key: maintenance.serviceForm.discount
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get maintenanceServiceFormDiscount;

  /// Legacy key: maintenance.serviceForm.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceServiceFormDriver;

  /// Legacy key: maintenance.serviceForm.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Service'**
  String get maintenanceServiceFormEdit;

  /// Legacy key: maintenance.serviceForm.kind.corrective
  ///
  /// In en, this message translates to:
  /// **'Corrective'**
  String get maintenanceServiceFormKindCorrective;

  /// Legacy key: maintenance.serviceForm.kind.other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get maintenanceServiceFormKindOther;

  /// Legacy key: maintenance.serviceForm.kind.preventive
  ///
  /// In en, this message translates to:
  /// **'Preventive'**
  String get maintenanceServiceFormKindPreventive;

  /// Legacy key: maintenance.serviceForm.lastRecorded
  ///
  /// In en, this message translates to:
  /// **'Last recorded: {value}'**
  String maintenanceServiceFormLastRecorded(Object value);

  /// Legacy key: maintenance.serviceForm.location
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get maintenanceServiceFormLocation;

  /// Legacy key: maintenance.serviceForm.nature
  ///
  /// In en, this message translates to:
  /// **'Maintenance nature'**
  String get maintenanceServiceFormNature;

  /// Legacy key: maintenance.serviceForm.new
  ///
  /// In en, this message translates to:
  /// **'New Service'**
  String get maintenanceServiceFormNew;

  /// Legacy key: maintenance.serviceForm.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get maintenanceServiceFormNotes;

  /// Legacy key: maintenance.serviceForm.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String maintenanceServiceFormOdometer(Object unit);

  /// Legacy key: maintenance.serviceForm.odometerPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 48000'**
  String get maintenanceServiceFormOdometerPlaceholder;

  /// Legacy key: maintenance.serviceForm.payment
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get maintenanceServiceFormPayment;

  /// Legacy key: maintenance.serviceForm.removeType
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String maintenanceServiceFormRemoveType(Object name);

  /// Legacy key: maintenance.serviceForm.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get maintenanceServiceFormSaveChanges;

  /// Legacy key: maintenance.serviceForm.saving
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get maintenanceServiceFormSaving;

  /// Legacy key: maintenance.serviceForm.selectDriver
  ///
  /// In en, this message translates to:
  /// **'Select driver'**
  String get maintenanceServiceFormSelectDriver;

  /// Legacy key: maintenance.serviceForm.selectLocation
  ///
  /// In en, this message translates to:
  /// **'Select location'**
  String get maintenanceServiceFormSelectLocation;

  /// Legacy key: maintenance.serviceForm.selectPayment
  ///
  /// In en, this message translates to:
  /// **'Select payment method'**
  String get maintenanceServiceFormSelectPayment;

  /// Legacy key: maintenance.serviceForm.selectServiceTypes
  ///
  /// In en, this message translates to:
  /// **'Select service types'**
  String get maintenanceServiceFormSelectServiceTypes;

  /// Legacy key: maintenance.serviceForm.selectType
  ///
  /// In en, this message translates to:
  /// **'Select at least one service type.'**
  String get maintenanceServiceFormSelectType;

  /// Legacy key: maintenance.serviceForm.serviceType
  ///
  /// In en, this message translates to:
  /// **'Service type ({count})'**
  String maintenanceServiceFormServiceType(int count);

  /// Legacy key: maintenance.serviceForm.serviceTypeLabel
  ///
  /// In en, this message translates to:
  /// **'Service type'**
  String get maintenanceServiceFormServiceTypeLabel;

  /// Legacy key: maintenance.serviceForm.title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get maintenanceServiceFormTitle;

  /// Legacy key: maintenance.serviceForm.titlePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Annual inspection service'**
  String get maintenanceServiceFormTitlePlaceholder;

  /// Legacy key: maintenance.serviceForm.total
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get maintenanceServiceFormTotal;

  /// Legacy key: maintenance.serviceForm.typesTitle
  ///
  /// In en, this message translates to:
  /// **'Service types'**
  String get maintenanceServiceFormTypesTitle;

  /// Legacy key: maintenance.serviceForm.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get maintenanceServiceFormVehicle;

  /// Legacy key: maintenance.status.dueSoon
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get maintenanceStatusDueSoon;

  /// Legacy key: maintenance.status.onTrack
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get maintenanceStatusOnTrack;

  /// Legacy key: maintenance.status.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get maintenanceStatusOverdue;

  /// Legacy key: maintenance.suggested.byDate
  ///
  /// In en, this message translates to:
  /// **'By due date'**
  String get maintenanceSuggestedByDate;

  /// Legacy key: maintenance.suggested.byMileage
  ///
  /// In en, this message translates to:
  /// **'By mileage or date'**
  String get maintenanceSuggestedByMileage;

  /// Legacy key: maintenance.suggested.custom
  ///
  /// In en, this message translates to:
  /// **'Scheduled Maintenance'**
  String get maintenanceSuggestedCustom;

  /// Legacy key: maintenance.suggested.hint
  ///
  /// In en, this message translates to:
  /// **'Set up a reminder or recurring service. Review the dates and intervals before saving.'**
  String get maintenanceSuggestedHint;

  /// Legacy key: maintenance.suggested.insurance
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get maintenanceSuggestedInsurance;

  /// Legacy key: maintenance.suggested.oil_change
  ///
  /// In en, this message translates to:
  /// **'Oil Change'**
  String get maintenanceSuggestedOilChange;

  /// Legacy key: maintenance.suggested.setup
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get maintenanceSuggestedSetup;

  /// Legacy key: maintenance.suggested.setupNamed
  ///
  /// In en, this message translates to:
  /// **'Set up {name}'**
  String maintenanceSuggestedSetupNamed(Object name);

  /// Legacy key: maintenance.suggested.taxes
  ///
  /// In en, this message translates to:
  /// **'Taxes'**
  String get maintenanceSuggestedTaxes;

  /// Legacy key: maintenance.suggested.tire_rotation
  ///
  /// In en, this message translates to:
  /// **'Tire Rotation'**
  String get maintenanceSuggestedTireRotation;

  /// Legacy key: maintenance.suggested.title
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get maintenanceSuggestedTitle;

  /// Legacy key: maintenance.timeline.checklist
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get maintenanceTimelineChecklist;

  /// Legacy key: maintenance.timeline.fuelStop
  ///
  /// In en, this message translates to:
  /// **'Fuel stop'**
  String get maintenanceTimelineFuelStop;

  /// Legacy key: maintenance.title
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenanceTitle;

  /// Legacy key: maintenance.unified.add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get maintenanceUnifiedAdd;

  /// Legacy key: maintenance.unified.all
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get maintenanceUnifiedAll;

  /// Legacy key: maintenance.unified.allClear
  ///
  /// In en, this message translates to:
  /// **'Nothing due soon'**
  String get maintenanceUnifiedAllClear;

  /// Legacy key: maintenance.unified.completedMonth
  ///
  /// In en, this message translates to:
  /// **'Completed this month'**
  String get maintenanceUnifiedCompletedMonth;

  /// Legacy key: maintenance.unified.confirmServiceLog
  ///
  /// In en, this message translates to:
  /// **'Open the service log for “{title}”? This reminder is completed only when you save the log.'**
  String maintenanceUnifiedConfirmServiceLog(Object title);

  /// Legacy key: maintenance.unified.confirmServiced
  ///
  /// In en, this message translates to:
  /// **'Mark “{title}” completed now? Recurring tasks advance to the next due point.'**
  String maintenanceUnifiedConfirmServiced(Object title);

  /// Legacy key: maintenance.unified.createAnyway
  ///
  /// In en, this message translates to:
  /// **'Create anyway'**
  String get maintenanceUnifiedCreateAnyway;

  /// Legacy key: maintenance.unified.dashboardTitle
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get maintenanceUnifiedDashboardTitle;

  /// Legacy key: maintenance.unified.duplicateMessage
  ///
  /// In en, this message translates to:
  /// **'An open task named “{name}” already exists for this vehicle. Open it or create another?'**
  String maintenanceUnifiedDuplicateMessage(Object name);

  /// Legacy key: maintenance.unified.duplicateTitle
  ///
  /// In en, this message translates to:
  /// **'Similar task already exists'**
  String get maintenanceUnifiedDuplicateTitle;

  /// Legacy key: maintenance.unified.editRepeating
  ///
  /// In en, this message translates to:
  /// **'Edit repeating reminder'**
  String get maintenanceUnifiedEditRepeating;

  /// Legacy key: maintenance.unified.empty
  ///
  /// In en, this message translates to:
  /// **'No items in this filter.'**
  String get maintenanceUnifiedEmpty;

  /// Legacy key: maintenance.unified.everyDays
  ///
  /// In en, this message translates to:
  /// **'Every {count} days'**
  String maintenanceUnifiedEveryDays(int count);

  /// Legacy key: maintenance.unified.everyDistance
  ///
  /// In en, this message translates to:
  /// **'Every {value}'**
  String maintenanceUnifiedEveryDistance(Object value);

  /// Legacy key: maintenance.unified.log
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get maintenanceUnifiedLog;

  /// Legacy key: maintenance.unified.logExpense
  ///
  /// In en, this message translates to:
  /// **'Log expense'**
  String get maintenanceUnifiedLogExpense;

  /// Legacy key: maintenance.unified.logService
  ///
  /// In en, this message translates to:
  /// **'Log service'**
  String get maintenanceUnifiedLogService;

  /// Legacy key: maintenance.unified.logServiceHint
  ///
  /// In en, this message translates to:
  /// **'Saving the service log completes this occurrence and advances the next due date or odometer.'**
  String get maintenanceUnifiedLogServiceHint;

  /// Legacy key: maintenance.unified.markDone
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get maintenanceUnifiedMarkDone;

  /// Legacy key: maintenance.unified.markServiced
  ///
  /// In en, this message translates to:
  /// **'Mark serviced'**
  String get maintenanceUnifiedMarkServiced;

  /// Legacy key: maintenance.unified.newService
  ///
  /// In en, this message translates to:
  /// **'Repeating reminder'**
  String get maintenanceUnifiedNewService;

  /// Legacy key: maintenance.unified.noDate
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get maintenanceUnifiedNoDate;

  /// Legacy key: maintenance.unified.oneTime
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get maintenanceUnifiedOneTime;

  /// Legacy key: maintenance.unified.openExisting
  ///
  /// In en, this message translates to:
  /// **'Open existing'**
  String get maintenanceUnifiedOpenExisting;

  /// Legacy key: maintenance.unified.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get maintenanceUnifiedOverdue;

  /// Legacy key: maintenance.unified.overdueCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} overdue item} other{{count} overdue items}}'**
  String maintenanceUnifiedOverdueCount(int count);

  /// Legacy key: maintenance.unified.reminder
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get maintenanceUnifiedReminder;

  /// Legacy key: maintenance.unified.repeating
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get maintenanceUnifiedRepeating;

  /// Legacy key: maintenance.unified.retry
  ///
  /// In en, this message translates to:
  /// **'Could not load reminders. Tap to retry.'**
  String get maintenanceUnifiedRetry;

  /// Legacy key: maintenance.unified.safety
  ///
  /// In en, this message translates to:
  /// **'Safety check'**
  String get maintenanceUnifiedSafety;

  /// Legacy key: maintenance.unified.scopeHint
  ///
  /// In en, this message translates to:
  /// **'Reminders and recurring services for this vehicle.'**
  String get maintenanceUnifiedScopeHint;

  /// Legacy key: maintenance.unified.service
  ///
  /// In en, this message translates to:
  /// **'Recurring service'**
  String get maintenanceUnifiedService;

  /// Legacy key: maintenance.unified.soon
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get maintenanceUnifiedSoon;

  /// Legacy key: maintenance.unified.soonCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item due soon} other{{count} items due soon}}'**
  String maintenanceUnifiedSoonCount(int count);

  /// Legacy key: maintenance.unified.upcoming
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get maintenanceUnifiedUpcoming;

  /// Legacy key: maintenance.unified.viewCheck
  ///
  /// In en, this message translates to:
  /// **'View check'**
  String get maintenanceUnifiedViewCheck;

  /// Legacy key: maintenance.unified.whicheverFirst
  ///
  /// In en, this message translates to:
  /// **'Whichever comes first'**
  String get maintenanceUnifiedWhicheverFirst;

  /// Legacy key: maintenance.users.active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get maintenanceUsersActive;

  /// Legacy key: maintenance.users.add
  ///
  /// In en, this message translates to:
  /// **'New user'**
  String get maintenanceUsersAdd;

  /// Legacy key: maintenance.users.appLock
  ///
  /// In en, this message translates to:
  /// **'App Lock'**
  String get maintenanceUsersAppLock;

  /// Legacy key: maintenance.users.appLockHint. Arabic says "رمز الدخول" (as the lock screen does) instead of the Latin "PIN" (UX Phase 1, 2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Set a PIN to lock the app'**
  String get maintenanceUsersAppLockHint;

  /// Legacy key: maintenance.users.changePin. Arabic says "رمز الدخول" (as the lock screen does) instead of the Latin "PIN" (UX Phase 1, 2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Change PIN'**
  String get maintenanceUsersChangePin;

  /// Legacy key: maintenance.users.deleteMessage
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? Their records stay, but lose the assignment.'**
  String maintenanceUsersDeleteMessage(Object name);

  /// Legacy key: maintenance.users.deleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete user'**
  String get maintenanceUsersDeleteTitle;

  /// Legacy key: maintenance.users.edit
  ///
  /// In en, this message translates to:
  /// **'Edit user'**
  String get maintenanceUsersEdit;

  /// Legacy key: maintenance.users.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'No users yet'**
  String get maintenanceUsersEmptyTitle;

  /// Legacy key: maintenance.users.inactive
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get maintenanceUsersInactive;

  /// Legacy key: maintenance.users.lockApp
  ///
  /// In en, this message translates to:
  /// **'Lock app'**
  String get maintenanceUsersLockApp;

  /// Legacy key: maintenance.users.lockHint
  ///
  /// In en, this message translates to:
  /// **'Require a user and PIN before the app opens.'**
  String get maintenanceUsersLockHint;

  /// Legacy key: maintenance.users.name
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get maintenanceUsersName;

  /// Legacy key: maintenance.users.namePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Fleet manager'**
  String get maintenanceUsersNamePlaceholder;

  /// Legacy key: maintenance.users.nameRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get maintenanceUsersNameRequired;

  /// Legacy key: maintenance.users.noAccess
  ///
  /// In en, this message translates to:
  /// **'Only the owner can manage users and roles.'**
  String get maintenanceUsersNoAccess;

  /// Legacy key: maintenance.users.noPinSet
  ///
  /// In en, this message translates to:
  /// **'No PIN set'**
  String get maintenanceUsersNoPinSet;

  /// Legacy key: maintenance.users.owner
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get maintenanceUsersOwner;

  /// Legacy key: maintenance.users.pin
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get maintenanceUsersPin;

  /// Legacy key: maintenance.users.pinPlaceholder
  ///
  /// In en, this message translates to:
  /// **'4+ digits'**
  String get maintenanceUsersPinPlaceholder;

  /// Legacy key: maintenance.users.pinSet
  ///
  /// In en, this message translates to:
  /// **'PIN set'**
  String get maintenanceUsersPinSet;

  /// Legacy key: maintenance.users.readOnlyHint
  ///
  /// In en, this message translates to:
  /// **'Your role is read-only — records cannot be added.'**
  String get maintenanceUsersReadOnlyHint;

  /// Legacy key: maintenance.users.role.driver
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get maintenanceUsersRoleDriver;

  /// Legacy key: maintenance.users.role.manager
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get maintenanceUsersRoleManager;

  /// Legacy key: maintenance.users.role.owner
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get maintenanceUsersRoleOwner;

  /// Legacy key: maintenance.users.role.viewer
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get maintenanceUsersRoleViewer;

  /// Legacy key: maintenance.users.roleHint.driver
  ///
  /// In en, this message translates to:
  /// **'Records trips, fuel, services and readings — cannot delete.'**
  String get maintenanceUsersRoleHintDriver;

  /// Legacy key: maintenance.users.roleHint.manager
  ///
  /// In en, this message translates to:
  /// **'Day-to-day operations, no user or settings management.'**
  String get maintenanceUsersRoleHintManager;

  /// Legacy key: maintenance.users.roleHint.owner
  ///
  /// In en, this message translates to:
  /// **'Full access including users and settings.'**
  String get maintenanceUsersRoleHintOwner;

  /// Legacy key: maintenance.users.roleHint.viewer
  ///
  /// In en, this message translates to:
  /// **'Read-only access to every report and record.'**
  String get maintenanceUsersRoleHintViewer;

  /// Legacy key: maintenance.users.roleLabel
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get maintenanceUsersRoleLabel;

  /// Legacy key: maintenance.users.setPin. Arabic says "رمز الدخول" (as the lock screen does) instead of the Latin "PIN" (UX Phase 1, 2026-12-25).
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get maintenanceUsersSetPin;

  /// Legacy key: maintenance.users.signOut
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get maintenanceUsersSignOut;

  /// Legacy key: maintenance.users.subtitle
  ///
  /// In en, this message translates to:
  /// **'Who can use the app'**
  String get maintenanceUsersSubtitle;

  /// Legacy key: maintenance.users.title
  ///
  /// In en, this message translates to:
  /// **'Users & roles'**
  String get maintenanceUsersTitle;

  /// Legacy key: maintenance.users.you
  ///
  /// In en, this message translates to:
  /// **'(you)'**
  String get maintenanceUsersYou;

  /// Legacy key: reports.charts.expense.expenseByCategory
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get reportsChartsExpenseExpenseByCategory;

  /// Legacy key: reports.charts.expense.monthlyExpenseTrend
  ///
  /// In en, this message translates to:
  /// **'Monthly expenses'**
  String get reportsChartsExpenseMonthlyExpenseTrend;

  /// Legacy key: reports.charts.expense.topExpenseCategories
  ///
  /// In en, this message translates to:
  /// **'Top expense categories'**
  String get reportsChartsExpenseTopExpenseCategories;

  /// Legacy key: reports.charts.expense.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsExpenseVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.expense.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsExpenseVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.expense.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsExpenseVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.expense.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsExpenseVehicleMoneyComparison;

  /// Legacy key: reports.charts.general.costDistribution
  ///
  /// In en, this message translates to:
  /// **'Cost split'**
  String get reportsChartsGeneralCostDistribution;

  /// Legacy key: reports.charts.general.incomeVsExpense
  ///
  /// In en, this message translates to:
  /// **'Income vs cost'**
  String get reportsChartsGeneralIncomeVsExpense;

  /// Legacy key: reports.charts.general.monthlyCostTrend
  ///
  /// In en, this message translates to:
  /// **'Monthly cost'**
  String get reportsChartsGeneralMonthlyCostTrend;

  /// Legacy key: reports.charts.general.odometerTrend
  ///
  /// In en, this message translates to:
  /// **'Odometer trend'**
  String get reportsChartsGeneralOdometerTrend;

  /// Legacy key: reports.charts.general.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsGeneralVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.general.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsGeneralVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.general.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsGeneralVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.general.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsGeneralVehicleMoneyComparison;

  /// Legacy key: reports.charts.income.driverIncome
  ///
  /// In en, this message translates to:
  /// **'Income by driver'**
  String get reportsChartsIncomeDriverIncome;

  /// Legacy key: reports.charts.income.incomeByCategory
  ///
  /// In en, this message translates to:
  /// **'Income by source'**
  String get reportsChartsIncomeIncomeByCategory;

  /// Legacy key: reports.charts.income.monthlyIncomeTrend
  ///
  /// In en, this message translates to:
  /// **'Monthly income'**
  String get reportsChartsIncomeMonthlyIncomeTrend;

  /// Legacy key: reports.charts.income.tripEconomics
  ///
  /// In en, this message translates to:
  /// **'Route income vs driver pay'**
  String get reportsChartsIncomeTripEconomics;

  /// Legacy key: reports.charts.income.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsIncomeVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.income.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsIncomeVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.income.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsIncomeVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.income.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsIncomeVehicleMoneyComparison;

  /// Legacy key: reports.charts.maintenance.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsMaintenanceVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.maintenance.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsMaintenanceVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.maintenance.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsMaintenanceVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.maintenance.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsMaintenanceVehicleMoneyComparison;

  /// Legacy key: reports.charts.reading.intervalTrend
  ///
  /// In en, this message translates to:
  /// **'Interval trend'**
  String get reportsChartsReadingIntervalTrend;

  /// Legacy key: reports.charts.reading.readingTrend
  ///
  /// In en, this message translates to:
  /// **'Reading trend'**
  String get reportsChartsReadingReadingTrend;

  /// Legacy key: reports.charts.reading.readingsPerMonth
  ///
  /// In en, this message translates to:
  /// **'Readings per month'**
  String get reportsChartsReadingReadingsPerMonth;

  /// Legacy key: reports.charts.reading.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsReadingVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.reading.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsReadingVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.reading.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsReadingVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.reading.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsReadingVehicleMoneyComparison;

  /// Legacy key: reports.charts.refueling.batteryHealthTrend
  ///
  /// In en, this message translates to:
  /// **'Battery health trend'**
  String get reportsChartsRefuelingBatteryHealthTrend;

  /// Legacy key: reports.charts.refueling.chargingEfficiencyTrend
  ///
  /// In en, this message translates to:
  /// **'Charging efficiency trend'**
  String get reportsChartsRefuelingChargingEfficiencyTrend;

  /// Legacy key: reports.charts.refueling.fuelEfficiencyTrend
  ///
  /// In en, this message translates to:
  /// **'Efficiency trend'**
  String get reportsChartsRefuelingFuelEfficiencyTrend;

  /// Legacy key: reports.charts.refueling.fuelPriceTrend
  ///
  /// In en, this message translates to:
  /// **'Fuel price trend'**
  String get reportsChartsRefuelingFuelPriceTrend;

  /// Legacy key: reports.charts.refueling.fuelTypeDistribution
  ///
  /// In en, this message translates to:
  /// **'Volume by fuel type'**
  String get reportsChartsRefuelingFuelTypeDistribution;

  /// Legacy key: reports.charts.refueling.gasStationUsage
  ///
  /// In en, this message translates to:
  /// **'Cost by station'**
  String get reportsChartsRefuelingGasStationUsage;

  /// Legacy key: reports.charts.refueling.hourlyCostTrend
  ///
  /// In en, this message translates to:
  /// **'Cost per hour trend'**
  String get reportsChartsRefuelingHourlyCostTrend;

  /// Legacy key: reports.charts.refueling.monthlyFuelCost
  ///
  /// In en, this message translates to:
  /// **'Monthly fuel cost'**
  String get reportsChartsRefuelingMonthlyFuelCost;

  /// Legacy key: reports.charts.refueling.monthlyFuelVolume
  ///
  /// In en, this message translates to:
  /// **'Monthly volume'**
  String get reportsChartsRefuelingMonthlyFuelVolume;

  /// Legacy key: reports.charts.refueling.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsRefuelingVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.refueling.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsRefuelingVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.refueling.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsRefuelingVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.refueling.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsRefuelingVehicleMoneyComparison;

  /// Legacy key: reports.charts.route.driverContribution
  ///
  /// In en, this message translates to:
  /// **'Income by driver'**
  String get reportsChartsRouteDriverContribution;

  /// Legacy key: reports.charts.route.monthlyRouteDistance
  ///
  /// In en, this message translates to:
  /// **'Monthly distance'**
  String get reportsChartsRouteMonthlyRouteDistance;

  /// Legacy key: reports.charts.route.monthlyRouteIncomeVsPay
  ///
  /// In en, this message translates to:
  /// **'Income vs driver pay'**
  String get reportsChartsRouteMonthlyRouteIncomeVsPay;

  /// Legacy key: reports.charts.route.routeTypeDistribution
  ///
  /// In en, this message translates to:
  /// **'Route type split'**
  String get reportsChartsRouteRouteTypeDistribution;

  /// Legacy key: reports.charts.route.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsRouteVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.route.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsRouteVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.route.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsRouteVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.route.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsRouteVehicleMoneyComparison;

  /// Legacy key: reports.charts.service.costByServiceType
  ///
  /// In en, this message translates to:
  /// **'Cost by service type'**
  String get reportsChartsServiceCostByServiceType;

  /// Legacy key: reports.charts.service.monthlyServiceCost
  ///
  /// In en, this message translates to:
  /// **'Monthly service cost'**
  String get reportsChartsServiceMonthlyServiceCost;

  /// Legacy key: reports.charts.service.serviceKindSplit
  ///
  /// In en, this message translates to:
  /// **'Preventive vs corrective'**
  String get reportsChartsServiceServiceKindSplit;

  /// Legacy key: reports.charts.service.vehicleDistanceComparison_hours
  ///
  /// In en, this message translates to:
  /// **'Usage by vehicle (hours)'**
  String get reportsChartsServiceVehicleDistanceComparisonHours;

  /// Legacy key: reports.charts.service.vehicleDistanceComparison_km
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (km)'**
  String get reportsChartsServiceVehicleDistanceComparisonKm;

  /// Legacy key: reports.charts.service.vehicleDistanceComparison_mi
  ///
  /// In en, this message translates to:
  /// **'Distance by vehicle (mi)'**
  String get reportsChartsServiceVehicleDistanceComparisonMi;

  /// Legacy key: reports.charts.service.vehicleMoneyComparison
  ///
  /// In en, this message translates to:
  /// **'Cost vs income by vehicle'**
  String get reportsChartsServiceVehicleMoneyComparison;

  /// Legacy key: reports.comparison.cost
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get reportsComparisonCost;

  /// Legacy key: reports.comparison.hours
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get reportsComparisonHours;

  /// Legacy key: reports.comparison.income
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get reportsComparisonIncome;

  /// Legacy key: reports.comparison.km
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get reportsComparisonKm;

  /// Legacy key: reports.comparison.mi
  ///
  /// In en, this message translates to:
  /// **'mi'**
  String get reportsComparisonMi;

  /// Legacy key: reports.empty.noData
  ///
  /// In en, this message translates to:
  /// **'No data for this period'**
  String get reportsEmptyNoData;

  /// Legacy key: reports.export.failed
  ///
  /// In en, this message translates to:
  /// **'Could not create the report PDF. Please try again.'**
  String get reportsExportFailed;

  /// Legacy key: reports.export.preparing
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get reportsExportPreparing;

  /// Legacy key: reports.filters.allVehicles
  ///
  /// In en, this message translates to:
  /// **'All vehicles'**
  String get reportsFiltersAllVehicles;

  /// Legacy key: reports.header.allVehiclesSubtitle
  ///
  /// In en, this message translates to:
  /// **'{count, plural, zero{No vehicles in the fleet} one{{count} vehicle in the fleet} other{{count} vehicles in the fleet}}'**
  String reportsHeaderAllVehiclesSubtitle(int count);

  /// Legacy key: reports.header.changeVehicle
  ///
  /// In en, this message translates to:
  /// **'Change the vehicle'**
  String get reportsHeaderChangeVehicle;

  /// Legacy key: reports.header.share
  ///
  /// In en, this message translates to:
  /// **'Share the report'**
  String get reportsHeaderShare;

  /// Legacy key: reports.kpi.showFullValue
  ///
  /// In en, this message translates to:
  /// **'Shows the exact value'**
  String get reportsKpiShowFullValue;

  /// Legacy key: reports.period.allTime
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get reportsPeriodAllTime;

  /// Legacy key: reports.period.change
  ///
  /// In en, this message translates to:
  /// **'Change the period'**
  String get reportsPeriodChange;

  /// Legacy key: reports.period.current
  ///
  /// In en, this message translates to:
  /// **'Current period: {label}'**
  String reportsPeriodCurrent(Object label);

  /// Legacy key: reports.period.entries
  ///
  /// In en, this message translates to:
  /// **'{count, plural, zero{no entries} one{{count} entry} other{{count} entries}}'**
  String reportsPeriodEntries(int count);

  /// Legacy key: reports.period.title
  ///
  /// In en, this message translates to:
  /// **'Select a period'**
  String get reportsPeriodTitle;

  /// Legacy key: reports.series.cost
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get reportsSeriesCost;

  /// Legacy key: reports.series.driverPay
  ///
  /// In en, this message translates to:
  /// **'Driver pay'**
  String get reportsSeriesDriverPay;

  /// Legacy key: reports.series.expense
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get reportsSeriesExpense;

  /// Legacy key: reports.series.fuelCost
  ///
  /// In en, this message translates to:
  /// **'Fuel cost'**
  String get reportsSeriesFuelCost;

  /// Legacy key: reports.series.fuelVolume
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get reportsSeriesFuelVolume;

  /// Legacy key: reports.series.income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get reportsSeriesIncome;

  /// Legacy key: reports.series.readings
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get reportsSeriesReadings;

  /// Legacy key: reports.series.routeDistance
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get reportsSeriesRouteDistance;

  /// Legacy key: reports.series.routeIncome
  ///
  /// In en, this message translates to:
  /// **'Route income'**
  String get reportsSeriesRouteIncome;

  /// Legacy key: reports.series.serviceCost
  ///
  /// In en, this message translates to:
  /// **'Service cost'**
  String get reportsSeriesServiceCost;

  /// Legacy key: reports.slices.corrective
  ///
  /// In en, this message translates to:
  /// **'Corrective'**
  String get reportsSlicesCorrective;

  /// Legacy key: reports.slices.expense
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get reportsSlicesExpense;

  /// Legacy key: reports.slices.freight
  ///
  /// In en, this message translates to:
  /// **'Freight'**
  String get reportsSlicesFreight;

  /// Legacy key: reports.slices.fuel
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get reportsSlicesFuel;

  /// Legacy key: reports.slices.preventive
  ///
  /// In en, this message translates to:
  /// **'Preventive'**
  String get reportsSlicesPreventive;

  /// Legacy key: reports.slices.service
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get reportsSlicesService;

  /// Legacy key: reports.slices.trip
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get reportsSlicesTrip;

  /// Legacy key: reports.slices.unattributedDriver
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get reportsSlicesUnattributedDriver;

  /// Legacy key: reports.slices.unspecifiedService
  ///
  /// In en, this message translates to:
  /// **'Unspecified'**
  String get reportsSlicesUnspecifiedService;

  /// Legacy key: reports.tabs.expense
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get reportsTabsExpense;

  /// Legacy key: reports.tabs.general
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get reportsTabsGeneral;

  /// Legacy key: reports.tabs.income
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get reportsTabsIncome;

  /// Legacy key: reports.tabs.maintenance
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get reportsTabsMaintenance;

  /// Legacy key: reports.tabs.reading
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get reportsTabsReading;

  /// Legacy key: reports.tabs.refueling
  ///
  /// In en, this message translates to:
  /// **'Refueling'**
  String get reportsTabsRefueling;

  /// Legacy key: reports.tabs.route
  ///
  /// In en, this message translates to:
  /// **'Routes'**
  String get reportsTabsRoute;

  /// Legacy key: reports.tabs.service
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get reportsTabsService;

  /// Legacy key: reports.title
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// Legacy key: reports.units.perKm
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get reportsUnitsPerKm;

  /// Legacy key: reports.units.perMile
  ///
  /// In en, this message translates to:
  /// **'mi'**
  String get reportsUnitsPerMile;

  /// Legacy key: reports.vehicle.unnamed
  ///
  /// In en, this message translates to:
  /// **'Unnamed vehicle'**
  String get reportsVehicleUnnamed;

  /// Legacy key: reports.widgets.expense.expensePerDay
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get reportsWidgetsExpenseExpensePerDay;

  /// Legacy key: reports.widgets.expense.expensePerKm
  ///
  /// In en, this message translates to:
  /// **'Per km'**
  String get reportsWidgetsExpenseExpensePerKm;

  /// Legacy key: reports.widgets.expense.expenseTotal
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get reportsWidgetsExpenseExpenseTotal;

  /// Legacy key: reports.widgets.general.avgCostPerDistance
  ///
  /// In en, this message translates to:
  /// **'Avg cost / km'**
  String get reportsWidgetsGeneralAvgCostPerDistance;

  /// Legacy key: reports.widgets.general.balance
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get reportsWidgetsGeneralBalance;

  /// Legacy key: reports.widgets.general.costTotal
  ///
  /// In en, this message translates to:
  /// **'Total cost'**
  String get reportsWidgetsGeneralCostTotal;

  /// Legacy key: reports.widgets.general.distanceTotal
  ///
  /// In en, this message translates to:
  /// **'Total distance'**
  String get reportsWidgetsGeneralDistanceTotal;

  /// Legacy key: reports.widgets.general.expenseTotal
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get reportsWidgetsGeneralExpenseTotal;

  /// Legacy key: reports.widgets.general.incomeTotal
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get reportsWidgetsGeneralIncomeTotal;

  /// Legacy key: reports.widgets.income.incomePerDay
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get reportsWidgetsIncomeIncomePerDay;

  /// Legacy key: reports.widgets.income.incomePerTrip
  ///
  /// In en, this message translates to:
  /// **'Income per trip'**
  String get reportsWidgetsIncomeIncomePerTrip;

  /// Legacy key: reports.widgets.income.incomeTotal
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get reportsWidgetsIncomeIncomeTotal;

  /// Legacy key: reports.widgets.income.netAfterCosts
  ///
  /// In en, this message translates to:
  /// **'Net after costs'**
  String get reportsWidgetsIncomeNetAfterCosts;

  /// Legacy key: reports.widgets.maintenance.averageMaintenanceInterval
  ///
  /// In en, this message translates to:
  /// **'Avg service interval'**
  String get reportsWidgetsMaintenanceAverageMaintenanceInterval;

  /// Legacy key: reports.widgets.maintenance.overdueServices
  ///
  /// In en, this message translates to:
  /// **'Overdue services'**
  String get reportsWidgetsMaintenanceOverdueServices;

  /// Legacy key: reports.widgets.maintenance.upcomingServices
  ///
  /// In en, this message translates to:
  /// **'Upcoming services'**
  String get reportsWidgetsMaintenanceUpcomingServices;

  /// Legacy key: reports.widgets.reading.avgIntervalDays
  ///
  /// In en, this message translates to:
  /// **'Avg interval'**
  String get reportsWidgetsReadingAvgIntervalDays;

  /// Legacy key: reports.widgets.reading.changeVsPrevious
  ///
  /// In en, this message translates to:
  /// **'Change since last'**
  String get reportsWidgetsReadingChangeVsPrevious;

  /// Legacy key: reports.widgets.reading.distancePerInterval
  ///
  /// In en, this message translates to:
  /// **'Distance / reading'**
  String get reportsWidgetsReadingDistancePerInterval;

  /// Legacy key: reports.widgets.reading.latestReading
  ///
  /// In en, this message translates to:
  /// **'Latest reading'**
  String get reportsWidgetsReadingLatestReading;

  /// Legacy key: reports.widgets.reading.maxReading
  ///
  /// In en, this message translates to:
  /// **'Highest reading'**
  String get reportsWidgetsReadingMaxReading;

  /// Legacy key: reports.widgets.reading.minReading
  ///
  /// In en, this message translates to:
  /// **'Lowest reading'**
  String get reportsWidgetsReadingMinReading;

  /// Legacy key: reports.widgets.reading.readingCount
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get reportsWidgetsReadingReadingCount;

  /// Legacy key: reports.widgets.refueling.avgChargingEfficiency
  ///
  /// In en, this message translates to:
  /// **'Avg charging efficiency'**
  String get reportsWidgetsRefuelingAvgChargingEfficiency;

  /// Legacy key: reports.widgets.refueling.avgDaysBetweenRefuels
  ///
  /// In en, this message translates to:
  /// **'Avg days / fill'**
  String get reportsWidgetsRefuelingAvgDaysBetweenRefuels;

  /// Legacy key: reports.widgets.refueling.avgDistanceBetweenRefuels
  ///
  /// In en, this message translates to:
  /// **'Avg distance / fill'**
  String get reportsWidgetsRefuelingAvgDistanceBetweenRefuels;

  /// Legacy key: reports.widgets.refueling.avgEfficiency
  ///
  /// In en, this message translates to:
  /// **'Avg efficiency'**
  String get reportsWidgetsRefuelingAvgEfficiency;

  /// Legacy key: reports.widgets.refueling.avgElectricConsumption
  ///
  /// In en, this message translates to:
  /// **'Avg electrical consumption (estimate)'**
  String get reportsWidgetsRefuelingAvgElectricConsumption;

  /// Legacy key: reports.widgets.refueling.avgFuelPrice
  ///
  /// In en, this message translates to:
  /// **'Avg price'**
  String get reportsWidgetsRefuelingAvgFuelPrice;

  /// Legacy key: reports.widgets.refueling.batteryBaselineKwh
  ///
  /// In en, this message translates to:
  /// **'Battery baseline'**
  String get reportsWidgetsRefuelingBatteryBaselineKwh;

  /// Legacy key: reports.widgets.refueling.batteryLatestKwh
  ///
  /// In en, this message translates to:
  /// **'Battery now'**
  String get reportsWidgetsRefuelingBatteryLatestKwh;

  /// Legacy key: reports.widgets.refueling.batteryLossPercent
  ///
  /// In en, this message translates to:
  /// **'Battery health lost'**
  String get reportsWidgetsRefuelingBatteryLossPercent;

  /// Legacy key: reports.widgets.refueling.bestEfficiency
  ///
  /// In en, this message translates to:
  /// **'Best efficiency'**
  String get reportsWidgetsRefuelingBestEfficiency;

  /// Legacy key: reports.widgets.refueling.bestElectricConsumption
  ///
  /// In en, this message translates to:
  /// **'Lowest electrical consumption (estimate)'**
  String get reportsWidgetsRefuelingBestElectricConsumption;

  /// Legacy key: reports.widgets.refueling.chargingCostPerKwh
  ///
  /// In en, this message translates to:
  /// **'Avg cost per kWh'**
  String get reportsWidgetsRefuelingChargingCostPerKwh;

  /// Legacy key: reports.widgets.refueling.costPerHour
  ///
  /// In en, this message translates to:
  /// **'Cost per hour'**
  String get reportsWidgetsRefuelingCostPerHour;

  /// Legacy key: reports.widgets.refueling.estimatedRemainingRange
  ///
  /// In en, this message translates to:
  /// **'Est. range left'**
  String get reportsWidgetsRefuelingEstimatedRemainingRange;

  /// Legacy key: reports.widgets.refueling.fuelCostTotal
  ///
  /// In en, this message translates to:
  /// **'Total fuel cost'**
  String get reportsWidgetsRefuelingFuelCostTotal;

  /// Legacy key: reports.widgets.refueling.fuelVolumeTotal
  ///
  /// In en, this message translates to:
  /// **'Total volume'**
  String get reportsWidgetsRefuelingFuelVolumeTotal;

  /// Legacy key: reports.widgets.refueling.highestFuelPrice
  ///
  /// In en, this message translates to:
  /// **'Highest price'**
  String get reportsWidgetsRefuelingHighestFuelPrice;

  /// Legacy key: reports.widgets.refueling.homeChargingRate
  ///
  /// In en, this message translates to:
  /// **'Home charging rate'**
  String get reportsWidgetsRefuelingHomeChargingRate;

  /// Legacy key: reports.widgets.refueling.homeChargingSpend
  ///
  /// In en, this message translates to:
  /// **'Home charging spend'**
  String get reportsWidgetsRefuelingHomeChargingSpend;

  /// Legacy key: reports.widgets.refueling.hoursTracked
  ///
  /// In en, this message translates to:
  /// **'Hours tracked'**
  String get reportsWidgetsRefuelingHoursTracked;

  /// Legacy key: reports.widgets.refueling.incomePerHour
  ///
  /// In en, this message translates to:
  /// **'Income per hour'**
  String get reportsWidgetsRefuelingIncomePerHour;

  /// Legacy key: reports.widgets.refueling.lastElectricConsumption
  ///
  /// In en, this message translates to:
  /// **'Last electrical consumption (estimate)'**
  String get reportsWidgetsRefuelingLastElectricConsumption;

  /// Legacy key: reports.widgets.refueling.lowestFuelPrice
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get reportsWidgetsRefuelingLowestFuelPrice;

  /// Legacy key: reports.widgets.refueling.monthlyFuelProjection
  ///
  /// In en, this message translates to:
  /// **'Avg month cost'**
  String get reportsWidgetsRefuelingMonthlyFuelProjection;

  /// Legacy key: reports.widgets.refueling.publicChargingRate
  ///
  /// In en, this message translates to:
  /// **'Public charging rate'**
  String get reportsWidgetsRefuelingPublicChargingRate;

  /// Legacy key: reports.widgets.refueling.publicChargingSpend
  ///
  /// In en, this message translates to:
  /// **'Public charging spend'**
  String get reportsWidgetsRefuelingPublicChargingSpend;

  /// Legacy key: reports.widgets.refueling.refuelCount
  ///
  /// In en, this message translates to:
  /// **'Refuels'**
  String get reportsWidgetsRefuelingRefuelCount;

  /// Legacy key: reports.widgets.refueling.totalEnergyKwh
  ///
  /// In en, this message translates to:
  /// **'Total energy'**
  String get reportsWidgetsRefuelingTotalEnergyKwh;

  /// Legacy key: reports.widgets.refueling.worstEfficiency
  ///
  /// In en, this message translates to:
  /// **'Worst efficiency'**
  String get reportsWidgetsRefuelingWorstEfficiency;

  /// Legacy key: reports.widgets.refueling.worstElectricConsumption
  ///
  /// In en, this message translates to:
  /// **'Highest electrical consumption (estimate)'**
  String get reportsWidgetsRefuelingWorstElectricConsumption;

  /// Legacy key: reports.widgets.route.avgDistancePerRoute
  ///
  /// In en, this message translates to:
  /// **'Avg distance / route'**
  String get reportsWidgetsRouteAvgDistancePerRoute;

  /// Legacy key: reports.widgets.route.routeCostPerDistance
  ///
  /// In en, this message translates to:
  /// **'Cost / km'**
  String get reportsWidgetsRouteRouteCostPerDistance;

  /// Legacy key: reports.widgets.route.routeCount
  ///
  /// In en, this message translates to:
  /// **'Routes'**
  String get reportsWidgetsRouteRouteCount;

  /// Legacy key: reports.widgets.route.routeDistanceTotal
  ///
  /// In en, this message translates to:
  /// **'Total distance'**
  String get reportsWidgetsRouteRouteDistanceTotal;

  /// Legacy key: reports.widgets.route.routeDriverPayTotal
  ///
  /// In en, this message translates to:
  /// **'Total driver pay'**
  String get reportsWidgetsRouteRouteDriverPayTotal;

  /// Legacy key: reports.widgets.route.routeIncomePerDistance
  ///
  /// In en, this message translates to:
  /// **'Income / km'**
  String get reportsWidgetsRouteRouteIncomePerDistance;

  /// Legacy key: reports.widgets.route.routeIncomeTotal
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get reportsWidgetsRouteRouteIncomeTotal;

  /// Legacy key: reports.widgets.route.routeNetTotal
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get reportsWidgetsRouteRouteNetTotal;

  /// Legacy key: reports.widgets.service.correctiveCost
  ///
  /// In en, this message translates to:
  /// **'Corrective cost'**
  String get reportsWidgetsServiceCorrectiveCost;

  /// Legacy key: reports.widgets.service.correctiveCount
  ///
  /// In en, this message translates to:
  /// **'Corrective services'**
  String get reportsWidgetsServiceCorrectiveCount;

  /// Legacy key: reports.widgets.service.preventiveCost
  ///
  /// In en, this message translates to:
  /// **'Preventive cost'**
  String get reportsWidgetsServicePreventiveCost;

  /// Legacy key: reports.widgets.service.preventiveCount
  ///
  /// In en, this message translates to:
  /// **'Preventive services'**
  String get reportsWidgetsServicePreventiveCount;

  /// Legacy key: reports.widgets.service.serviceCostPerDay
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get reportsWidgetsServiceServiceCostPerDay;

  /// Legacy key: reports.widgets.service.serviceCostTotal
  ///
  /// In en, this message translates to:
  /// **'Total service cost'**
  String get reportsWidgetsServiceServiceCostTotal;

  /// Legacy key: schedules.dashboard.completedThisMonth
  ///
  /// In en, this message translates to:
  /// **'Completed This Month'**
  String get schedulesDashboardCompletedThisMonth;

  /// Legacy key: schedules.dashboard.dueSoon
  ///
  /// In en, this message translates to:
  /// **'Due Soon'**
  String get schedulesDashboardDueSoon;

  /// Legacy key: schedules.dashboard.noSchedules
  ///
  /// In en, this message translates to:
  /// **'No service plans yet'**
  String get schedulesDashboardNoSchedules;

  /// Legacy key: schedules.dashboard.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get schedulesDashboardOverdue;

  /// Legacy key: schedules.dashboard.scopeHint
  ///
  /// In en, this message translates to:
  /// **'Scheduled services only. Safety checks and other reminders are shown under Vehicle health.'**
  String get schedulesDashboardScopeHint;

  /// Legacy key: schedules.dashboard.title
  ///
  /// In en, this message translates to:
  /// **'Service schedules'**
  String get schedulesDashboardTitle;

  /// Legacy key: schedules.form.addSchedule
  ///
  /// In en, this message translates to:
  /// **'Add schedule'**
  String get schedulesFormAddSchedule;

  /// Legacy key: schedules.form.addVehicle
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get schedulesFormAddVehicle;

  /// Legacy key: schedules.form.category
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get schedulesFormCategory;

  /// Legacy key: schedules.form.categoryPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Engine'**
  String get schedulesFormCategoryPlaceholder;

  /// Legacy key: schedules.form.clearLastServiceDate
  ///
  /// In en, this message translates to:
  /// **'Clear last service date'**
  String get schedulesFormClearLastServiceDate;

  /// Legacy key: schedules.form.distanceInterval
  ///
  /// In en, this message translates to:
  /// **'Distance interval ({unit})'**
  String schedulesFormDistanceInterval(Object unit);

  /// Legacy key: schedules.form.distanceIntervalPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 10000'**
  String get schedulesFormDistanceIntervalPlaceholder;

  /// Legacy key: schedules.form.edit
  ///
  /// In en, this message translates to:
  /// **'Edit Schedule'**
  String get schedulesFormEdit;

  /// Legacy key: schedules.form.intervalHint
  ///
  /// In en, this message translates to:
  /// **'Set at least one interval — whichever comes first is due.'**
  String get schedulesFormIntervalHint;

  /// Legacy key: schedules.form.lastDistance
  ///
  /// In en, this message translates to:
  /// **'Last distance ({unit})'**
  String schedulesFormLastDistance(Object unit);

  /// Legacy key: schedules.form.lastDistancePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 150000'**
  String get schedulesFormLastDistancePlaceholder;

  /// Legacy key: schedules.form.lastServiceDate
  ///
  /// In en, this message translates to:
  /// **'Last service date'**
  String get schedulesFormLastServiceDate;

  /// Legacy key: schedules.form.lastServiceDateHint
  ///
  /// In en, this message translates to:
  /// **'Leave empty to count the interval from today.'**
  String get schedulesFormLastServiceDateHint;

  /// Legacy key: schedules.form.markServiced
  ///
  /// In en, this message translates to:
  /// **'Mark serviced'**
  String get schedulesFormMarkServiced;

  /// Legacy key: schedules.form.markServicedHint
  ///
  /// In en, this message translates to:
  /// **'Records the service from today and restarts both intervals.'**
  String get schedulesFormMarkServicedHint;

  /// Legacy key: schedules.form.markServicedMessage
  ///
  /// In en, this message translates to:
  /// **'Mark \"{name}\" as serviced today? Both intervals restart from today.'**
  String schedulesFormMarkServicedMessage(Object name);

  /// Legacy key: schedules.form.markServicedOdometer
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String schedulesFormMarkServicedOdometer(Object unit);

  /// Legacy key: schedules.form.markServicedOdometerHint
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the last recorded distance.'**
  String get schedulesFormMarkServicedOdometerHint;

  /// Legacy key: schedules.form.markServicedTitle
  ///
  /// In en, this message translates to:
  /// **'Mark serviced'**
  String get schedulesFormMarkServicedTitle;

  /// Legacy key: schedules.form.markedServiced
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" marked as serviced'**
  String schedulesFormMarkedServiced(Object name);

  /// Legacy key: schedules.form.name
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get schedulesFormName;

  /// Legacy key: schedules.form.namePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Oil change'**
  String get schedulesFormNamePlaceholder;

  /// Legacy key: schedules.form.new
  ///
  /// In en, this message translates to:
  /// **'New Schedule'**
  String get schedulesFormNew;

  /// Legacy key: schedules.form.noTrigger
  ///
  /// In en, this message translates to:
  /// **'Set a distance interval or a time interval so this schedule can come due.'**
  String get schedulesFormNoTrigger;

  /// Legacy key: schedules.form.notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get schedulesFormNotes;

  /// Legacy key: schedules.form.notesPlaceholder
  ///
  /// In en, this message translates to:
  /// **'Additional notes…'**
  String get schedulesFormNotesPlaceholder;

  /// Legacy key: schedules.form.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get schedulesFormSaveChanges;

  /// Legacy key: schedules.form.saving
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get schedulesFormSaving;

  /// Legacy key: schedules.form.template
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get schedulesFormTemplate;

  /// Legacy key: schedules.form.templateHint
  ///
  /// In en, this message translates to:
  /// **'Pick a template to fill the intervals, or choose Custom.'**
  String get schedulesFormTemplateHint;

  /// Legacy key: schedules.form.timeIntervalDays
  ///
  /// In en, this message translates to:
  /// **'Time interval (days)'**
  String get schedulesFormTimeIntervalDays;

  /// Legacy key: schedules.form.timeIntervalPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 180'**
  String get schedulesFormTimeIntervalPlaceholder;

  /// Legacy key: schedules.form.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get schedulesFormVehicle;

  /// Legacy key: schedules.list.allVehicles
  ///
  /// In en, this message translates to:
  /// **'All vehicles'**
  String get schedulesListAllVehicles;

  /// Legacy key: schedules.list.completedThisMonth
  ///
  /// In en, this message translates to:
  /// **'Completed This Month'**
  String get schedulesListCompletedThisMonth;

  /// Legacy key: schedules.list.deleteMessage
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String schedulesListDeleteMessage(Object name);

  /// Legacy key: schedules.list.deleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete schedule'**
  String get schedulesListDeleteTitle;

  /// Legacy key: schedules.list.dueInDays
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{in {count} day} few{in {count} days} many{in {count} days} other{in {count} days}}'**
  String schedulesListDueInDays(int count);

  /// Legacy key: schedules.list.dueNow
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get schedulesListDueNow;

  /// Legacy key: schedules.list.dueSoon
  ///
  /// In en, this message translates to:
  /// **'Due Soon'**
  String get schedulesListDueSoon;

  /// Legacy key: schedules.list.emptyHint
  ///
  /// In en, this message translates to:
  /// **'Tap Add schedule to plan your first recurring service.'**
  String get schedulesListEmptyHint;

  /// Legacy key: schedules.list.emptyTitle
  ///
  /// In en, this message translates to:
  /// **'No service schedules'**
  String get schedulesListEmptyTitle;

  /// Legacy key: schedules.list.entryHint
  ///
  /// In en, this message translates to:
  /// **'Recurring service plans'**
  String get schedulesListEntryHint;

  /// Legacy key: schedules.list.everyDays
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{every {count} day} few{every {count} days} many{every {count} days} other{every {count} days}}'**
  String schedulesListEveryDays(int count);

  /// Legacy key: schedules.list.everyKm
  ///
  /// In en, this message translates to:
  /// **'every {distance}'**
  String schedulesListEveryKm(Object distance);

  /// Legacy key: schedules.list.interval
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get schedulesListInterval;

  /// Legacy key: schedules.list.lastService
  ///
  /// In en, this message translates to:
  /// **'Last {date}'**
  String schedulesListLastService(Object date);

  /// Legacy key: schedules.list.nextDue
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get schedulesListNextDue;

  /// Legacy key: schedules.list.nextDueDate
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String schedulesListNextDueDate(Object date);

  /// Legacy key: schedules.list.nextDueDateAt
  ///
  /// In en, this message translates to:
  /// **'{date} ({distance})'**
  String schedulesListNextDueDateAt(Object date, Object distance);

  /// Legacy key: schedules.list.nextDueDistance
  ///
  /// In en, this message translates to:
  /// **'{distance}'**
  String schedulesListNextDueDistance(Object distance);

  /// Legacy key: schedules.list.noVehiclesHint
  ///
  /// In en, this message translates to:
  /// **'Add a car in the Garage to plan its services.'**
  String get schedulesListNoVehiclesHint;

  /// Legacy key: schedules.list.noVehiclesTitle
  ///
  /// In en, this message translates to:
  /// **'No cars yet'**
  String get schedulesListNoVehiclesTitle;

  /// Legacy key: schedules.list.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get schedulesListOverdue;

  /// Legacy key: schedules.status.due_soon
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get schedulesStatusDueSoon;

  /// Legacy key: schedules.status.normal
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get schedulesStatusNormal;

  /// Legacy key: schedules.status.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get schedulesStatusOverdue;

  /// Legacy key: schedules.templates.air_filter
  ///
  /// In en, this message translates to:
  /// **'Air Filter'**
  String get schedulesTemplatesAirFilter;

  /// Legacy key: schedules.templates.battery
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get schedulesTemplatesBattery;

  /// Legacy key: schedules.templates.brake_fluid
  ///
  /// In en, this message translates to:
  /// **'Brake Fluid'**
  String get schedulesTemplatesBrakeFluid;

  /// Legacy key: schedules.templates.brake_pads
  ///
  /// In en, this message translates to:
  /// **'Brake Pads'**
  String get schedulesTemplatesBrakePads;

  /// Legacy key: schedules.templates.cabin_filter
  ///
  /// In en, this message translates to:
  /// **'Cabin Filter'**
  String get schedulesTemplatesCabinFilter;

  /// Legacy key: schedules.templates.coolant
  ///
  /// In en, this message translates to:
  /// **'Coolant'**
  String get schedulesTemplatesCoolant;

  /// Legacy key: schedules.templates.custom
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get schedulesTemplatesCustom;

  /// Legacy key: schedules.templates.fuel_filter
  ///
  /// In en, this message translates to:
  /// **'Fuel Filter'**
  String get schedulesTemplatesFuelFilter;

  /// Legacy key: schedules.templates.oil_change
  ///
  /// In en, this message translates to:
  /// **'Oil Change'**
  String get schedulesTemplatesOilChange;

  /// Legacy key: schedules.templates.spark_plugs
  ///
  /// In en, this message translates to:
  /// **'Spark Plugs'**
  String get schedulesTemplatesSparkPlugs;

  /// Legacy key: schedules.templates.timing_belt
  ///
  /// In en, this message translates to:
  /// **'Timing Belt'**
  String get schedulesTemplatesTimingBelt;

  /// Legacy key: schedules.templates.tire_replacement
  ///
  /// In en, this message translates to:
  /// **'Tire Replacement'**
  String get schedulesTemplatesTireReplacement;

  /// Legacy key: schedules.templates.tire_rotation
  ///
  /// In en, this message translates to:
  /// **'Tire Rotation'**
  String get schedulesTemplatesTireRotation;

  /// Legacy key: schedules.templates.transmission_oil
  ///
  /// In en, this message translates to:
  /// **'Transmission Oil'**
  String get schedulesTemplatesTransmissionOil;

  /// Legacy key: schedules.title
  ///
  /// In en, this message translates to:
  /// **'Service schedules'**
  String get schedulesTitle;

  /// Legacy key: settings.about
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// Legacy key: settings.ads.advertisement
  ///
  /// In en, this message translates to:
  /// **'Advertisement'**
  String get settingsAdsAdvertisement;

  /// Legacy key: settings.ads.privacyOptions
  ///
  /// In en, this message translates to:
  /// **'Ad privacy choices'**
  String get settingsAdsPrivacyOptions;

  /// Legacy key: settings.close
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get settingsClose;

  /// Legacy key: settings.currency.addCustom
  ///
  /// In en, this message translates to:
  /// **'Add custom currency'**
  String get settingsCurrencyAddCustom;

  /// Legacy key: settings.currency.code
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get settingsCurrencyCode;

  /// Legacy key: settings.currency.codePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. RUB'**
  String get settingsCurrencyCodePlaceholder;

  /// Legacy key: settings.currency.codeRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a currency code.'**
  String get settingsCurrencyCodeRequired;

  /// Legacy key: settings.currency.custom
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get settingsCurrencyCustom;

  /// Legacy key: settings.currency.editCustom
  ///
  /// In en, this message translates to:
  /// **'Edit custom currency'**
  String get settingsCurrencyEditCustom;

  /// Legacy key: settings.currency.label
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrencyLabel;

  /// Legacy key: settings.currency.symbol
  ///
  /// In en, this message translates to:
  /// **'Symbol'**
  String get settingsCurrencySymbol;

  /// Legacy key: settings.currency.symbolPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. ₽'**
  String get settingsCurrencySymbolPlaceholder;

  /// Legacy key: settings.currency.symbolRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a currency symbol.'**
  String get settingsCurrencySymbolRequired;

  /// Legacy key: settings.currency.title
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrencyTitle;

  /// Legacy key: settings.data
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// Legacy key: settings.dateFormat.label
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get settingsDateFormatLabel;

  /// Legacy key: settings.dateFormat.title
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get settingsDateFormatTitle;

  /// Legacy key: settings.decimals.displayDigits
  ///
  /// In en, this message translates to:
  /// **'Display decimal digits'**
  String get settingsDecimalsDisplayDigits;

  /// Legacy key: settings.decimals.displayDigitsHint
  ///
  /// In en, this message translates to:
  /// **'Show cents in amounts'**
  String get settingsDecimalsDisplayDigitsHint;

  /// Legacy key: settings.decimals.threeDigits
  ///
  /// In en, this message translates to:
  /// **'Show three decimal digits'**
  String get settingsDecimalsThreeDigits;

  /// Legacy key: settings.decimals.threeDigitsHint
  ///
  /// In en, this message translates to:
  /// **'Fuel prices display with three decimals'**
  String get settingsDecimalsThreeDigitsHint;

  /// Legacy key: settings.disabled
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get settingsDisabled;

  /// Legacy key: settings.efficiency.label
  ///
  /// In en, this message translates to:
  /// **'Fuel efficiency'**
  String get settingsEfficiencyLabel;

  /// Legacy key: settings.efficiency.title
  ///
  /// In en, this message translates to:
  /// **'Fuel efficiency'**
  String get settingsEfficiencyTitle;

  /// Legacy key: settings.enabled
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get settingsEnabled;

  /// Legacy key: settings.example
  ///
  /// In en, this message translates to:
  /// **'Example: {example}'**
  String settingsExample(Object example);

  /// Legacy key: settings.exampleTitle
  ///
  /// In en, this message translates to:
  /// **'Example'**
  String get settingsExampleTitle;

  /// Legacy key: settings.fillUnits.gallonImperial
  ///
  /// In en, this message translates to:
  /// **'Gallon Imperial'**
  String get settingsFillUnitsGallonImperial;

  /// Legacy key: settings.fillUnits.gallonUs
  ///
  /// In en, this message translates to:
  /// **'Gallon US'**
  String get settingsFillUnitsGallonUs;

  /// Legacy key: settings.fillUnits.gge
  ///
  /// In en, this message translates to:
  /// **'GGE'**
  String get settingsFillUnitsGge;

  /// Legacy key: settings.fillUnits.kg
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get settingsFillUnitsKg;

  /// Legacy key: settings.fillUnits.label
  ///
  /// In en, this message translates to:
  /// **'Fill-up units'**
  String get settingsFillUnitsLabel;

  /// Legacy key: settings.fillUnits.liter
  ///
  /// In en, this message translates to:
  /// **'Liter'**
  String get settingsFillUnitsLiter;

  /// Legacy key: settings.fillUnits.m3
  ///
  /// In en, this message translates to:
  /// **'Cubic meter (m³)'**
  String get settingsFillUnitsM3;

  /// Legacy key: settings.fillUnits.title
  ///
  /// In en, this message translates to:
  /// **'Fill-up units'**
  String get settingsFillUnitsTitle;

  /// Legacy key: settings.formats
  ///
  /// In en, this message translates to:
  /// **'Formats'**
  String get settingsFormats;

  /// Legacy key: settings.general
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// Legacy key: settings.language.arabic
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get settingsLanguageArabic;

  /// Legacy key: settings.language.description
  ///
  /// In en, this message translates to:
  /// **'Applies immediately. Layout direction follows the language.'**
  String get settingsLanguageDescription;

  /// Legacy key: settings.language.english
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// Legacy key: settings.language.label
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// Legacy key: settings.language.restartNote
  ///
  /// In en, this message translates to:
  /// **'Switching to or from Arabic also mirrors the layout; it applies fully after the app reloads.'**
  String get settingsLanguageRestartNote;

  /// Legacy key: settings.language.russian
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get settingsLanguageRussian;

  /// Legacy key: settings.language.select
  ///
  /// In en, this message translates to:
  /// **'Select language'**
  String get settingsLanguageSelect;

  /// Legacy key: settings.language.title
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// Legacy key: settings.manage
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get settingsManage;

  /// Legacy key: settings.more
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get settingsMore;

  /// Legacy key: settings.odometer.default
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get settingsOdometerDefault;

  /// Legacy key: settings.odometer.hint
  ///
  /// In en, this message translates to:
  /// **'The odometer unit is saved with each car. Change it inside a car when adding or editing it.'**
  String get settingsOdometerHint;

  /// Legacy key: settings.odometer.label
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get settingsOdometerLabel;

  /// Legacy key: settings.pro.active
  ///
  /// In en, this message translates to:
  /// **'Pro is active'**
  String get settingsProActive;

  /// Legacy key: settings.pro.annual
  ///
  /// In en, this message translates to:
  /// **'Annual'**
  String get settingsProAnnual;

  /// Legacy key: settings.pro.error
  ///
  /// In en, this message translates to:
  /// **'Purchases could not be loaded. Check your connection and try again.'**
  String get settingsProError;

  /// Legacy key: settings.pro.features
  ///
  /// In en, this message translates to:
  /// **'No ads · Unlimited vehicles and machines · Data import and export'**
  String get settingsProFeatures;

  /// Legacy key: settings.pro.freeLimit
  ///
  /// In en, this message translates to:
  /// **'Free includes one vehicle or machine. Existing records remain accessible.'**
  String get settingsProFreeLimit;

  /// Legacy key: settings.pro.loading
  ///
  /// In en, this message translates to:
  /// **'Loading purchases'**
  String get settingsProLoading;

  /// Legacy key: settings.pro.manage
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get settingsProManage;

  /// Legacy key: settings.pro.monthly
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get settingsProMonthly;

  /// Legacy key: settings.pro.nothingToRestore
  ///
  /// In en, this message translates to:
  /// **'No active Pro subscription found for this Google Play account.'**
  String get settingsProNothingToRestore;

  /// Legacy key: settings.pro.privacy
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsProPrivacy;

  /// Legacy key: settings.pro.renewal
  ///
  /// In en, this message translates to:
  /// **'Subscriptions renew automatically unless cancelled in Google Play. You can cancel at any time; access continues until the end of the paid period. Your price and billing period are shown above and confirmed by Google Play before purchase.'**
  String get settingsProRenewal;

  /// Legacy key: settings.pro.restore
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get settingsProRestore;

  /// Legacy key: settings.pro.restored
  ///
  /// In en, this message translates to:
  /// **'Purchases restored. Pro is active.'**
  String get settingsProRestored;

  /// Legacy key: settings.pro.retry
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get settingsProRetry;

  /// Legacy key: settings.pro.subscribe
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get settingsProSubscribe;

  /// Legacy key: settings.pro.unavailable
  ///
  /// In en, this message translates to:
  /// **'Plans are currently unavailable. Please try again later.'**
  String get settingsProUnavailable;

  /// Legacy key: settings.pro.upgrade
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro'**
  String get settingsProUpgrade;

  /// Legacy key: settings.pro.weekly
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get settingsProWeekly;

  /// Legacy key: settings.reminders
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// Legacy key: settings.remindersSection.advanceHint
  ///
  /// In en, this message translates to:
  /// **'Show reminders {value} {unit} before they are due.'**
  String settingsRemindersSectionAdvanceHint(Object value, Object unit);

  /// Legacy key: settings.remindersSection.advanceNotice
  ///
  /// In en, this message translates to:
  /// **'Advance notice ({unit})'**
  String settingsRemindersSectionAdvanceNotice(Object unit);

  /// Legacy key: settings.remindersSection.advancePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 500'**
  String get settingsRemindersSectionAdvancePlaceholder;

  /// Legacy key: settings.remindersSection.bestTime
  ///
  /// In en, this message translates to:
  /// **'Best time for notifications'**
  String get settingsRemindersSectionBestTime;

  /// Legacy key: settings.remindersSection.bestTimeHint
  ///
  /// In en, this message translates to:
  /// **'Notifications are sent at this time (24-hour format).'**
  String get settingsRemindersSectionBestTimeHint;

  /// Legacy key: settings.remindersSection.gasStation
  ///
  /// In en, this message translates to:
  /// **'Gas station notifications'**
  String get settingsRemindersSectionGasStation;

  /// Legacy key: settings.remindersSection.gasStationHint
  ///
  /// In en, this message translates to:
  /// **'Saves your preference for gas station alerts. Nearby-station detection and alerts are not available yet.'**
  String get settingsRemindersSectionGasStationHint;

  /// Legacy key: settings.remindersSection.refueling
  ///
  /// In en, this message translates to:
  /// **'Refueling notifications'**
  String get settingsRemindersSectionRefueling;

  /// Legacy key: settings.remindersSection.refuelingBody
  ///
  /// In en, this message translates to:
  /// **'No refueling has been logged for {vehicle} for {days} days. If you refueled, add it to your log.'**
  String settingsRemindersSectionRefuelingBody(Object vehicle, Object days);

  /// Legacy key: settings.remindersSection.refuelingHint
  ///
  /// In en, this message translates to:
  /// **'Reminds you to log a refueling after 7 days without an entry, at your chosen notification time.'**
  String get settingsRemindersSectionRefuelingHint;

  /// Legacy key: settings.remindersSection.refuelingTitle
  ///
  /// In en, this message translates to:
  /// **'Time to log a refueling'**
  String get settingsRemindersSectionRefuelingTitle;

  /// Legacy key: settings.remindersSection.tirePressure
  ///
  /// In en, this message translates to:
  /// **'Tire pressure notifications'**
  String get settingsRemindersSectionTirePressure;

  /// Legacy key: settings.rows.aboutMessage
  ///
  /// In en, this message translates to:
  /// **'Track fuel, expenses and maintenance for your cars.'**
  String get settingsRowsAboutMessage;

  /// Legacy key: settings.rows.aboutVehico
  ///
  /// In en, this message translates to:
  /// **'About myMovo'**
  String get settingsRowsAboutVehico;

  /// Legacy key: settings.rows.appAssets
  ///
  /// In en, this message translates to:
  /// **'Application assets'**
  String get settingsRowsAppAssets;

  /// Legacy key: settings.rows.appAssetsHint
  ///
  /// In en, this message translates to:
  /// **'Manage lists used when logging'**
  String get settingsRowsAppAssetsHint;

  /// Legacy key: settings.rows.checklists
  ///
  /// In en, this message translates to:
  /// **'Checklists'**
  String get settingsRowsChecklists;

  /// Legacy key: settings.rows.checklistsHint
  ///
  /// In en, this message translates to:
  /// **'Templates and filled checklists'**
  String get settingsRowsChecklistsHint;

  /// Legacy key: settings.rows.exportData
  ///
  /// In en, this message translates to:
  /// **'Back up and restore'**
  String get settingsRowsExportData;

  /// Legacy key: settings.rows.exportDataHint
  ///
  /// In en, this message translates to:
  /// **'Save or restore everything in one file'**
  String get settingsRowsExportDataHint;

  /// Legacy key: settings.rows.fleetAnalytics
  ///
  /// In en, this message translates to:
  /// **'Fleet analytics'**
  String get settingsRowsFleetAnalytics;

  /// Legacy key: settings.rows.fleetAnalyticsHint
  ///
  /// In en, this message translates to:
  /// **'EV charging, battery, hour-meter and driver reports'**
  String get settingsRowsFleetAnalyticsHint;

  /// Legacy key: settings.rows.linkCopied
  ///
  /// In en, this message translates to:
  /// **'App link copied. Paste it into a message.'**
  String get settingsRowsLinkCopied;

  /// Legacy key: settings.rows.manageCars
  ///
  /// In en, this message translates to:
  /// **'Manage cars'**
  String get settingsRowsManageCars;

  /// Legacy key: settings.rows.manageCarsHint
  ///
  /// In en, this message translates to:
  /// **'Add, edit or remove vehicles'**
  String get settingsRowsManageCarsHint;

  /// Legacy key: settings.rows.reminderSettings
  ///
  /// In en, this message translates to:
  /// **'Reminder settings'**
  String get settingsRowsReminderSettings;

  /// Legacy key: settings.rows.reminderSettingsHint
  ///
  /// In en, this message translates to:
  /// **'Intervals and notifications'**
  String get settingsRowsReminderSettingsHint;

  /// Legacy key: settings.rows.serviceHistory
  ///
  /// In en, this message translates to:
  /// **'Service history'**
  String get settingsRowsServiceHistory;

  /// Legacy key: settings.rows.serviceHistoryHint
  ///
  /// In en, this message translates to:
  /// **'Maintenance records'**
  String get settingsRowsServiceHistoryHint;

  /// Legacy key: settings.rows.settings
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsRowsSettings;

  /// Legacy key: settings.rows.settingsHint
  ///
  /// In en, this message translates to:
  /// **'Formats, units and reminders'**
  String get settingsRowsSettingsHint;

  /// Legacy key: settings.rows.shareApp
  ///
  /// In en, this message translates to:
  /// **'Share app'**
  String get settingsRowsShareApp;

  /// Legacy key: settings.rows.shareAppHint
  ///
  /// In en, this message translates to:
  /// **'Share myMovo with friends'**
  String get settingsRowsShareAppHint;

  /// Legacy key: settings.rows.shareFailed
  ///
  /// In en, this message translates to:
  /// **'Could not share the app. Please try again.'**
  String get settingsRowsShareFailed;

  /// Legacy key: settings.rows.shareMessage
  ///
  /// In en, this message translates to:
  /// **'Track your vehicle with myMovo.'**
  String get settingsRowsShareMessage;

  /// Legacy key: settings.rows.version
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsRowsVersion(Object version);

  /// Legacy key: settings.theme.auto
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get settingsThemeAuto;

  /// Legacy key: settings.theme.dark
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Legacy key: settings.theme.label
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeLabel;

  /// Legacy key: settings.theme.light
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Legacy key: settings.title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Legacy key: settings.units
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get settingsUnits;

  /// Legacy key: settings.vehicle
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get settingsVehicle;

  /// Legacy key: vehicles.addCar
  ///
  /// In en, this message translates to:
  /// **'Add car'**
  String get vehiclesAddCar;

  /// Legacy key: vehicles.addVehicle
  ///
  /// In en, this message translates to:
  /// **'Add Vehicle'**
  String get vehiclesAddVehicle;

  /// Legacy key: vehicles.cars
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get vehiclesCars;

  /// Legacy key: vehicles.dashboard.allCaughtUp
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get vehiclesDashboardAllCaughtUp;

  /// Legacy key: vehicles.dashboard.allNormal
  ///
  /// In en, this message translates to:
  /// **'Reminders on track'**
  String get vehiclesDashboardAllNormal;

  /// Legacy key: vehicles.dashboard.away
  ///
  /// In en, this message translates to:
  /// **'away'**
  String get vehiclesDashboardAway;

  /// Legacy key: vehicles.dashboard.chargeReadingsNeeded
  ///
  /// In en, this message translates to:
  /// **'Needs two charging records with odometer readings'**
  String get vehiclesDashboardChargeReadingsNeeded;

  /// Legacy key: vehicles.dashboard.chargingConsumption
  ///
  /// In en, this message translates to:
  /// **'Charging consumption'**
  String get vehiclesDashboardChargingConsumption;

  /// Legacy key: vehicles.dashboard.chargingEstimate
  ///
  /// In en, this message translates to:
  /// **'Estimate · includes charging losses and all driving'**
  String get vehiclesDashboardChargingEstimate;

  /// Legacy key: vehicles.dashboard.checklistHint
  ///
  /// In en, this message translates to:
  /// **'Pre-trip, fuel stop and more'**
  String get vehiclesDashboardChecklistHint;

  /// Legacy key: vehicles.dashboard.checklists
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Checklist ({count})} other{Checklists ({count})}}'**
  String vehiclesDashboardChecklists(int count);

  /// Legacy key: vehicles.dashboard.dueOn
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String vehiclesDashboardDueOn(Object date);

  /// Legacy key: vehicles.dashboard.dueSoon
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} reminder due soon} other{{count} reminders due soon}}'**
  String vehiclesDashboardDueSoon(int count);

  /// Legacy key: vehicles.dashboard.efficiency
  ///
  /// In en, this message translates to:
  /// **'Efficiency'**
  String get vehiclesDashboardEfficiency;

  /// Legacy key: vehicles.dashboard.efficiencyEstimate
  ///
  /// In en, this message translates to:
  /// **'Estimated between fill-ups'**
  String get vehiclesDashboardEfficiencyEstimate;

  /// Legacy key: vehicles.dashboard.efficiencyMissing
  ///
  /// In en, this message translates to:
  /// **'Needs two readings with fuel or energy recorded'**
  String get vehiclesDashboardEfficiencyMissing;

  /// Legacy key: vehicles.dashboard.filtered
  ///
  /// In en, this message translates to:
  /// **'filtered'**
  String get vehiclesDashboardFiltered;

  /// Legacy key: vehicles.dashboard.firstFillUp
  ///
  /// In en, this message translates to:
  /// **'Log your first fill-up'**
  String get vehiclesDashboardFirstFillUp;

  /// Legacy key: vehicles.dashboard.fullTankInterval
  ///
  /// In en, this message translates to:
  /// **'Full-tank interval'**
  String get vehiclesDashboardFullTankInterval;

  /// Legacy key: vehicles.dashboard.fullTanksNeeded
  ///
  /// In en, this message translates to:
  /// **'Needs two full-tank records with odometer readings'**
  String get vehiclesDashboardFullTanksNeeded;

  /// Legacy key: vehicles.dashboard.hybridFuel
  ///
  /// In en, this message translates to:
  /// **'Fuel consumption'**
  String get vehiclesDashboardHybridFuel;

  /// Legacy key: vehicles.dashboard.inDays
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{in {count} day} other{in {count} days}}'**
  String vehiclesDashboardInDays(int count);

  /// Legacy key: vehicles.dashboard.includesElectric
  ///
  /// In en, this message translates to:
  /// **'Includes electric driving'**
  String get vehiclesDashboardIncludesElectric;

  /// Legacy key: vehicles.dashboard.lastReading
  ///
  /// In en, this message translates to:
  /// **'Last known reading'**
  String get vehiclesDashboardLastReading;

  /// Legacy key: vehicles.dashboard.lastTank
  ///
  /// In en, this message translates to:
  /// **'last tank'**
  String get vehiclesDashboardLastTank;

  /// Legacy key: vehicles.dashboard.logFuel
  ///
  /// In en, this message translates to:
  /// **'Log fuel'**
  String get vehiclesDashboardLogFuel;

  /// Legacy key: vehicles.dashboard.markAsDone
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get vehiclesDashboardMarkAsDone;

  /// Legacy key: vehicles.dashboard.nextRefueling
  ///
  /// In en, this message translates to:
  /// **'Next refueling'**
  String get vehiclesDashboardNextRefueling;

  /// Legacy key: vehicles.dashboard.nextService
  ///
  /// In en, this message translates to:
  /// **'Next service'**
  String get vehiclesDashboardNextService;

  /// Legacy key: vehicles.dashboard.noActivity
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get vehiclesDashboardNoActivity;

  /// Legacy key: vehicles.dashboard.noActivityHint
  ///
  /// In en, this message translates to:
  /// **'Log your first fill-up to see it here.'**
  String get vehiclesDashboardNoActivityHint;

  /// Legacy key: vehicles.dashboard.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get vehiclesDashboardOdometer;

  /// Legacy key: vehicles.dashboard.overdue
  ///
  /// In en, this message translates to:
  /// **'Overdue · {due}'**
  String vehiclesDashboardOverdue(Object due);

  /// Legacy key: vehicles.dashboard.overdueCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} overdue reminder} other{{count} overdue reminders}}'**
  String vehiclesDashboardOverdueCount(int count);

  /// Legacy key: vehicles.dashboard.recentActivity
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get vehiclesDashboardRecentActivity;

  /// Legacy key: vehicles.dashboard.refuelBy
  ///
  /// In en, this message translates to:
  /// **'Next fill {date}'**
  String vehiclesDashboardRefuelBy(Object date);

  /// Legacy key: vehicles.dashboard.reminders
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get vehiclesDashboardReminders;

  /// Legacy key: vehicles.dashboard.results
  ///
  /// In en, this message translates to:
  /// **'Results ({count})'**
  String vehiclesDashboardResults(int count);

  /// Legacy key: vehicles.dashboard.spend
  ///
  /// In en, this message translates to:
  /// **'Spend'**
  String get vehiclesDashboardSpend;

  /// Legacy key: vehicles.dashboard.startChecklist
  ///
  /// In en, this message translates to:
  /// **'Start a checklist'**
  String get vehiclesDashboardStartChecklist;

  /// Legacy key: vehicles.dashboard.thisMonth
  ///
  /// In en, this message translates to:
  /// **'this month'**
  String get vehiclesDashboardThisMonth;

  /// Legacy key: vehicles.dashboard.toNextFill
  ///
  /// In en, this message translates to:
  /// **'to next fill'**
  String get vehiclesDashboardToNextFill;

  /// Legacy key: vehicles.dashboard.today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get vehiclesDashboardToday;

  /// Legacy key: vehicles.dashboard.vehicleHealth
  ///
  /// In en, this message translates to:
  /// **'Vehicle health'**
  String get vehiclesDashboardVehicleHealth;

  /// Legacy key: vehicles.dashboard.viewAll
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get vehiclesDashboardViewAll;

  /// Legacy key: vehicles.dashboard.vsAvg
  ///
  /// In en, this message translates to:
  /// **'vs avg'**
  String get vehiclesDashboardVsAvg;

  /// Legacy key: vehicles.dashboard.vsLastMonth
  ///
  /// In en, this message translates to:
  /// **'vs last month'**
  String get vehiclesDashboardVsLastMonth;

  /// Legacy key: vehicles.dashboard.yesterday
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get vehiclesDashboardYesterday;

  /// Legacy key: vehicles.deleteAllRecords
  ///
  /// In en, this message translates to:
  /// **'Delete vehicle and records'**
  String get vehiclesDeleteAllRecords;

  /// Legacy key: vehicles.deleteConfirmAgain
  ///
  /// In en, this message translates to:
  /// **'This vehicle has saved records'**
  String get vehiclesDeleteConfirmAgain;

  /// Legacy key: vehicles.deleteFailed
  ///
  /// In en, this message translates to:
  /// **'Could not delete the vehicle. Please try again.'**
  String get vehiclesDeleteFailed;

  /// Legacy key: vehicles.deleteFirstPrompt
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This permanently removes the vehicle and its related data.'**
  String vehiclesDeleteFirstPrompt(Object name);

  /// Legacy key: vehicles.deleteIrreversible
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. Cancel to keep the vehicle and its records.'**
  String get vehiclesDeleteIrreversible;

  /// Legacy key: vehicles.deleteVehicle
  ///
  /// In en, this message translates to:
  /// **'Delete vehicle'**
  String get vehiclesDeleteVehicle;

  /// Legacy key: vehicles.deleteVehicleMessage
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This also removes all of its fuel logs and expenses.'**
  String vehiclesDeleteVehicleMessage(Object name);

  /// Legacy key: vehicles.deleteWithRecords
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" has {count} saved records, including logs, reminders, policies or service schedules. Delete the vehicle and these records?'**
  String vehiclesDeleteWithRecords(Object name, int count);

  /// Legacy key: vehicles.detail.active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get vehiclesDetailActive;

  /// Legacy key: vehicles.detail.adblueSystem
  ///
  /// In en, this message translates to:
  /// **'AdBlue / DEF system'**
  String get vehiclesDetailAdblueSystem;

  /// Legacy key: vehicles.detail.added
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get vehiclesDetailAdded;

  /// Legacy key: vehicles.detail.delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get vehiclesDetailDelete;

  /// Legacy key: vehicles.detail.edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get vehiclesDetailEdit;

  /// Legacy key: vehicles.detail.fuelType
  ///
  /// In en, this message translates to:
  /// **'Fuel type'**
  String get vehiclesDetailFuelType;

  /// Legacy key: vehicles.detail.garage
  ///
  /// In en, this message translates to:
  /// **'Garage'**
  String get vehiclesDetailGarage;

  /// Legacy key: vehicles.detail.make
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get vehiclesDetailMake;

  /// Legacy key: vehicles.detail.model
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get vehiclesDetailModel;

  /// Legacy key: vehicles.detail.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer'**
  String get vehiclesDetailOdometer;

  /// Legacy key: vehicles.detail.plate
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get vehiclesDetailPlate;

  /// Legacy key: vehicles.detail.year
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get vehiclesDetailYear;

  /// Legacy key: vehicles.dropdown.addCar
  ///
  /// In en, this message translates to:
  /// **'Add car'**
  String get vehiclesDropdownAddCar;

  /// Legacy key: vehicles.dropdown.goToGarage
  ///
  /// In en, this message translates to:
  /// **'Go to Garage'**
  String get vehiclesDropdownGoToGarage;

  /// Legacy key: vehicles.dropdown.noPlate
  ///
  /// In en, this message translates to:
  /// **'No plate'**
  String get vehiclesDropdownNoPlate;

  /// Legacy key: vehicles.dropdown.searchCars
  ///
  /// In en, this message translates to:
  /// **'Search cars…'**
  String get vehiclesDropdownSearchCars;

  /// Legacy key: vehicles.dropdown.selectVehicle
  ///
  /// In en, this message translates to:
  /// **'Select vehicle'**
  String get vehiclesDropdownSelectVehicle;

  /// Legacy key: vehicles.dropdown.yourCars
  ///
  /// In en, this message translates to:
  /// **'Your cars'**
  String get vehiclesDropdownYourCars;

  /// Legacy key: vehicles.editVehicle
  ///
  /// In en, this message translates to:
  /// **'Edit Vehicle'**
  String get vehiclesEditVehicle;

  /// Legacy key: vehicles.emptyGarageDescription
  ///
  /// In en, this message translates to:
  /// **'Add your first car to start tracking fuel, expenses and services.'**
  String get vehiclesEmptyGarageDescription;

  /// Legacy key: vehicles.emptyGarageTitle
  ///
  /// In en, this message translates to:
  /// **'Add your first car in myMovo.'**
  String get vehiclesEmptyGarageTitle;

  /// Legacy key: vehicles.firstVehicleAction
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get vehiclesFirstVehicleAction;

  /// Legacy key: vehicles.firstVehicleHint
  ///
  /// In en, this message translates to:
  /// **'Start tracking fuel, expenses and services in myMovo.'**
  String get vehiclesFirstVehicleHint;

  /// Legacy key: vehicles.firstVehicleTitle
  ///
  /// In en, this message translates to:
  /// **'Add your first Vehicle'**
  String get vehiclesFirstVehicleTitle;

  /// Legacy key: vehicles.form.adblueHint
  ///
  /// In en, this message translates to:
  /// **'Enable a level-check reminder every 3 logs or 30 days. Adjust it in Reminders.'**
  String get vehiclesFormAdblueHint;

  /// Legacy key: vehicles.form.adblueNo
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get vehiclesFormAdblueNo;

  /// Legacy key: vehicles.form.adblueQuestion
  ///
  /// In en, this message translates to:
  /// **'Does this vehicle have an AdBlue/DEF system?'**
  String get vehiclesFormAdblueQuestion;

  /// Legacy key: vehicles.form.adblueYes
  ///
  /// In en, this message translates to:
  /// **'Yes, available'**
  String get vehiclesFormAdblueYes;

  /// Legacy key: vehicles.form.addPhoto
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get vehiclesFormAddPhoto;

  /// Legacy key: vehicles.form.addVehicle
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get vehiclesFormAddVehicle;

  /// Legacy key: vehicles.form.camera
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get vehiclesFormCamera;

  /// Legacy key: vehicles.form.changePhoto
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get vehiclesFormChangePhoto;

  /// Legacy key: vehicles.form.couldNotSavePhoto
  ///
  /// In en, this message translates to:
  /// **'There was a problem saving that image. Please try another one.'**
  String get vehiclesFormCouldNotSavePhoto;

  /// Legacy key: vehicles.form.fuelType
  ///
  /// In en, this message translates to:
  /// **'Fuel type'**
  String get vehiclesFormFuelType;

  /// Legacy key: vehicles.form.fuelTypeRequired
  ///
  /// In en, this message translates to:
  /// **'Select a fuel type before saving this vehicle.'**
  String get vehiclesFormFuelTypeRequired;

  /// Legacy key: vehicles.form.initialReadingHint
  ///
  /// In en, this message translates to:
  /// **'Initial reading — updates automatically with your latest record'**
  String get vehiclesFormInitialReadingHint;

  /// Legacy key: vehicles.form.library
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get vehiclesFormLibrary;

  /// Legacy key: vehicles.form.lockedOdometer
  ///
  /// In en, this message translates to:
  /// **'Locked — odometer is driven by log records. Use Add Reading or edit a record to change it.'**
  String get vehiclesFormLockedOdometer;

  /// Legacy key: vehicles.form.make
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get vehiclesFormMake;

  /// Legacy key: vehicles.form.makePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Toyota'**
  String get vehiclesFormMakePlaceholder;

  /// Legacy key: vehicles.form.makeRequired
  ///
  /// In en, this message translates to:
  /// **'Make is required.'**
  String get vehiclesFormMakeRequired;

  /// Legacy key: vehicles.form.model
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get vehiclesFormModel;

  /// Legacy key: vehicles.form.modelPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Corolla'**
  String get vehiclesFormModelPlaceholder;

  /// Legacy key: vehicles.form.modelRequired
  ///
  /// In en, this message translates to:
  /// **'Model is required.'**
  String get vehiclesFormModelRequired;

  /// Legacy key: vehicles.form.name
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get vehiclesFormName;

  /// Legacy key: vehicles.form.namePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. My Daily Car'**
  String get vehiclesFormNamePlaceholder;

  /// Legacy key: vehicles.form.odometer
  ///
  /// In en, this message translates to:
  /// **'Odometer ({unit})'**
  String vehiclesFormOdometer(Object unit);

  /// Legacy key: vehicles.form.odometerPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 45000'**
  String get vehiclesFormOdometerPlaceholder;

  /// Legacy key: vehicles.form.odometerUnit
  ///
  /// In en, this message translates to:
  /// **'Odometer unit'**
  String get vehiclesFormOdometerUnit;

  /// Legacy key: vehicles.form.photoCameraAccess
  ///
  /// In en, this message translates to:
  /// **'Camera access is needed to take a vehicle photo.'**
  String get vehiclesFormPhotoCameraAccess;

  /// Legacy key: vehicles.form.photoLibraryAccess
  ///
  /// In en, this message translates to:
  /// **'Photo access is needed to add a vehicle photo.'**
  String get vehiclesFormPhotoLibraryAccess;

  /// Legacy key: vehicles.form.plate
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get vehiclesFormPlate;

  /// Legacy key: vehicles.form.platePlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. ABC-1234'**
  String get vehiclesFormPlatePlaceholder;

  /// Legacy key: vehicles.form.pluginHybrid
  ///
  /// In en, this message translates to:
  /// **'Plug-in hybrid'**
  String get vehiclesFormPluginHybrid;

  /// Legacy key: vehicles.form.pluginHybridHint
  ///
  /// In en, this message translates to:
  /// **'Can be charged with electricity'**
  String get vehiclesFormPluginHybridHint;

  /// Legacy key: vehicles.form.removePhoto
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get vehiclesFormRemovePhoto;

  /// Legacy key: vehicles.form.saveChanges
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get vehiclesFormSaveChanges;

  /// Legacy key: vehicles.form.unitHrs
  ///
  /// In en, this message translates to:
  /// **'hrs'**
  String get vehiclesFormUnitHrs;

  /// Legacy key: vehicles.form.unitKm
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get vehiclesFormUnitKm;

  /// Legacy key: vehicles.form.unitMi
  ///
  /// In en, this message translates to:
  /// **'mi'**
  String get vehiclesFormUnitMi;

  /// Legacy key: vehicles.form.vehicleType
  ///
  /// In en, this message translates to:
  /// **'Vehicle type'**
  String get vehiclesFormVehicleType;

  /// Legacy key: vehicles.form.year
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get vehiclesFormYear;

  /// Legacy key: vehicles.form.yearPlaceholder
  ///
  /// In en, this message translates to:
  /// **'e.g. 2020'**
  String get vehiclesFormYearPlaceholder;

  /// Legacy key: vehicles.fuelTypeOption.CNG
  ///
  /// In en, this message translates to:
  /// **'CNG'**
  String get vehiclesFuelTypeOptionCNG;

  /// Legacy key: vehicles.fuelTypeOption.DEF
  ///
  /// In en, this message translates to:
  /// **'DEF'**
  String get vehiclesFuelTypeOptionDEF;

  /// Legacy key: vehicles.fuelTypeOption.Diesel
  ///
  /// In en, this message translates to:
  /// **'Diesel'**
  String get vehiclesFuelTypeOptionDiesel;

  /// Legacy key: vehicles.fuelTypeOption.Electric
  ///
  /// In en, this message translates to:
  /// **'Electric'**
  String get vehiclesFuelTypeOptionElectric;

  /// Legacy key: vehicles.fuelTypeOption.Gasoline
  ///
  /// In en, this message translates to:
  /// **'Gasoline'**
  String get vehiclesFuelTypeOptionGasoline;

  /// Legacy key: vehicles.fuelTypeOption.Hybrid
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get vehiclesFuelTypeOptionHybrid;

  /// Legacy key: vehicles.fuelTypeOption.Hybrid Diesel
  ///
  /// In en, this message translates to:
  /// **'Hybrid Diesel'**
  String get vehiclesFuelTypeOptionHybridDiesel;

  /// Legacy key: vehicles.fuelTypeOption.Hybrid Gasoline
  ///
  /// In en, this message translates to:
  /// **'Hybrid Gasoline'**
  String get vehiclesFuelTypeOptionHybridGasoline;

  /// Legacy key: vehicles.fuelTypeOption.Hydrogen
  ///
  /// In en, this message translates to:
  /// **'Hydrogen'**
  String get vehiclesFuelTypeOptionHydrogen;

  /// Legacy key: vehicles.fuelTypeOption.LPG
  ///
  /// In en, this message translates to:
  /// **'LPG'**
  String get vehiclesFuelTypeOptionLPG;

  /// Legacy key: vehicles.garage
  ///
  /// In en, this message translates to:
  /// **'Garage'**
  String get vehiclesGarage;

  /// Legacy key: vehicles.garageActions.view
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get vehiclesGarageActionsView;

  /// Legacy key: vehicles.garageLoadFailed
  ///
  /// In en, this message translates to:
  /// **'Could not load your garage. Please try again.'**
  String get vehiclesGarageLoadFailed;

  /// Legacy key: vehicles.inactiveLogging.enable
  ///
  /// In en, this message translates to:
  /// **'Enable Vehicle'**
  String get vehiclesInactiveLoggingEnable;

  /// Legacy key: vehicles.inactiveLogging.message
  ///
  /// In en, this message translates to:
  /// **'{name} is inactive. Enable it to continue adding this record, or close without saving.'**
  String vehiclesInactiveLoggingMessage(Object name);

  /// Legacy key: vehicles.inactiveLogging.missing
  ///
  /// In en, this message translates to:
  /// **'This vehicle no longer exists. Close this form and select another vehicle.'**
  String get vehiclesInactiveLoggingMissing;

  /// Legacy key: vehicles.inactiveLogging.title
  ///
  /// In en, this message translates to:
  /// **'Vehicle is inactive'**
  String get vehiclesInactiveLoggingTitle;

  /// Legacy key: vehicles.noCarsDescription
  ///
  /// In en, this message translates to:
  /// **'Add your first car to start tracking.'**
  String get vehiclesNoCarsDescription;

  /// Legacy key: vehicles.noCarsTitle
  ///
  /// In en, this message translates to:
  /// **'No cars yet'**
  String get vehiclesNoCarsTitle;

  /// Legacy key: vehicles.removeCar
  ///
  /// In en, this message translates to:
  /// **'Remove car'**
  String get vehiclesRemoveCar;

  /// Legacy key: vehicles.removeCarMessage
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\"? This deletes all of its fuel logs, expenses and service records.'**
  String vehiclesRemoveCarMessage(Object name);

  /// Legacy key: vehicles.serviceDue
  ///
  /// In en, this message translates to:
  /// **'Service for {vehicle} is due on {date}'**
  String vehiclesServiceDue(Object vehicle, Object date);

  /// Legacy key: vehicles.status.active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get vehiclesStatusActive;

  /// Legacy key: vehicles.status.inactive
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get vehiclesStatusInactive;

  /// Legacy key: vehicles.status.maintenance
  ///
  /// In en, this message translates to:
  /// **'In maintenance'**
  String get vehiclesStatusMaintenance;

  /// Legacy key: vehicles.type.Airplane
  ///
  /// In en, this message translates to:
  /// **'Airplane'**
  String get vehiclesTypeAirplane;

  /// Legacy key: vehicles.type.Boat
  ///
  /// In en, this message translates to:
  /// **'Boat'**
  String get vehiclesTypeBoat;

  /// Legacy key: vehicles.type.Bus
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get vehiclesTypeBus;

  /// Legacy key: vehicles.type.Car
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get vehiclesTypeCar;

  /// Legacy key: vehicles.type.Generator
  ///
  /// In en, this message translates to:
  /// **'Generator'**
  String get vehiclesTypeGenerator;

  /// Legacy key: vehicles.type.Motorcycle
  ///
  /// In en, this message translates to:
  /// **'Motorcycle'**
  String get vehiclesTypeMotorcycle;

  /// Legacy key: vehicles.type.Other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get vehiclesTypeOther;

  /// Legacy key: vehicles.type.Tractor
  ///
  /// In en, this message translates to:
  /// **'Tractor'**
  String get vehiclesTypeTractor;

  /// Legacy key: vehicles.type.Truck
  ///
  /// In en, this message translates to:
  /// **'Truck'**
  String get vehiclesTypeTruck;

  /// Legacy key: vehicles.vehicleFallback
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get vehiclesVehicleFallback;

  /// Legacy key: vehicles.widgetUnavailable
  ///
  /// In en, this message translates to:
  /// **'This vehicle is no longer available. Choose another car in the widget settings.'**
  String get vehiclesWidgetUnavailable;

  /// Dialog title for a failed check. Legacy t('common.error') had no string and showed the humanized key "Error".
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get commonError;

  /// Header tier after "myMovo - " for users without Pro (legacy hard-coded English).
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get brandTierFree;

  /// Header tier after "myMovo - " for Pro users. "Pro" is the product name, kept in every language as legacy did.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get brandTierPro;

  /// Settings section heading above the Pro row (legacy hard-coded "myMovo Pro").
  ///
  /// In en, this message translates to:
  /// **'myMovo Pro'**
  String get settingsProSectionTitle;

  /// Display label for the seeded list value "Car wash" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Car wash'**
  String get seedValueCarWash;

  /// Display label for the seeded list value "Finance" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get seedValueFinance;

  /// Display label for the seeded list value "Fine" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Fine'**
  String get seedValueFine;

  /// Display label for the seeded list value "Inspections" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Inspections'**
  String get seedValueInspections;

  /// Display label for the seeded list value "Payment" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get seedValuePayment;

  /// Display label for the seeded list value "Registration" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get seedValueRegistration;

  /// Display label for the seeded list value "Tax" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get seedValueTax;

  /// Display label for the seeded list value "Client payment" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Client payment'**
  String get seedValueClientPayment;

  /// Display label for the seeded list value "Freight" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Freight'**
  String get seedValueFreight;

  /// Display label for the seeded list value "Rental" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Rental'**
  String get seedValueRental;

  /// Display label for the seeded list value "Delivery" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get seedValueDelivery;

  /// Display label for the seeded list value "Tour" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Tour'**
  String get seedValueTour;

  /// Display label for the seeded list value "Gratuity" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Gratuity'**
  String get seedValueGratuity;

  /// Display label for the seeded list value "Bonus" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get seedValueBonus;

  /// Display label for the seeded list value "Oil Change" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Oil Change'**
  String get seedValueOilChange;

  /// Display label for the seeded list value "Front brake" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Front brake'**
  String get seedValueFrontBrake;

  /// Display label for the seeded list value "Rear brake" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Rear brake'**
  String get seedValueRearBrake;

  /// Display label for the seeded list value "Brake pads" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Brake pads'**
  String get seedValueBrakePads;

  /// Display label for the seeded list value "Brake discs" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Brake discs'**
  String get seedValueBrakeDiscs;

  /// Display label for the seeded list value "Engine oil" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Engine oil'**
  String get seedValueEngineOil;

  /// Display label for the seeded list value "Oil filter" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Oil filter'**
  String get seedValueOilFilter;

  /// Display label for the seeded list value "Air filter" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Air filter'**
  String get seedValueAirFilter;

  /// Display label for the seeded list value "Cabin filter" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Cabin filter'**
  String get seedValueCabinFilter;

  /// Display label for the seeded list value "Fuel filter" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Fuel filter'**
  String get seedValueFuelFilter;

  /// Display label for the seeded list value "Spark plugs" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Spark plugs'**
  String get seedValueSparkPlugs;

  /// Display label for the seeded list value "Tires" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Tires'**
  String get seedValueTires;

  /// Display label for the seeded list value "Battery" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get seedValueBattery;

  /// Display label for the seeded list value "Timing belt" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Timing belt'**
  String get seedValueTimingBelt;

  /// Display label for the seeded list value "Wiper blades" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Wiper blades'**
  String get seedValueWiperBlades;

  /// Display label for the seeded list value "Wheel alignment" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Wheel alignment'**
  String get seedValueWheelAlignment;

  /// Display label for the seeded list value "Clutch" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Clutch'**
  String get seedValueClutch;

  /// Display label for the seeded list value "Transmission fluid" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Transmission fluid'**
  String get seedValueTransmissionFluid;

  /// Display label for the seeded list value "Coolant" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Coolant'**
  String get seedValueCoolant;

  /// Display label for the seeded list value "Brakes fluid" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Brakes fluid'**
  String get seedValueBrakesFluid;

  /// Display label for the seeded list value "Wheel balance" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Wheel balance'**
  String get seedValueWheelBalance;

  /// Display label for the seeded list value "Tire rotation" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Tire rotation'**
  String get seedValueTireRotation;

  /// Display label for the seeded list value "Drain oil" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Drain oil'**
  String get seedValueDrainOil;

  /// Display label for the seeded list value "Suspension" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Suspension'**
  String get seedValueSuspension;

  /// Display label for the seeded list value "Wheel bearings" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Wheel bearings'**
  String get seedValueWheelBearings;

  /// Display label for the seeded list value "Client delivery" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Client delivery'**
  String get seedValueClientDelivery;

  /// Display label for the seeded list value "Business trip" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Business trip'**
  String get seedValueBusinessTrip;

  /// Display label for the seeded list value "Personal" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get seedValuePersonal;

  /// Display label for the seeded list value "Airport pickup" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Airport pickup'**
  String get seedValueAirportPickup;

  /// Display label for the seeded list value "Cargo transport" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Cargo transport'**
  String get seedValueCargoTransport;

  /// Display label for the seeded list value "Maintenance visit" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Maintenance visit'**
  String get seedValueMaintenanceVisit;

  /// Display label for the seeded list value "Meeting" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get seedValueMeeting;

  /// Display label for the seeded list value "General cargo" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'General cargo'**
  String get seedValueGeneralCargo;

  /// Display label for the seeded list value "Refrigerated" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Refrigerated'**
  String get seedValueRefrigerated;

  /// Display label for the seeded list value "Fragile" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Fragile'**
  String get seedValueFragile;

  /// Display label for the seeded list value "Liquid" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Liquid'**
  String get seedValueLiquid;

  /// Display label for the seeded list value "Construction materials" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Construction materials'**
  String get seedValueConstructionMaterials;

  /// Display label for the seeded list value "Furniture" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Furniture'**
  String get seedValueFurniture;

  /// Display label for the seeded list value "Documents" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get seedValueDocuments;

  /// Display label for the seeded list value "Electronics" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get seedValueElectronics;

  /// Display label for the seeded list value "Food" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get seedValueFood;

  /// Display label for the seeded list value "Livestock" (stored as English; shown translated, storage unchanged).
  ///
  /// In en, this message translates to:
  /// **'Livestock'**
  String get seedValueLivestock;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'es', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
