# Maintaining TemPitch

## Branches and releases

| What | Level | GitHub release | Web app |
| --- | --- | --- | --- |
| Pull request (from a `feature/...` branch, to `develop`) | none | nothing is published | |
| Push on `develop` | alpha: nightly builds | `v<version>-alpha.<build>` | `/alpha/` |
| Push on `main` (merge of `develop`) | beta: closed tests | `v<version>-beta.<build>` | `/beta/` |
| Tag `vX.Y.Z-rc.N` on `main` | rc: open tests | `vX.Y.Z-rc.N` | `/rc/` |
| Tag `vX.Y.Z` on `main` | stable: production | `vX.Y.Z`, latest release | `/` |

The version is in `pubspec.yaml` (`version: X.Y.Z+1`; the number after `+` is replaced by the build number of the pipeline). A tag that does not match it fails. Raise it in the first pull request after a stable release, together with `appVersion` in `lib/app_info.dart` (a test compares them). The About dialog shows both, as in `Version: 0.1.0 (28)`; a local build has no build number and shows `Version: 0.1.0`.

```sh
git switch main && git pull
git tag v1.0.0-rc.1 && git push origin v1.0.0-rc.1   # open tests
git tag v1.0.0 && git push origin v1.0.0             # production
```

One pipeline does everything, `.github/workflows/ci.yml`: checks, security scans, every build, then the release. Nothing is published unless all of it passed, except the macOS and iOS builds: GitHub is often short of Mac runners, so they are added to the release when they are ready. If they were cancelled for lack of a runner, re-run the failed jobs. The build number is the run number of that workflow: keep its file name. `tool/release_plan.py` decides the level, `tool/site_plan.py` which release each web address serves.

The Linux app is opened on a virtual screen on Ubuntu 24.04, the oldest version supported, and on the latest one (`tool/linux_launch_test.sh`); the `linux-launch-*` artifacts of the run have the screenshots. On a computer with Docker: `make linux-packages linux-launch-test UBUNTU=24.04`.

