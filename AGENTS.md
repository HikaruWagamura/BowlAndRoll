# Bowl & Roll

Godot 4.5 game. Not Expo and not EAS. The phone build checks `https://bowl-roll-club.fly.dev/ota.json` and downloads a Godot resource pack. Read `docs/OTA.md` before changing exports, the club server, or anything under `.github/workflows/`.

Phone notifications are separate from that pack. Android uses a small Firebase Cloud Messaging plugin. iOS uses Apple Push Notification service directly. Read `docs/NOTIFICATIONS.md` before changing `scripts/push.gd`, `club/push.mjs`, or `native/`.

The 1.5.52 line, including the over-the-air loader, is on `cursor/flick-bowls-long-green-67eb` (pull request 14). The push binary is **1.5.53**, version code **62**, on top of the OTA store workflows (pull request 17). Later release work starts from that line, not from an older `main`.

## Packages

- Sideload installs stay `com.hikarutech.flickdisc`. That is a different Android app from the store build. Do not change it if you still want those installs to take over-the-air packs.
- Google Play and TestFlight use `com.hikarutech.bowlandroll`.
- The Play workflow uploads to the **internal** track only. Do not add a production track or an App Store review submission.

## Over-the-air rule

`scripts/ota.gd` refuses a pack when `min_apk` is greater than its baked `VERSION_CODE` (61 on the 1.5.52 app, 62 on the 1.5.53 push build). The pack must not include `scripts/boot.gd` or `scripts/ota.gd`. `python3 tools/bowl_release.py check` fails when permissions, the Godot version, native plugins, the iOS push entitlement, or those loader scripts change unless `ota/binary_compat.json` was stamped for a higher `VERSION_CODE`. Packs exported from the 1.5.53 tree set `min_apk` to 62, so a 1.5.52 phone will not apply them.

Ship scripts, scenes, art, and audio with **Actions → Publish OTA update**. Ship engine, permission, plugin, or loader changes with **Actions → Store build: Android internal** and, for iOS, **Actions → Store build: iOS TestFlight**.

Do not commit a release keystore or a password. `keystore/flickdisc-release.keystore` was removed because it had been public. History was not rewritten. Store builds sign with the GitHub secrets named in `docs/OTA.md`.

Do not run the publish workflow against live players for a trial. A local `tools/publish_ota.sh` only writes files; it does not upload them.
