# Updating Bowl & Roll

This is a Godot 4.5 game. It is not an Expo app and it does not use EAS. Phone installs check a small JSON file on the club server and, when the file describes a newer game pack, download that pack. Club notifications use Firebase only as the Android delivery pipe. That setup is in `docs/NOTIFICATIONS.md`.

The club server is the same Fly app that runs live matches: `https://bowl-roll-club.fly.dev`.

Work in this repo is based on branch `cursor/flick-bowls-long-green-67eb` (open pull request 14), which is Bowl & Roll **1.5.52**. That is the first build whose installed copy can take an over-the-air update.

## What the phone does

On launch, `scripts/ota.gd` reads `https://bowl-roll-club.fly.dev/ota.json`. If that is down, it tries `https://hikaruwagamura.github.io/BowlAndRoll/ota.json`. The file looks like this:

```json
{
  "version": "1.5.53",
  "version_code": 62,
  "min_apk": 61,
  "pck_url": "https://bowl-roll-club.fly.dev/packs/BowlAndRoll-1.5.53.pck",
  "pck_sha256": "…64 hex characters…",
  "notes": "A small rules tweak"
}
```

The installed app compares those numbers with the copy baked into `scripts/ota.gd`:

- `version_code` must be higher than the pack the phone already applied, or the phone stays as it is.
- `min_apk` must be less than or equal to the phone's own `VERSION_CODE`. The 1.5.52 app is code **61**. The push build is **1.5.57**, code **66**. A pack with `min_apk` 66 is refused by a code 61 phone, and the game tells the player to install a new build.
- The downloaded file's SHA-256 must match `pck_sha256`.
- `scripts/boot.gd` loads the pack before the rest of the game. The pack is not allowed to replace `scripts/boot.gd` or `scripts/ota.gd`, so a download cannot switch off that check.

`min_apk` is the compatibility gate. Native code, plugins, Android permissions, the Godot version, and the loader itself are not inside the pack. If any of those change, the publish action refuses to ship the pack until a new store build exists and `min_apk` is high enough that older installs leave it alone.

## What can ship over the air

These can go out as a pack, with no new APK:

- Scripts, scenes, art, audio, and copy
- Balance, menus, and other game rules that stay inside GDScript

These need a store build (Play internal, and TestFlight when you want iOS):

- A newer Godot engine
- Android permissions, SDK levels, or CPU architectures
- Native plugins, `.so` / `.aar` libraries, or an Android manifest
- Changes to `scripts/boot.gd` or `scripts/ota.gd`
- Turning pack encryption on
- The store package name

Sideloaded phones that already have Bowl & Roll installed are package `com.hikarutech.flickdisc`. The Play build is a different app, package `com.hikarutech.bowlandroll`. They do not replace each other. Both can take the same pack while they are still on the same binary version code.

## Publish an over-the-air update

1. Merge the game change you want players to get. Do not bump `VERSION_CODE` in `scripts/ota.gd` for a pack-only change. That number belongs to the installed app.
2. On GitHub, open **Actions → Publish OTA update → Run workflow**.
3. Enter the version players should see, such as `1.5.53`.
4. Enter a version code higher than the installed binary and higher than the last pack. The push build is code **66**, so the next pack is **67**. That pack's `min_apk` is 66. A 1.5.52 phone will not apply it. The live 1.5.56 visual pack stays on `min_apk` 61.
5. Enter a short note. It is shown in the game.
6. Run it. The action exports the pack, checks that it does not contain the loader, deploys the club, and uploads the pack. Live matches drop for a short moment during the deploy.

A tag named `v1.5.53+62` runs the same action. The number after `+` is the version code.

You can build the same pack on a computer, without sending it to players:

```bash
tools/publish_ota.sh 1.5.53 62 "A small rules tweak"
```

That writes `club/ota.json` and `club/packs/BowlAndRoll-1.5.53.pck`. Players do not see it until the GitHub Action uploads it.

To confirm a publish, open `https://bowl-roll-club.fly.dev/ota.json` and check `version_code`, `min_apk`, and `pck_sha256`.

Phones whose binary code is at least `min_apk` pick the pack up the next time they are opened. The gold bar in the game says when a restart will start the new pack. A 1.5.52 phone keeps the 1.5.56 pack while `min_apk` on later packs is 66.

### If the action says the binary surface changed

The project no longer matches the app people have installed. Do not force the pack out.

1. Raise the version in `project.godot` (`config/version`), in `scripts/ota.gd` (`VERSION_NAME` and `VERSION_CODE`), and in the Android and iOS export presets.
2. The new `VERSION_CODE` must be higher than the previous one.
3. From the project root:

```bash
python3 tools/bowl_release.py stamp
```

4. Commit `ota/binary_compat.json` with that version bump.
5. Run **Store build: Android internal** (and the iOS workflow if you want TestFlight).
6. After that binary is installed, later packs use the new code as `min_apk`. Older installs will ask for the new build instead of applying the pack.

`python3 tools/bowl_release.py check` prints the current binary version when the tree is safe to pack. The OTA action runs that check and stops when it fails.

## Cut a store build

Store builds read the version already committed in the project. Bump it before you run the action. The action does not publish to Play production and does not submit an App Store review.

### Android, internal testing only

GitHub → **Actions → Store build: Android internal → Run workflow**.

