# RevenueCat setup

Created on 10 November 2026:

- RevenueCat project: myMovo (`1260ffba`).
- Google Play app configuration: myMovo (Play Store), identifier `app2d119e6027`, package `mymovo.mypp`.
- RevenueCat configuration: https://app.revenuecat.com/projects/1260ffba/apps/app2d119e6027
- Google Play developer: Mabi3ati, account `7300865129783155084`.
- Existing production app: MyMovo: Car Expense Tracker, app `4975917267582429605`.
- Dedicated Google Cloud project: myMovo RevenueCat (`mymovo-revenuecat`).

## Connection status — 10 November 2026

The user explicitly approved the dedicated Google connection and its service-account JSON upload to RevenueCat. A second explicit approval covers Google Play's broader “View financial data” permission (sales reports plus Purchases API), limited to myMovo.

- Service account created and enabled: `revenuecat-mymovo@mymovo-revenuecat.iam.gserviceaccount.com` (unique ID `115635452678990549756`).
- Cloud roles selected and saved: Pub/Sub Editor and Monitoring Viewer, dedicated project only.
- Android Publisher, Play Developer Reporting and Pub/Sub APIs verified enabled.
- Play Console account verified Active, myMovo only, three app permissions: read-only app information, view financial data, manage orders/subscriptions. No account-wide permissions, release permission, or store-management permission granted.
- Two JSON keys were generated during download recovery: `mymovo-revenuecat-6100f2f912cb.json` and `mymovo-revenuecat-877f2d6cd0dc.json`. Google confirms both downloads, but the browser download API did not expose either file. Opening the internal Downloads page was blocked by browser security policy; user was asked to open Downloads manually. Once one key is connected, delete the unused key with explicit confirmation. The private key has NOT yet been uploaded to RevenueCat.
- RevenueCat credential validation and real-time notifications remain pending that file.

## Pro catalog (requested 10 November 2026)

Features: remove ads, unlimited vehicles or machines, and data import/export.

Entitlement: `pro` (myMovo Pro), RevenueCat ID `entl0449b1e635`.

| Plan | USD price | Subscription | Base plan | RevenueCat product |
| --- | --- | --- | --- | --- |
| Weekly | 2.99 per week | mymovo_pro | weekly | mymovo_pro:weekly |
| Monthly | 4.00 per month | mymovo_pro | monthly | mymovo_pro:monthly |
| Annual | 24.88 per year | mymovo_pro | annual | mymovo_pro:annual |

All three RevenueCat catalog entries are saved and attached to `pro`. The default offering `default` (`ofrngc8bf86b847`) maps `$rc_weekly`, `$rc_monthly` and `$rc_annual` to the corresponding products, verified in RevenueCat on 10 November 2026. No paywall is attached. Monthly is marked backwards-compatible; weekly and annual are not. These are catalog mappings, not live Google Play products: store prices have NOT been configured. Play Console's Subscriptions screen currently offers only “Upload a new APK”, so a Billing-enabled app build must be uploaded before creating subscriptions/base plans there. The Android app now includes RevenueCat SDK 11.0.1 with the public Android SDK key, entitlement checks, a localized custom paywall, purchases, restore, management link, and automatic customer-info updates. No private Google credentials are bundled. Pro hides the dashboard ad and unlocks backup import/export and unlimited vehicle/machine creation. Free allows one total record; edits and existing records remain accessible. Web, iOS, and Expo Go do not initialize Android billing. In-app privacy disclosures were updated in English, Arabic, Spanish and Russian.

Store prices and live purchase testing remain pending. Keep the billing build in a draft/internal track until products, credentials, consent/privacy disclosures and sandbox purchases are verified.

Reference: https://www.revenuecat.com/docs/service-credentials/creating-play-service-credentials


## Build and checks

Signed Android bundle: `releases/1.0.14-code21-20261110/myMovo-1.0.14-code21.aab` (93,376,929 bytes). Signature and Google bundletool validation passed. Merged manifest includes `com.android.vending.BILLING`. Type check and changed-file lint passed. Full suite: 88 suites, 835 tests passed; purchase tests rerun after the final foreground refresh adjustment (5 passed).

SHA-256: `0a008096846ce4aa782e55e3cd150b86855ea60c8de28fa1d686aef0fffed4ee`.


## Handoff

Internal Play release draft 2 is saved with release name `1.0.14 (21) — Pro billing setup` and English release notes. No AAB was uploaded: the documented file-chooser flow timed out, and the native Upload button exposed no picker through browser automation. Draft URL: https://play.google.com/console/u/0/developers/7300865129783155084/app/4975917267582429605/tracks/4701289881749957721/releases/2/prepare

The latest observed Google key-save modal names `mymovo-revenuecat-cf36c0a47d05.json`, after the two earlier keys. Its private contents and saved path remain unavailable; do not create additional keys. Ask the user to locate a generated JSON in their Downloads and supply its path, or upload it directly in RevenueCat. Inventory keys and remove unused keys with explicit confirmation once one connection works.

Still incomplete: AAB upload, Google Play subscription/base-plan creation and requested prices, RevenueCat JSON upload and validation, RTDN connection/test, public privacy-policy verification/update, and end-to-end Play sandbox purchase/restore testing. No production release was submitted.


