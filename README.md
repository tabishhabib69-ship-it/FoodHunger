# RESERVE – Smart Food Waste & Donation App (Flutter)

Rebuilt from the demo video: **Donor**, **Receiver** and **Admin** roles, Supabase backend,
Riverpod state management, go_router navigation, Google Maps, voice input, Urdu (RTL) support.

> ⚠️ This code was written without a Flutter SDK available, so it has **not been compiled or run yet**.
> Expect to fix a few small compile errors on the first `flutter run` / `flutter analyze`.

## 1. Create the platform folders
```bash
cd smart_food_waste_app
flutter create . --project-name smart_food_waste_app --org com.reserve
flutter pub get
```
(`flutter create .` only adds android/ ios/ etc. and keeps the existing `lib/`, `pubspec.yaml`.)

## 2. Supabase (already done)
The backend is already live on your Supabase project **FoodDonation** (`ufuslqeiqsxdrclomswl`, ap-southeast-1):
16 tables, tight RLS policies, realtime on 9 tables, public `images` bucket, and a pg_cron job
(`expire-stale-requests`, every minute) that closes requests the donor did not answer within 2 minutes.
The project URL and publishable key are already in `lib/core/constants.dart`.

> `supabase/schema.sql` is the first draft (looser RLS). **Do not re-run it** on FoodDonation; the migrations
> applied there (01-06) are the source of truth.

Still to do by you:
1. Authentication -> Providers -> Email: for quick testing turn **off** "Confirm email".
2. Register one account in the app, then make it admin in the SQL Editor:
   ```sql
   update public.user_profiles set role = 'admin' where email = 'you@example.com';
   ```

## 3. Google Maps key
Enable "Maps SDK for Android" (and iOS) in Google Cloud and create an API key.

**Android** – `android/app/src/main/AndroidManifest.xml`, inside `<manifest>` (before `<application>`):
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.BLUETOOTH"/>
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN"/>
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
<queries>
  <intent><action android:name="android.speech.RecognitionService"/></intent>
</queries>
```
and inside `<application>`:
```xml
<meta-data android:name="com.google.android.geo.API_KEY" android:value="YOUR_MAPS_KEY"/>
```
Also set `minSdkVersion 21` (or higher) in `android/app/build.gradle`.

**iOS** – `ios/Runner/Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key><string>Pin your pickup spot on the map</string>
<key>NSMicrophoneUsageDescription</key><string>Voice input for forms</string>
<key>NSSpeechRecognitionUsageDescription</key><string>Voice input for forms</string>
<key>NSCameraUsageDescription</key><string>Take a photo of the food</string>
<key>NSPhotoLibraryUsageDescription</key><string>Choose a photo of the food</string>
```
and in `ios/Runner/AppDelegate.swift`: `import GoogleMaps` + `GMSServices.provideAPIKey("YOUR_MAPS_KEY")`.

## 4. Run
```bash
flutter run
```

## App flow (matches the video)
1. **Donor** sets a Hungerspot → posts food (Donate tab) → gets an **Incoming Request** with a 2-minute timer →
   accepts → **Tracking Receiver** (waiting → on the way → received) → feedback.
2. **Receiver** browses Active Donations → Donation Details → Confirm Request → waits for donor →
   (accepted) confirms own spot → **Live Food Tracking** → *Mark as received* → feedback.
3. **Community**: Explore feed (posts, likes, comments, report), Groups (create/join/chat/info),
   Events (create, register, my events, registrations).
4. **Awareness & Advocacy** feed (Tips / Facts / Campaigns / Success Stories).
5. **Admin**: User Management (block/unblock, verify), Reports & Analytics, Red Flags & Reports
   (reported / blocked / deleted log), Awareness Posts CRUD.
6. Language switch English ⇄ اردو from the avatar menu (or the login screen).

## Project structure
```
lib/
  main.dart                 app entry (Supabase init, theme, router, locale)
  core/                     constants, theme, router, l10n (Urdu), shared widgets, utils
  data/                     models, repo.dart (all Supabase calls), providers.dart (Riverpod)
  features/
    auth/                   onboarding, login, register
    shell/                  role_gate (donor/receiver/admin), main_shell (bottom nav)
    donor/                  home, post food, my donations, expired, incoming requests, tracking
    receiver/               home, receive, donation details, waiting, spot, live tracking
    shared/                 hungerspot, location picker, tracking map, notifications, feedback
    community/              explore, groups, chat, group info, events, registration, my events
    awareness/              awareness feed
    admin/                  admin home, users, analytics, red flags, awareness manage
supabase/schema.sql         database schema + RLS + realtime + storage
```

## Known limits / notes
- RLS is per-table (owners write their own rows, admin moderates). It has not been tested end-to-end with the app yet.
- "Live" tracking updates when the receiver confirms their spot / marks received (via Supabase realtime);
  it does not stream continuous GPS positions.
- Voice input uses the device speech recognizer (`speech_to_text`) and needs microphone permission.
- Request expiry (2 min) is enforced by the clients' countdown and by a server cron job every minute.
- Urdu translations cover navigation, titles and main buttons; other text falls back to English.
