#!/usr/bin/env bash
# Generates the android/, ios/, macos/, web/, windows/ and linux/ folders
# with `flutter create`, then applies the few changes the app needs. They
# are not in the repository: they follow the templates of the Flutter in use.
# Safe to run several times.
#
#   bash tool/bootstrap_platforms.sh [platform,platform...]
set -euo pipefail
cd "$(dirname "$0")/.."
source tool/app.env

microphone_reason="$APP_NAME listens to the instrument to find the note. Nothing is recorded or sent."

# Fails when a template changed so much that an edit no longer applies.
require() {
  grep -q -- "$2" "$1" || { echo "$1: '$2' is missing after the edit" >&2; exit 1; }
}

flutter create \
  --platforms="${1:-android,ios,macos,web,windows,linux}" \
  --org "$APP_ORG" \
  --project-name "$APP_PACKAGE" \
  --no-pub \
  .
# The template adds a test of its counter app.
rm -f test/widget_test.dart

manifest=android/app/src/main/AndroidManifest.xml
if [ -f "$manifest" ]; then
  perl -pi -e "s|android:label=\"[^\"]*\"|android:label=\"$APP_NAME\"|" "$manifest"
  # The microphone permission comes from the record plugin. It must not hide
  # the app from devices without one: the reference notes still work.
  if ! grep -q 'android.hardware.microphone' "$manifest"; then
    perl -0pi -e 's|<application|<uses-permission android:name="android.permission.RECORD_AUDIO"/>\n    <uses-feature android:name="android.hardware.microphone" android:required="false"/>\n    <application|' "$manifest"
  fi
  require "$manifest" 'android.permission.RECORD_AUDIO'
  require "$manifest" "android:label=\"$APP_NAME\""
fi

# iOS and macOS show this text when they ask for the microphone.
for plist in ios/Runner/Info.plist macos/Runner/Info.plist; do
  if [ -f "$plist" ]; then
    if ! grep -q 'NSMicrophoneUsageDescription' "$plist"; then
      REASON="$microphone_reason" perl -0pi -e 's|</dict>\s*</plist>|\t<key>NSMicrophoneUsageDescription</key>\n\t<string>$ENV{REASON}</string>\n</dict>\n</plist>|' "$plist"
    fi
    require "$plist" 'NSMicrophoneUsageDescription'
  fi
done
if [ -f ios/Runner/Info.plist ]; then
  perl -0pi -e "s|(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)|\${1}$APP_NAME\${2}|" ios/Runner/Info.plist
  require ios/Runner/Info.plist "<string>$APP_NAME</string>"
fi
if [ -f macos/Runner/Configs/AppInfo.xcconfig ]; then
  perl -pi -e "s|^PRODUCT_NAME = .*|PRODUCT_NAME = $APP_NAME|" macos/Runner/Configs/AppInfo.xcconfig
  require macos/Runner/Configs/AppInfo.xcconfig "PRODUCT_NAME = $APP_NAME"
fi
# The macOS sandbox blocks the microphone without this entitlement.
for entitlements in macos/Runner/Release.entitlements macos/Runner/DebugProfile.entitlements; do
  if [ -f "$entitlements" ]; then
    if ! grep -q 'com.apple.security.device.audio-input' "$entitlements"; then
      perl -0pi -e 's|</dict>|\t<key>com.apple.security.device.audio-input</key>\n\t<true/>\n</dict>|' "$entitlements"
    fi
    require "$entitlements" 'com.apple.security.device.audio-input'
  fi
done

