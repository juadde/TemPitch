<p align="center"><img src="assets/icon/icon.png" width="128" alt=""></p>

# TemPitch

A free tuner for guitar, bass, ukulele, violin and other string instruments, with a chord library, a tuning fork and a metronome, on Android, iOS, Windows, macOS, Linux and the web. No ads, no account, no trackers.

- **Recognizes the string being played** and says whether to tighten or loosen it. You can also choose a string by hand.
- **12 instruments and a chromatic mode:** guitar (6 and 7 strings), bass (4 and 5 strings), ukulele, baritone ukulele, violin, viola, cello, double bass, mandolin and 5-string banjo.
- **Alternate tunings:** Drop D, Drop C, DADGAD, Open G, D and E, half or whole step down, low G ukulele, and more.
- **Reference notes** to tune by ear.
- **Chord library:** 20 kinds of chords on every root for guitar, ukulele, mandolin and banjo, in every tuning, with several positions, the fingers to use and the sound. Keep your favorites and see them all at a glance.
- **Tuning fork:** any note from C3 to B6.
- **Metronome** from 30 to 300 beats per minute: beats per bar, up to 4 clicks per beat, accent on the first beat, tap tempo. The clicks are computed to the sample, so it does not drift.
- **Adjustable pitch of A4**, from 415 to 466 Hz, and **needle speed**, from calm to very responsive.
- **Notes as you write them:** C D E, Do Re Mi, or the German names with H.
- **44 languages**, light and dark themes.
- **Private:** the sound is analyzed on your device, and never recorded or sent. [Privacy policy](https://juadde.github.io/TemPitch/privacy.html)

## Install

Builds are on the [releases page](https://github.com/juadde/TemPitch/releases).

| System | File | Notes |
| --- | --- | --- |
| Android | `tempitch-android.apk` | |
| Windows | `tempitch-windows-x64.zip` | Not signed: Windows may ask for confirmation. |
| macOS | `tempitch-macos.zip` | Not notarized: allow it in System Settings, Privacy & Security. |
| Debian, Ubuntu | `tempitch-linux-amd64.deb` | |
| Fedora, openSUSE | `tempitch-linux-x86_64.rpm` | |
| Arch Linux | `tempitch-linux-x86_64.pkg.tar.zst` | |
| Other Linux | `tempitch-linux-x64.tar.gz` | Needs GTK 3, `parecord` and `pactl` (package `pulseaudio-utils` or `libpulse`). |
| iOS | `tempitch-ios-unsigned.ipa` | Not signed: needs a sideloading tool. |

## Build it yourself

Install [Flutter](https://docs.flutter.dev/install) (stable channel), then:

```sh
git clone https://github.com/juadde/TemPitch.git
cd TemPitch
make run      # run it on this computer or the connected device
make test     # run the tests
make          # list the other targets: apk, linux, windows, macos, ios, web...
```

On Debian and Ubuntu, `make deps` installs what the Linux build needs. On Windows, run the commands in Git Bash; without `make`, `bash tool/bootstrap_platforms.sh` then `flutter run` does the same.

## Contribute

Branches, tests, translations and releases are described in [docs/MAINTAINING.md](docs/MAINTAINING.md).

## License

[GNU General Public License v3](LICENSE) or later.
