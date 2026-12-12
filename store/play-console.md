# Nūr: answers for the Google Play Console

App ID: `com.darian.nur` · Version 1.0.0 (code 1) · Upload: `build/app/outputs/bundle/release/app-release.aab`

## App content

| Section | Answer |
|---|---|
| Privacy policy | https://darian7b7.github.io/nur/privacy.html (live) |
| App access | All functionality is available without special access (no login). |
| Ads | No, the app does not contain ads. |
| Content rating | Fill the questionnaire: Category "Reference, News, or Educational" or "All other app types". No violence, no sexual content, no profanity, no drugs, no gambling, no user interaction or sharing, no location sharing, no purchases. Expected rating: Everyone / PEGI 3. |
| Target audience | 18 and over (simplest; avoids the Families policy). 13+ is also possible. |
| News app | No. |
| Government app | No. |
| Financial features | None. |
| Health apps | Yes: "Activity and fitness". The app is not a medical device. |

## Data safety

**Does your app collect or share any of the required user data types?** No. Nūr reads steps, location and physical activity on the phone, but nothing leaves the device: the release build has no internet permission (`android/app/src/release/AndroidManifest.xml` removes it). Google counts data as "collected" only when it is sent off the device, so the honest answer is **No data collected** and **No data shared**.

What Nūr reads on the device, in case the console or a reviewer asks:
- **Health and fitness → Fitness info:** step counts and when they were taken (phone step sensor, Health Connect); when the user starts and stops walking (activity recognition, only with "Only count outdoor walks").
- **Location → Approximate location:** prayer times, Qibla, Dhuhr reminder. **Precise location:** whether the user is at one of their pinned places ("Only count outdoor walks"), only while the app is open.
- If the console insists on declaring them: collected, **not shared**, **processed ephemerally: no**, steps **required** and location **optional**, purpose **App functionality**.
- **Is all user data encrypted in transit?** Not applicable: no data is transmitted.
- **Can users request that data be deleted?** Yes: "Forget all walks" in Settings, removing places and the current place in Settings, or uninstalling the app.

## Health Connect declaration (Permissions declaration form)

**Permission requested:** `android.permission.health.READ_STEPS` (read only, no write).

**Why does the app need it?**
> Nūr is a walking app. It reads the user's step counts to show the distance walked today, to brighten the in-app sky as the user approaches their daily walking goal, and to unlock Quran verses and hadith at distance milestones (for example at 300 m, 1 km and 2 km). With the optional "Only count outdoor walks", it also reads when the steps were taken, to tell a walk outside from steps around the house while the app was closed. It also fills in the distance of past days (up to 30) the app did not see. Without the step count, the app's core feature cannot work.

**How is the data used?**
> Only on the device, to compute distances (steps × stride length) and to tell outdoor walks from steps at home. It is stored locally as daily distance and step totals, steps still waiting to be counted (with their times, until they are counted) and the user's usual number of steps at home (three weeks). It is never sent to a server (the app has no internet permission), shared, sold, used for advertising, or used for any other purpose.

**Does the app access data in the background?** No. Health Connect is read only while the app is open.

**Does the app read historical data (older than 30 days)?** No. At most the last 30 days.

**Rationale screen:** Health Connect's "Why this app needs access" opens `PrivacyActivity`, which shows the privacy policy above.

## Other permissions

| Permission | Why |
|---|---|
| `ACTIVITY_RECOGNITION` | Step count from the phone's step sensor. With "Only count outdoor walks", also activity recognition (Google Play services): when the user starts and stops walking, also while Nūr is closed. On Android 9 and older the same comes from `com.google.android.gms.permission.ACTIVITY_RECOGNITION`. |
| `ACCESS_FINE_LOCATION` (asked only when the user allows location) | Approximate location for prayer times, the Qibla and the Dhuhr reminder. Precise location, only while the app is open, to check whether the user is at one of their pinned places. No background location. |
| `RECEIVE_BOOT_COMPLETED` | After a restart or an update: re-plans the daily reminder and the prayer widget's updates, and turns walk detection back on. |
| `USE_EXACT_ALARM` (`SCHEDULE_EXACT_ALARM` on Android 12) | The prayer times widget turns to the next prayer on time, also while Nūr is closed. Google Play allows `USE_EXACT_ALARM` only for apps whose core function is an alarm clock or a calendar, and the Play Console asks about it: expect questions. |
| Notifications (asked only when the reminder is turned on) | One silent daily reminder, off by default. |

## Store listing

Text: `store/listing.md`. Graphics in `store/`:

| File | Use |
|---|---|
| `icon-512.png` | App icon (512 × 512) |
| `feature-1024x500.png` | Feature graphic |
| `screenshots/*.png` | Phone screenshots (1080 × 1920) |

## Release checklist

Done:
- [x] App ID `com.darian.nur`, version 1.0.0 (code 1), signed with the upload key ("Darian")
- [x] Privacy policy live: https://darian7b7.github.io/nur/privacy.html
- [x] All 73 texts checked word for word: 57 Quran passages (Saheeh International, quran.com) and 16 hadith (sunnah.com English)
- [x] Store text (`listing.md`), icon, feature graphic, 7 screenshots
- [x] Answers for every form (this file)
- [x] Tests: 285 passing, including stress tests and every time zone (`tool/world_tests.sh`)

Your steps:
1. Back up `~/keys/nur-upload.jks` and `~/keys/nur-upload.properties` (the password is inside) to a USB stick or password manager.
2. Create a Google Play developer account (play.google.com/console, one-time $25, identity check). Choose **Personal**.
3. Create app → name "Nūr: Walk into the Light", default language English (United States), App, Free.
4. Fill App content (above) and Store listing (`listing.md` + graphics). Add your public contact email.
5. Closed test with 12+ testers for 14 days: see `testers.md`.
6. Apply for production access, then release to production.

## Before every update

- Raise the version in `pubspec.yaml`: `1.0.1+2`, `1.0.2+3`… The number after `+` must always go up.
- Build: `flutter build appbundle --release`.
- If what Nūr reads or keeps changed: update `docs/privacy.html`, the in-app texts and the answers above, and publish the privacy policy before the release.
- Keep `~/keys/nur-upload.jks` and `~/keys/nur-upload.properties` backed up somewhere safe (not in git).