## Follow-up after user upload

RevenueCat now persistently stores the uploaded credentials (UI: “File saved”), filename observed at upload `mymovo-revenuecat-51bae03a8532.json`. This key is verified in the approved service account's Google Cloud key list. Purchase validation still reported insufficient permissions; catalog checks passed.

Found and corrected configuration drift: Cloud role was Pub/Sub Lite Admin instead of Pub/Sub Editor; replaced with approved Pub/Sub Editor and verified “Policy updated”. Google Play “Manage orders and subscriptions” was unchecked; enabled it, applied, saved and confirmed the update. Read-only app information and financial access remain enabled, scoped only to myMovo.

Created topic `projects/mymovo-revenuecat/topics/Play-Store-Notifications`, without an unused default subscription. Added `google-play-developer-notifications@system.gserviceaccount.com` as Pub/Sub Publisher on that topic only, as part of approved notification setup. RevenueCat connection and Play test still pending permission propagation.

User reported device warning at internal release 2 `/review`. Verified review shows ZERO new bundles and no included previous bundle, so Google calculates all 19,106 previously supported devices as unsupported. This is an empty-draft warning. Local v20/v21 manifests both have min SDK24/target36, no changed required hardware features, and the same four native ABIs. No compatibility workaround or reduction was introduced. User was directed to Back → Upload the signed v21 AAB and wait for version21 to appear. No publishing action performed.


## Verified connection

RevenueCat now reports **Valid credentials** and **Connected to Google**. Google Play real-time notifications are enabled and saved for `projects/mymovo-revenuecat/topics/Play-Store-Notifications`, subscription/voided-purchase messages only. Sent a test from Google Play; RevenueCat reports **Last received 2026-11-10, 5:24 p.m. UTC**. The service account connection and RTDN delivery are now verified.

User explicitly approved permanently deleting unused keys `877f2d6cd0dc` and `cf36c0a47d05`, keeping connected key `51bae03a8532`; cleanup in progress.

The internal release 2 review still shows “New app bundles will be shown here” and zero supported devices. User was told the warning is caused by the empty draft and given the exact local signed AAB to upload. Google Play product creation and sandbox purchase tests still require the billing-enabled AAB upload.


Cleanup complete: Google confirmed deletion of `877f2d6cd0dc` and `cf36c0a47d05`; refreshed key list contains only connected active key `51bae03a8532`. Screenshots: `test-results/revenuecat/only-connected-key.png` and `credentials-and-notifications-verified.png`.

Remaining dependency: user must attach local v21 signed AAB to the saved internal release draft. The supported browser file chooser did not expose a usable upload and native Upload did not attach a file. Do not publish the empty draft. After upload, configure `mymovo_pro` weekly/monthly/annual at USD 2.99/4.00/24.88, verify RevenueCat offerings in a Play-installed build, and test purchase/restore/cancel/expiry before production release.


## Store plans completed — 10 November 2026

Verified internal release `1.0.14 (21) — Pro billing setup` is Active and available to internal testers, released Nov 10 at 7:28 PM (client timezone Asia/Hebron).

Created Google Play subscription `mymovo_pro`, display `myMovo Pro`. Saved benefits: No ads; Unlimited vehicles and machines; Data import and export. Created and activated all three auto-renewing base plans in 175 countries/regions:

| Base plan | Period | Verified US price | Status |
| --- | --- | --- | --- |
| weekly | Weekly | USD 2.99 | Active |
| monthly | Monthly | USD 4.00 | Active, backwards compatible |
| annual | Yearly | USD 24.88 | Active |

Regional prices were generated using Google's currency/tax conversion. Google charmed USD4.00 to3.99 and24.88 to24.99 for the United States; manually corrected the US prices to exactly4.00 and24.88 before saving. Other regional prices follow Google's generated local pricing. No trial or introductory offers were added. Default grace, account-hold, resubscribe and plan-change settings retained.

Reverified RevenueCat default offering maps `$rc_weekly` → `mymovo_pro:weekly`, `$rc_monthly` → `mymovo_pro:monthly`, `$rc_annual` → `mymovo_pro:annual`; matches store IDs. Custom app paywall uses these packages, so no hosted RevenueCat paywall attachment is needed.

Created `myMovo Billing Tester` email list containing only the user's selected `ibrahemmajed@gmail.com`. User explicitly approved account-wide license testing after scope review. Enabled this list in License testing with `RESPOND_NORMALLY`, saved successfully; existing other lists were left unchanged. Also selected this list for myMovo internal testing, preserving the existing Taskat Tester list. Internal opt-in link: https://play.google.com/apps/internaltest/4701289881749957721

No Android device is connected (`adb devices` empty), so real Play-installed purchase, restoration, cancellation/expiry and Pro feature checks remain a user-device handoff. Use Google Play's **Test card, always approves**; confirm test-payment labeling before accepting. Do not claim end-to-end payment testing has passed. Public privacy-policy verification/update also remains outstanding (in-app RevenueCat disclosure is included in v21).

Proof: `test-results/revenuecat/google-play-pro-plans-active.png`, `offering-packages-verified.png`, `license-tester-saved.png`, `internal-billing-tester-saved.png`.