if [ -f web/index.html ]; then
  # The engine that plays the reference notes (flutter_soloud).
  if ! grep -q 'init_soloud.js' web/index.html; then
    perl -0pi -e 's|</body>|  <script src="assets/packages/flutter_soloud/web/init_soloud.js" defer></script>\n</body>|' web/index.html
  fi
  # Sound on the iPhone: before the app, which asks for the microphone.
  cp tool/web/audio.js web/audio.js
  if ! grep -q 'src="audio.js"' web/index.html; then
    perl -0pi -e 's|</head>|  <script src="audio.js"></script>\n</head>|' web/index.html
  fi
  # The spinner shown while the browser downloads the app. Replaced when it is
  # already there, so that a change to it applies.
  perl -0pi -e 'BEGIN { open(my $file, "<", "tool/web/loading.html") or die $!; local $/; $loading = <$file>; }
    s|  <!-- loading: start.*<!-- loading: end -->\n||s; s|<body>\n|<body>\n$loading|' web/index.html
  perl -pi -e "s|<title>[^<]*</title>|<title>$APP_NAME</title>|; s|(apple-mobile-web-app-title\" content=\")[^\"]*|\${1}$APP_NAME|; s|(name=\"description\" content=\")[^\"]*|\${1}Free tuner for guitar, bass, ukulele, violin and other string instruments, with a chord library, a tuning fork and a metronome.|" web/index.html
  perl -pi -e "s|(\"(?:name\|short_name)\": \")[^\"]*|\${1}$APP_NAME|; s|(\"description\": \")[^\"]*|\${1}Free tuner for guitar, bass, ukulele, violin and other string instruments, with a chord library, a tuning fork and a metronome.|" web/manifest.json
  require web/index.html 'init_soloud.js'
  require web/index.html 'src="audio.js"'
  require web/index.html 'id="loading"'
  require web/index.html "<title>$APP_NAME</title>"
  require web/manifest.json "\"name\": \"$APP_NAME\""
fi

# Window titles.
if [ -f linux/runner/my_application.cc ]; then
  perl -pi -e "s|(_set_title\([^,]*, )\"[^\"]*\"|\${1}\"$APP_NAME\"|g" linux/runner/my_application.cc
  require linux/runner/my_application.cc "\"$APP_NAME\""
fi
if [ -f windows/runner/main.cpp ]; then
  perl -pi -e "s|(window.Create\(L)\"[^\"]*\"|\${1}\"$APP_NAME\"|" windows/runner/main.cpp
  require windows/runner/main.cpp "L\"$APP_NAME\""
  # Details of the executable.
  NAME="$APP_NAME" perl -pi -e 's#(VALUE "(?:FileDescription|ProductName)", )"[^"]*"#$1"$ENV{NAME}"#;
    s#(VALUE "CompanyName", )"[^"]*"#$1"juadde"#;
    s#(VALUE "LegalCopyright", )"[^"]*"#$1"Copyright (C) juadde. GNU GPL v3."#' windows/runner/Runner.rc
  require windows/runner/Runner.rc "\"ProductName\", \"$APP_NAME\""
fi

flutter pub get

# Icons, for the folders that exist: flutter_launcher_icons fails on a
# missing one.
exists() { if [ -d "$1" ]; then echo true; else echo false; fi; }
mkdir -p build
cat > build/launcher_icons.yaml <<YAML
flutter_launcher_icons:
  image_path: assets/icon/icon.png
  android: $(exists android)
  adaptive_icon_background: "#00696D"
  adaptive_icon_foreground: assets/icon/icon_foreground.png
  ios: $(exists ios)
  remove_alpha_ios: true
  web:
    generate: $(exists web)
    image_path: assets/icon/icon.png
    background_color: "#00696D"
    theme_color: "#00696D"
  windows:
    generate: $(exists windows)
    image_path: assets/icon/icon.png
    icon_size: 256
  macos:
    generate: $(exists macos)
    image_path: assets/icon/icon.png
YAML
dart run flutter_launcher_icons -f build/launcher_icons.yaml

# Launch screens: the logo in the middle, on the background of the app. The web
# has its own, with a spinner (tool/web/loading.html). Desktop systems have none.
if [ -d android ] || [ -d ios ]; then
  cat > build/native_splash.yaml <<YAML
flutter_native_splash:
  android: $(exists android)
  ios: $(exists ios)
  web: false
  color: "#F4FBFA"
  color_dark: "#0E1415"
  image: assets/icon/splash.png
  # Android 12 and later cut the icon to a circle themselves.
  android_12:
    color: "#F4FBFA"
    color_dark: "#0E1415"
    image: assets/icon/icon_foreground.png
    icon_background_color: "#00696D"
    icon_background_color_dark: "#00696D"
YAML
  dart run flutter_native_splash:create --path=build/native_splash.yaml
  if [ -d android ]; then
    require android/app/src/main/res/values-v31/styles.xml 'windowSplashScreenAnimatedIcon'
    require android/app/src/main/res/drawable/launch_background.xml '@drawable/splash'
  fi
fi
