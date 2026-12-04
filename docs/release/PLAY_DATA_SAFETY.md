# Play Console: Data safety and content forms (answers to enter)

Review each answer against the final build before submitting. Update this file whenever
an SDK or data flow changes (for example when Firebase is added).

## Data safety form

**Does your app collect or share any of the required user data types?** Yes (ads SDK).

**Is all of the user data collected by your app encrypted in transit?** Yes.

**Do you provide a way for users to request that their data be deleted?** Game data is
only on the device (uninstall deletes it). For SDK data, link the privacy policy.
[OWNER: confirm wording in Console.]

| Data type | Collected | Shared | Purpose | Optional |
|---|---|---|---|---|
| Device or other IDs (advertising ID) | Yes | Yes (AdMob) | Advertising or marketing | Required for ads, follows user consent |
| Approximate location (from IP) | Yes | Yes (AdMob) | Advertising | Same |
| App interactions (ad interactions) | Yes | Yes (AdMob) | Advertising, analytics | Same |
| App info and performance: crash logs, diagnostics | Yes (AdMob SDK); also Crashlytics once enabled | Yes (AdMob; Firebase later) | Advertising, analytics, app functionality | No |
| App activity: gameplay events | Only if Analytics is enabled | Yes (Firebase) | Analytics | No |

Not collected: name, email, address, phone, contacts, photos, files, precise location,
financial info, health, messages, audio, calendar.

## App content

- **Target audience:** 13 and over (not designed for children). Do not opt into the
  Families program.
- **Ads:** Yes, the app contains ads.
- **In-app purchases:** None in v1.x. Coins are earned in game only.
- **News app / COVID / government / health:** No.
- **Content rating (IARC questionnaire):** no violence, no sexual content, no
  language, no gambling (no spin wheels, slots or chance-based paid items), no user
  interaction, no location sharing. Expected rating: Everyone / PEGI 3.
- **Advertising ID declaration:** Yes, the app uses the advertising ID (for ads). The
  merged manifest contains `com.google.android.gms.permission.AD_ID` (added by
  google_mobile_ads); keep the declaration and this permission in sync.
- **Ad content:** max ad content rating PG (set in code), consistent with 13+.
- **Government apps, financial features, health features:** No.

## Policy checks (Play)

- Rewarded ads are opt-in and never required to progress (every level is solvable
  without them; see LEVEL_PLAN section 5).
- Interstitials: never in levels 1-20, never mid-play, never in the Daily Challenge.
- Virtual coins have no real-money value and are never described as earning money.
- Ads are clearly separate from game buttons (full-screen, with a visible close).
- Target API 36 and 64-bit builds (Flutter default).
