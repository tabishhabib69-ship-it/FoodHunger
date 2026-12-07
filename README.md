# RESERVE: Smart Food Waste & Donation App (Flutter)

Donor, Receiver and Admin roles. Flutter, Riverpod, go_router, Supabase, Google Maps,
voice input, chat and voice calls, English and Urdu (RTL).

## 1. Database (do this first)

The backend is the Supabase project **FoodDonation** (`ufuslqeiqsxdrclomswl`).
Migrations 01 to 06 are already applied there. **This version of the app needs 07 to 12 as well**
and will not work without them (for example, the profile is loaded through `my_profile()`).

Apply `supabase/migrations/07_*.sql` to `12_*.sql`, in order, once, in the SQL Editor.
Apply them together with this app version: 07 and 08 stop older app builds from reading other
people's profiles and from writing requests directly.

`supabase/schema.sql` is an old draft. Do not run it.

Check the rules on a throwaway local PostgreSQL (nothing touches the live project):

```bash
bash supabase/tests/run.sh
```

### Dashboard settings
1. Authentication > URL Configuration > Redirect URLs: add `reserveapp://reset-callback`
   and the address of your web build (for local runs `http://127.0.0.1:8088/**`).
   Without this the "Forgot password" link does not return to the app.
2. For quick testing you can turn off Authentication > Providers > Email > "Confirm email".

### Make an admin
Register an account in the app, then run:

```sql
update public.user_profiles set role = 'admin' where email = 'you@example.com';
```

## 2. Google Maps key

Without a key the app still runs: maps show a short message, distances work, the ETA is a
straight-line estimate, and web address search is unavailable.

Enable these APIs in Google Cloud (billing must be on):

| API | Used for |
|---|---|
| Maps JavaScript API | maps on web |
| Maps SDK for Android | maps on Android |
| Maps SDK for iOS | maps on iOS |
| Geocoding API | address search and lookup on web (Android/iOS use the device geocoder) |
| Routes API | route line, distance and ETA (the replacement for the Directions API) |

- **Web and Android:** pass `--dart-define=MAPS_API_KEY=your_key`. The same value reaches the
  Android manifest through `android/app/build.gradle.kts`.
- **iOS:** also create `ios/Flutter/Secrets.xcconfig` (ignored by git) containing `MAPS_API_KEY=your_key`.

The key ends up inside the built app, so restrict it in Google Cloud to the APIs above and set
quotas. The Geocoding web service refuses keys restricted by HTTP referrer; if you restrict by
referrer or Android package, use a separate key per platform.

## 3. Run

```bash
flutter pub get
flutter run -d chrome --dart-define=MAPS_API_KEY=your_key
flutter run -d <android-device-id> --dart-define=MAPS_API_KEY=your_key
flutter build apk --debug --dart-define=MAPS_API_KEY=your_key
```

Android needs the SDK licences accepted once (`flutter doctor --android-licenses`).
iOS can only be built on a Mac; the iOS project has not been built.

## 4. Voice calls (TURN)

Calls are peer to peer (WebRTC). Signalling uses a private Supabase Realtime channel that only
the two people of a pickup can join. By default only a free public STUN server is used.
**On many mobile networks and strict Wi-Fi a call will not connect without a TURN server**,
which is a hosted service you have to provide (often paid):

```bash
--dart-define=TURN_URL=turn:host:3478 --dart-define=TURN_USER=user --dart-define=TURN_PASS=pass
```

When a call cannot connect, the screen offers the phone dialer instead.
On the web, microphone access works only on `https://` or `localhost`.

## 5. Notifications

Alerts are **in-app only**, through Supabase Realtime: a new request opens the review screen and
an incoming call rings while the app is open. Nothing arrives when the app is closed.

Push notifications (FCM) are **not** included. To add them:
1. Create a Firebase project; add `google-services.json` and the iOS/web configuration.
2. Add `firebase_messaging`; store each device token in a new table (with RLS: own rows only).
3. Add a Supabase Edge Function that sends to FCM, with the service account as a function secret.
4. Add a Database Webhook on `insert` into `public.notifications` that calls the function.

## 6. Tests

```bash
flutter analyze
flutter test
```

`test/responsive_test.dart` lays out each screen at widths 360, 412, 600, 768, 1024 and 1440,
portrait and landscape, in English and Urdu, at text scale 1.3, and fails on overflow.
The manual two-account checks are in [docs/test_plan.md](docs/test_plan.md).

## Project layout

```
lib/core/       constants, theme, router, l10n (Urdu), responsive helper, shared widgets
lib/data/       models, repo.dart (all Supabase calls), providers, location/geocoding/route services
lib/features/   auth, shell, donor, receiver, shared, chat, community, awareness, admin
supabase/       migrations (01-12) and local rule tests
docs/           changes, test plan, video analysis
```

## Known limits
- Live tracking sends the receiver's position every 7 seconds, only while the tracking screen is open.
- Voice notes recorded on the web are WebM/Opus, which iOS may not play.
- Requests expire after 2 minutes (app countdown plus a server job that runs every minute).
