# Club notifications

Bowl & Roll can buzz the phone when the app is closed or sitting in the background. The game is still Godot. Android delivery uses Firebase Cloud Messaging. iOS delivery uses Apple Push Notification service directly, with a small piece of code compiled into the Xcode project. The club server on Fly sends both.

This does not publish to Play production, submit an App Store review, deploy the live club, or send a pack to players.

## What the phone buzzes for

These are the club events that already exist in the game:

| Event | When it is sent | What the phone says |
| --- | --- | --- |
| Invite | Someone invites you by username from the lobby or the friends list. This is the friend challenge and the lobby challenge. | "Ada wants to bowl" |
| Your turn | You are still in that match, and the other player bowled or the shot clock skipped them. | "Your bowl" |
| Match starting | The table has both players, and you are not looking at the app. | "Match starting" |
| Match finished | The match has a result, or the other player left, and you are not looking at that match. | "Ada won 8-3" or "Ada left the match" |

An invite used to fail when the other person was offline. If their phone has registered for notifications, the invite is kept and their phone is buzzed. Tapping it opens that table. Tapping "your bowl" or "match starting" opens the same table. Tapping a finished match shows the result and goes home.

The server does not buzz a player who is in the foreground in that same match. An invite is also kept inside the app, with no buzz, when their club connection is open and the app is in front. Each player gets at most one "your bowl" every 12 seconds, one invite every 30 seconds, and 8 notes in 10 minutes. A finished match or a starting match is sent once per table. Firebase or Apple replies that a token is dead are deleted.

Solo challenges, the computer, and a match you are watching do not send a buzz.

## On the phone

Gear has **Notifications on / Notifications off**. Off tells the club to stop sending. It does not open the system settings.

The system permission is asked the first time you open the live lobby, search for a game, or invite a friend. It is not asked on the splash screen.

The binary that contains this is **1.5.57**, version code **66**. A pack cannot add the Android plugin, the iOS push code, or the notification permission. Packs exported from this tree set `min_apk` to 66, so a 1.5.52 phone will not apply them. The live 1.5.56 visual pack stays `min_apk` 61. The loader rules in `docs/OTA.md` are unchanged: `scripts/boot.gd` and `scripts/ota.gd` stay out of the pack.

## Why this shape

`godot-x/firebase` targets Godot 4.7. The official Godot iOS push plugin has no Godot 4.5 binary, and building it means compiling the engine. Bowl & Roll stays on Godot 4.5.1, so the Android side is a small Godot 4.2 plugin (`android/plugins/BowlPush.aar`) that talks to Firebase Cloud Messaging, and the iOS side is `native/ios/BowlPush.m`, compiled into the exported Xcode app by `tools/ios_push_xcode.py`. The iOS file does not link the Firebase iOS SDK. The server sends Android tokens through FCM HTTP v1 and iOS device tokens through APNs.

## Secrets

Nothing secret is stored in the repo. Names must match.

### GitHub Actions

Add these under GitHub → BowlAndRoll → Settings → Secrets and variables → Actions. The store workflows read them. A missing value does not fail the build. Notifications stay off in that build until the value is there.

| Secret | Used by | What to paste |
| --- | --- | --- |
| `GOOGLE_SERVICES_JSON` | Android internal build | The whole `google-services.json` file. Firebase Console → Project settings → your Android app. The Android package in that file must be `com.hikarutech.bowlandroll`. |
| `GOOGLE_SERVICE_INFO_PLIST` | iOS TestFlight build | The whole `GoogleService-Info.plist` file for the iOS app. It is copied into the Xcode project. Direct APNs does not read it. Keep it so the app and the Firebase project stay tied together. `BUNDLE_ID` must be `com.hikarutech.bowlandroll`. |
| `FIREBASE_PROJECT_ID` | Android internal build | The Firebase project id, such as `bowl-roll`. The Android workflow checks that it matches `google-services.json`. |

