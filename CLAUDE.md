# TemPitch: notes for Claude

- Everything in the repository is in English: code, comments, docs, commits, pull requests. Only the app and its store listing (`fastlane/metadata/android/`) are translated.
- Work on a `feature/...` branch and open a pull request to `develop`. `develop` publishes the nightly (alpha) builds, `main` the closed tests (beta), `vX.Y.Z-rc.N` tags the open tests and `vX.Y.Z` tags production. The owner merges and tags. Details: `docs/MAINTAINING.md`.
- Every feature comes with its tests. `make check` runs what the pipeline checks.
- Use the latest stable versions of Flutter, packages and actions; the pipeline fails when one is outdated.
- Every user-facing text is a field of `Translation` (`lib/l10n/translation.dart`), translated in all the files of `lib/l10n/languages/`.
- A user-facing change also updates the store listing: texts and release notes in `fastlane/metadata/android/`, images with `make store-images`, and `site/privacy.html` if the app uses new data, a permission or the network.
- Platform folders are generated, never edited or committed: change `tool/bootstrap_platforms.sh`.
- Widgets come from `package:material_ui/material_ui.dart`; never import `flutter/material.dart` or `flutter_localizations` (same names, distinct types).
- The app must stay buildable on a developer's computer with `make`: no step that only the pipeline can do.
- `ci.yml` keeps its file name: its run number is the build number of every platform.
- The README is for users and stays short; the rest goes in `docs/MAINTAINING.md`.