It exports a signed `.aab` for `com.hikarutech.bowlandroll` and uploads it to the **internal** track. Testers you added in Play Console can install it. Everyone else cannot.

The Play app id is `4973672107850466421`. It has not had an upload yet. Google's API often refuses the first upload and asks you to upload one App Bundle from the Play Console website. If the action fails with that message:

1. Download the `bowl-and-roll-aab` artifact from the failed or successful export job.
2. In Play Console, open Bowl & Roll → Test and release → Internal testing → Create release.
3. Upload that `.aab` and roll it out to internal testing only. Do not promote it to production.
4. Run the action again for the next version. Later uploads can go through the API.

### iOS, TestFlight only

GitHub → **Actions → Store build: iOS TestFlight → Run workflow**.

This needs a GitHub-hosted Mac runner. It installs Godot 4.5.1, asks App Store Connect for a distribution certificate and an App Store profile, exports an Xcode project, and uploads an ipa to TestFlight. It sets `submit_beta_review` to false, so it does not send the build for external beta review or App Store review.

The first successful run may create the App Store Connect app "Bowl & Roll" (`com.hikarutech.bowlandroll`) if it is not there yet. That is the app record, not a review submission.

## Secrets

Values are never stored in the repo. Add them under GitHub → BowlAndRoll → Settings → Secrets and variables → Actions. The name must match exactly.

| Secret | Used by | How to get it |
| --- | --- | --- |
| `FLY_API_TOKEN` | Publish OTA update | Sign in to Fly as `team@hikarutech.com` (that account owns `bowl-roll-club`). Then run `fly tokens create deploy -a bowl-roll-club` and paste the token. A deploy token for that one app is enough. |
| `OTA_UPLOAD_TOKEN` | Publish OTA update | On your computer run `openssl rand -hex 32` and paste the result. The action copies it to the Fly app. Do not invent one in chat and do not commit it. |
| `ANDROID_KEYSTORE_BASE64` | Android store build | Already set. Base64 of the Play upload keystore. |
| `ANDROID_KEYSTORE_PASSWORD` | Android store build | Already set. Keystore password. |
| `ANDROID_KEY_ALIAS` | Android store build | Already set. The alias is `upload`. |
| `ANDROID_KEY_PASSWORD` | Android store build | Already set. Godot's Android build uses one password for the keystore and the key. The action copies the key into a temporary keystore that uses `ANDROID_KEYSTORE_PASSWORD` for both. If the export says the password was rejected, set the key password equal to the keystore password in this secret. |
| `PLAY_SERVICE_ACCOUNT_JSON` | Android store build | Already set. The Play Console service account JSON. It needs permission to release to testing tracks. |
| `APP_STORE_CONNECT_API_KEY` | iOS TestFlight | Already set. The full `.p8` file contents, including the BEGIN and END lines. |
| `APP_STORE_CONNECT_API_KEY_ID` | iOS TestFlight | Already set. |
| `APP_STORE_CONNECT_ISSUER_ID` | iOS TestFlight | Already set. |
| `APPLE_TEAM_ID` | iOS, only if the action asks | The 10 character Team ID from [developer.apple.com/account](https://developer.apple.com/account) → Membership details. Add it when Fastlane cannot tell which team the API key belongs to. |
| `IOS_DISTRIBUTION_P12_BASE64` | iOS, after the first certificate is created | Not set yet. The first iOS action creates a distribution certificate and uploads an artifact named `ios-signing` (kept for one day). Base64-encode `distribution.p12` from that artifact and save it here so the next run does not create another certificate. |
| `IOS_DISTRIBUTION_P12_PASSWORD` | iOS, with the p12 above | The password in `distribution-p12-password.txt` inside that same artifact. |

The API key has to be allowed to manage certificates and profiles (App Store Connect **Admin**, or App Manager with access to Certificates, Identifiers & Profiles). If the iOS action stops with a permissions error, that access is what is missing. There is no distribution certificate in the repo today.

`OTA_UPLOAD_TOKEN` and `FLY_API_TOKEN` are in the GitHub secrets. Club notifications still need the Fly secrets in `docs/NOTIFICATIONS.md`.

## The old keystore

`keystore/flickdisc-release.keystore` and the password `flickdisc-test` used to be in this public repo. They are removed from the tree and from `export_presets.cfg`. Git history still has them, and this change does not rewrite history. Treat that key as public. Do not use it for Play.

Phones that were sideloaded with that key keep working. New packs still install into that app. A later APK signed with the Play upload key is a different signature, so Android will not install it over the sideloaded app. Those players stay on package `com.hikarutech.flickdisc` and get game updates over the air. New store installs use `com.hikarutech.bowlandroll`.

## One-time club volume

Packs are stored on a Fly volume named `ota_data`, mounted at `/data` on the one club machine. The publish action creates that volume the first time it runs. A deploy of `club/` before the volume exists will fail, because `club/fly.toml` now asks for the mount. Create it by hand if you need to deploy the club first:

```bash
fly volumes create ota_data --app bowl-roll-club --region lhr --size 1 --yes
```

Keep a single machine. One volume attaches to one machine.

## What this document does not do

- It does not publish to the Play production track.
- It does not submit Bowl & Roll for App Store review.
- Running the checks in this repo does not send a pack to players. Only the **Publish OTA update** action does that.