The stores (Google Play, Microsoft Store, Snap Store...) are not connected yet, except the internal testing of Google Play (see [Google Play](#google-play)).

## Settings to make once on GitHub

- **Default branch:** `develop`, so that pull requests target it.
- **Web app:** Settings > Pages > Source: "GitHub Actions", then the repository variable `PAGES_ENABLED` = `true`. In Settings > Environments > `github-pages`, allow `develop`, `main` and the `v*` tags to deploy.
- **Security:** Settings > Code security: enable Dependabot alerts, Dependabot security updates and private vulnerability reporting.

### Android key

Android only updates an app signed with the same key. Without one, the alpha and beta APKs are signed with a throwaway key (uninstall the previous build to install the next), and rc and stable releases fail.

```sh
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 upload-keystore.jks   # macOS: base64 -i upload-keystore.jks
```

Keep the file and its password safe, outside the repository. Then, in Settings > Secrets and variables > Actions: secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` and, if it differs, `ANDROID_KEY_PASSWORD`; variable `ANDROID_KEY_ALIAS` = `upload`.

## Google Play

The listing is in `fastlane/metadata/android/<locale>/`: texts, release notes and images. `tool/check_store_listing.py` checks the limits of the store. After a change to a screen, `make store-images` draws the screenshots and the feature graphic again (`screenshots/screenshots_test.dart`, needs `pip install pillow` and the DejaVu Sans font, or the path of another font with ♯ and ♭ in `SIGNS_FONT`).

The privacy policy is `site/privacy.html`, published at <https://juadde.github.io/TemPitch/privacy.html> with the web app.

Each push on `develop` sends its App Bundle to **internal testing** (`tool/play_upload.py`). The other tracks are still by hand: upload `tempitch-android.aab` of a GitHub release in the Play Console. As long as Google never reviewed the app, its API only accepts drafts: roll each one out in the Play Console.

To set the upload up, once:

1. In Google Cloud, enable the [Google Play Android Developer API](https://console.cloud.google.com/apis/library/androidpublisher.googleapis.com) in a project, and create a [service account](https://console.cloud.google.com/iam-admin/serviceaccounts) with a JSON key.
2. In the Play Console, Users and permissions, invite the address of the service account, for this app only, with "View app information" and "Release apps to testing tracks".
3. On GitHub, put the content of the JSON file in the repository secret `PLAY_SERVICE_ACCOUNT_JSON`.

The builds made before the key was set up have a throwaway key: never upload them, Google would register that key for the app.

| Question in the Play Console | Answer |
| --- | --- |
| Package name | `com.juadde.tempitch` |
| App or game, price | App, free |
| Category | Music & Audio |
| Privacy policy | <https://juadde.github.io/TemPitch/privacy.html> |
| Ads, advertising ID | No |
| Sign-in details | Everything is available without signing in |
| Data safety | No data collected or shared: the sound stays on the device |
| Government, financial, health | No |

## Code

| Folder | Content |
| --- | --- |
| `lib/audio` | Pitch detection, microphone, notes and metronome sounds |
| `lib/music` | Notes, instruments, tunings and chords |
| `lib/state` | Riverpod providers: tuner, chords, tuning fork, metronome and settings |
| `lib/ui` | Screens |
| `lib/l10n` | Texts, one file per language |
| `screenshots`, `fastlane` | Images and texts of the store listing |
| `site` | Privacy policy |
| `tool` | Platform folders, packages and pipeline scripts |

The `android/`, `ios/`, `linux/runner/`, `macos/`, `web/` and `windows/` folders are not in the repository: `tool/bootstrap_platforms.sh` generates them with the Flutter in use and applies the changes of the app (microphone permission, name, icons). Name and identifiers are in `tool/app.env`.

### How a note is found

`PitchDetector` applies the McLeod pitch method: it measures the period of the wave with an autocorrelation, not the loudest frequency, so low strings are found even when a small microphone misses their fundamental. `PitchTracker` cuts the microphone stream into overlapping windows (4096 samples, 8192 for the bass and the double bass) and takes the median of the last five pitches. `PitchSmoother` then calms the value for the eye: small wobbles are averaged out, the peg is followed faster, and the last value stays two seconds after the sound. How fast is a setting (`NeedleSpeed`, a slider from 0 to 10). The figures change about three times a second. The tests play every string of every tuning to it, in tune and out of tune, and accept an error of 1 cent.

### Web app on the iPhone

`tool/web/audio.js` asks WebKit for the sound of a media player, which the silent mode does not mute (and which pauses the music of other apps), and wakes the sound at each tap after an interruption. The bars of the browser take a lot of height: `test/layout_test.dart` checks that the main buttons stay in sight.

### How the metronome keeps time

`barWav` computes a whole bar, with each click on its sample, and the audio engine repeats it. No timer decides when a click sounds, so a busy device cannot make it late. The dots on the screen follow the position of the player.

### How chords are found

No list of shapes: `voicingsFor` in `lib/music/chords.dart` tries every way to press the strings of a tuning, keeps those a hand can hold with the right notes, and sorts them by difficulty. A new tuning therefore has its chords at once. `test/chords_test.dart` checks that the first shape is the one chord books show, for the common chords of each instrument: after a change to the sorting, or when a musician reports a strange shape, add the expected one there. Favorites are saved as `Chord.id` (`9:minor`): never rename a `ChordType`.

### Add an instrument or a tuning

Add its id and notes in `lib/music/instruments.dart`, its name in every file of `lib/l10n/languages/`, and its number of strings in `test/music_test.dart`. If chords are played on it, add it to `chordInstruments`.

### Add or correct a language

Copy `lib/l10n/languages/en.dart`, translate it, and list it in `lib/l10n/app_strings.dart`. The app does not compile when a text is missing, and the tests check that every language fits on small screens. Corrections by native speakers are welcome.

### Launch screen

On Android and iOS, `flutter_native_splash` makes the launch screen with the logo; its settings are in `tool/bootstrap_platforms.sh`.

The browser downloads the app before Flutter can draw anything. Until the first frame, the page shows the logo and the spinner of `tool/web/loading.html`, which `tool/bootstrap_platforms.sh` puts in `web/index.html`. The colors of both are those of the theme, checked by `test/launch_screen_test.dart`. After a change: `make setup`.

### Icon

Drawn in `assets/icon/*.svg`. After a change:

```sh
rsvg-convert -w 1024 -h 1024 assets/icon/fork.svg -o assets/icon/icon.png
rsvg-convert -w 1024 -h 1024 assets/icon/fork_foreground.svg -o assets/icon/icon_foreground.png
rsvg-convert -w 384 -h 384 assets/icon/splash.svg -o assets/icon/splash.png
make setup
```
