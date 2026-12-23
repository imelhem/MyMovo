# Android AdMob integration

AdMob app: myMovo (Android), console app 2702613478.
Application ID: ca-app-pub-7331069568902147~2702613478.
Dashboard banner unit: ca-app-pub-7331069568902147/5983382935.

The dashboard shows one inline adaptive banner after the summary and checklist content, before recent activity. Forms, widget entry, lock, backup and restore screens have no ad placement. Only the focused, unlocked dashboard can start consent gathering or render an ad. Development builds use Google's test banner ID. Release builds use the unit above. Test release builds only on devices registered in AdMob as test devices; never click live ads.

Google UMP gathers consent before Mobile Ads initialization. App measurement initialization is delayed by the Expo config plugin. Permission is checked before rendering ads; consent errors fail closed and can retry on the next dashboard focus. Requests ask for non-personalized ads and include no vehicle or record data. Required privacy options appear in Settings and the privacy policy. Changing consent removes the existing banner and rechecks permission.

Android requires a fresh native build after dependency or app-ID changes. Expo Go, web and iOS display no ads. The iOS config currently contains Google's sample app ID only to keep native SDK configuration valid; no iOS production app or ad unit was created.

## Remaining account setup

- The new Android app was created as unlisted because AdMob could not find package mymovo.mypp in Google Play. Link the actual Play listing when available; AdMob currently marks the app as requiring review.
- Privacy-policy URL saved in AdMob: https://mymovo.mabi3ati.com/privacy.html. The public page includes Google AdMob disclosures. European consent message “myMovo European privacy choices” was verified as Published on 6 November 2026, with Consent, Do not consent and Manage options. Confirmation: test-results/admob/consent-published.png. The public policy still listed package mymovo.myapp at the last policy check; the Android app package is mymovo.mypp.
- Review Google Play's ads declaration, Data safety disclosure and public privacy policy for the Mobile Ads SDK. See https://developers.google.com/admob/android/privacy/play-data-disclosure.
- Verify test ad rendering, offline behavior, consent acceptance/rejection, privacy-choice changes and RTL layout on an Android device. Native compilation does not validate ad delivery or consent geography.

The previously generated 1.0.12 code 19 bundle predates this integration and has not been replaced.
