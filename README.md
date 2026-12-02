# Runaksta

Your own Instagram alternative for Android, built with **Flutter (Dart) + Firebase** (login + database) and **Cloudinary** (free photo/video hosting).

Flutter is the best fit here: one codebase, fast native-feeling UI, and first-class Firebase support.

## Features (v1)

- Email sign up / login with unique usernames
- Photo posts + home feed, double-tap to like
- Likes, comments, follow / unfollow
- Stories (24h, auto-expire in the viewer) and Reels (vertical video)
- Direct messages (1-to-1 chat)
- In-app notifications (likes, comments, follows)
- User search, profile with grid, edit profile + avatar
- **Explore** grid, **#hashtags** (tappable in captions, searchable), **Save** posts (bookmark) with a Saved tab
- **Carousel posts** (up to 10 photos, swipe + dots), **tag people** (@username, Tagged tab, notification)
- **Profile tabs**: Posts / Reels / Saved (only you) / Tagged
- **Comments**: replies, comment likes, pin a comment (post owner), delete, "Liked by" list
- **Stories**: reply and emoji reactions (sent as DMs), **Close friends** stories with a green ring
- **DMs**: send posts/reels in a message, emoji reactions (long-press, double-tap for a heart), story replies
- **Share to Instagram**: send arrow on posts, reels and your stories opens the Android share sheet, so you can post the photo/video to Instagram (Feed, Story, Reel, Direct), WhatsApp, Telegram and more
- **Private account**: follow requests (Requested / Confirm / Delete), locked profile for non-followers,
  private posts, reels and stories hidden from non-followers
- **Hide activity status**: online dot and "Active now / Active 5 minutes ago" (turn off in Settings;
  when off, nothing is published and you don't see others' status either)
- **Seen**: "Seen" under your last message, plus story viewers list (tap the eye on your own story).
  Read receipts can be turned off in Settings (reciprocal, like Instagram)

## Setup (one time)

1. Install Flutter: https://docs.flutter.dev/get-started/install
2. In this folder, generate the Android project files:
   ```bash
   flutter create --platforms=android --org com.runaksta --project-name runaksta .
   ```
   (This keeps `lib/` and `pubspec.yaml` and only adds `android/`.)
3. Create a Firebase project at https://console.firebase.google.com and enable:
   - **Authentication** -> Email/Password
   - **Cloud Firestore** (production mode)
4. Add an Android app in Firebase with package name `com.runaksta.runaksta`
   (or whatever you used in step 2), download `google-services.json` and put it in
   `android/app/google-services.json`.
5. Add the Google services Gradle plugin:
   - `android/settings.gradle(.kts)` -> in `plugins { }` add
     `id("com.google.gms.google-services") version "4.4.2" apply false`
   - `android/app/build.gradle(.kts)` -> in `plugins { }` add
     `id("com.google.gms.google-services")`
6. In `android/app/build.gradle(.kts)` set `minSdk = 23`.
7. In `android/app/src/main/AndroidManifest.xml` add inside `<manifest>`:
   ```xml
   <uses-permission android:name="android.permission.INTERNET"/>
   ```
8. Paste `firestore.rules` into Firestore -> Rules and publish.
   Photos/videos are stored on Cloudinary (free), so Firebase Storage is not needed.
   Create a free Cloudinary account, then create an **unsigned upload preset** (Settings -> Upload -> Upload presets).
9. Run it:
   ```bash
   flutter pub get
   flutter run --dart-define=CLOUDINARY_CLOUD_NAME=<your cloud name> --dart-define=CLOUDINARY_UPLOAD_PRESET=<your preset>
   ```
10. Build an APK: `flutter build apk --release --dart-define=CLOUDINARY_CLOUD_NAME=... --dart-define=CLOUDINARY_UPLOAD_PRESET=...`

## Project structure

```
lib/
  main.dart                 app entry + auth gate
  theme.dart                dark theme + brand gradient
  services/                 Firebase logic (auth, users, posts, stories, chat, notifications)
  screens/                  feed, create, reels, profile, search, chat, comments, notifications
  widgets/                  post card, story bar, avatar, gradient logo
firestore.rules
```

## Firestore data model

- `users/{uid}` + subcollections `followers`, `following`, `notifications`
- `usernames/{name}` (keeps usernames unique)
- `posts/{id}` and `reels/{id}` + subcollections `likes`, `comments`
- `stories/{id}` (with `expiresAt`)
- `chats/{uidA_uidB}` + subcollection `messages`

## Known limits and next steps

- Runaksta is an original app inspired by Instagram's feature set. It does not use Instagram's private
  API or any scraper, and it is not connected to Instagram's network, so Instagram users can't be found here.
- Not built yet: video calls, notes, live, ads/shop, highlights, filters/AR, music on stories, push notifications.
- Instagram's official API is only for Business/Creator accounts and cannot read feeds, DMs or follow people,
  so Runaksta uses the share sheet instead. Importing/cross-posting for Creator accounts would need a Meta
  developer app and app review.
- Cloudinary free plan limits: about 10 MB per photo and 100 MB per video, plus a monthly usage quota.
  Deleting a post removes it from the app but does not delete the file on Cloudinary.
- **Private account is enforced in the app, not by the database.** Feeds, reels, stories and profiles hide
  private content from non-followers, but Firestore rules still let any signed-in user read posts directly.
  For strict enforcement, move reads behind Cloud Functions or a rules-friendly data model.
- Existing users created before this update have no privacy fields; the app treats missing values as the
  defaults (public account, activity status on, read receipts on).
- The feed shows the latest posts from everyone. A "following only" feed is a good next step.
- Like/comment/follow counters are updated from the app. For tamper-proof counts, move them to
  Cloud Functions later.
- Expired stories are hidden but not deleted. Add a scheduled Cloud Function to clean them up.
- Deleting a post does not remove its likes/comments subcollections (needs a Cloud Function).
- Push notifications (FCM) are not included yet. Notifications are in-app only.
- Add a custom app icon and name in `android/app/src/main/AndroidManifest.xml` (`android:label="Runaksta"`).

## Build the APK on GitHub (no setup on your PC)

A GitHub Actions workflow (`.github/workflows/build-apk.yml`) builds the APK for you.

1. In Firebase, add the Android app with package name `com.runaksta.runaksta` and download `google-services.json`.
2. In this repo go to **Settings > Secrets and variables > Actions > New repository secret** and add three secrets:
   - `GOOGLE_SERVICES_JSON`: the full contents of `google-services.json`
   - `CLOUDINARY_CLOUD_NAME`: your Cloudinary cloud name
   - `CLOUDINARY_UPLOAD_PRESET`: the name of your unsigned upload preset
3. Go to the **Actions** tab > **Build APK** > **Run workflow** (it also runs on every push to `main`).
4. When it finishes (about 5-8 minutes) download `runaksta.apk` from the new entry under **Releases** (works directly on your phone), or from the run's **Artifacts**.