Create the Android app in Firebase with package `com.hikarutech.bowlandroll` before you download `google-services.json`. The sideload package `com.hikarutech.flickdisc` does not get these notifications unless you add that package as a second Android app in the same file.

### Fly, on the club `bowl-roll-club`

Set these with `fly secrets set` after `fly auth login`. Do not put them in `club/fly.toml`. Setting a secret restarts the club, so do that when you mean to deploy. This repo change does not deploy it.

| Secret | Required | What to paste |
| --- | --- | --- |
| `FCM_SERVICE_ACCOUNT_JSON` | Yes, for Android | The whole JSON key for a Firebase service account that can send Cloud Messaging. Firebase Console → Project settings → Service accounts → Generate new private key. The JSON contains `project_id`, `client_email`, and `private_key`. You can paste the file as-is, or base64 of that file. |
| `APNS_KEY_P8` | Yes, for iOS | The contents of the Apple auth key file, `AuthKey_XXXXXXXXXX.p8`, including the BEGIN and END lines. Apple Developer → Keys → create a key with Apple Push Notifications service (APNs). You can paste the file, or base64 of that file. |
| `APNS_KEY_ID` | Yes, for iOS | The 10 character Key ID printed next to that key. |
| `APNS_TEAM_ID` | Yes, for iOS | The 10 character Team ID from Membership details. |
| `APNS_BUNDLE_ID` | No | Defaults to `com.hikarutech.bowlandroll`. Set it only if you send for a different bundle. |
| `APNS_ENV` | No | `production` (the default, and what TestFlight uses) or `sandbox` for a development install. |

Example, run on your computer, not committed:

```bash
fly secrets set FCM_SERVICE_ACCOUNT_JSON="$(cat ~/Downloads/bowl-roll-firebase.json)" --app bowl-roll-club
fly secrets set APNS_KEY_P8="$(cat ~/Downloads/AuthKey_XXXXXXXXXX.p8)" APNS_KEY_ID=XXXXXXXXXX APNS_TEAM_ID=YYYYYYYYYY --app bowl-roll-club
```

In Firebase, enable the API named **Firebase Cloud Messaging API** (the HTTP v1 one). The service account needs permission to create messaging messages. You do not upload the `.p8` into Firebase, because iOS is sent directly to Apple.

In Apple Developer, the App ID `com.hikarutech.bowlandroll` needs Push Notifications. The TestFlight workflow turns that on and refreshes the provisioning profile. The iOS export preset sets the push entitlement to Production.

## Store builds

Run **Actions → Store build: Android internal** and **Actions → Store build: iOS TestFlight** after this binary. Do not promote the Play release to production. Do not submit App Store review. The workflows already refuse those.

Android writes `google-services.json` into the project only on the runner, then exports `com.hikarutech.bowlandroll`. iOS exports the Xcode project, copies the plist in when the secret exists, compiles `BowlPush.m`, and checks the push entitlement before the archive.

Gear → Notifications can be flipped in a desktop build. The desktop build has no device token, so the club has nothing to buzz.

## Checks you can run here

```bash
node --test club/test_server.mjs club/test_push.mjs
python3 tools/test_bowl_release.py
python3 tools/test_ios_push_xcode.py
python3 tools/bowl_release.py check
```

Those do not call Google, Apple, Fly, or the stores. They check the decision to send, the signatures, a local club, the Android plugin archive, and the Xcode patch.

Rebuilding the Android plugin after a Java change:

```bash
ANDROID_JAR=/path/to/android.jar AAPT2=/path/to/aapt2 \
  FCM_JAR=/path/to/firebase-messaging-classes.jar \
  FIREBASE_COMMON_JAR=/path/to/firebase-common-classes.jar \
  PLAY_SERVICES_TASKS_JAR=/path/to/play-services-tasks-classes.jar \
  python3 tools/build_android_push.py
```

Then run `python3 tools/bowl_release.py stamp` only if `python3 tools/bowl_release.py check` says the binary surface changed, and only after the version code is raised again.
