<div align="center">
  <img src="assets/logo/icon.png" width="132" alt="PrayerScreen app icon" />
  <h1>PrayerScreen</h1>
  <p><strong>Your Mac reminds you, gently.</strong><br />
  At every prayer time, all of your screens blur and an Arabic-inspired overlay asks you to confirm what you prayed.</p>
  <p lang="ar" dir="rtl">حان وقت الصلاة</p>
  <p>
    <a href="https://github.com/Djadweb/prayer-screen/releases/latest"><img src="https://img.shields.io/badge/download-DMG-E8B45A?style=for-the-badge" alt="Download the DMG" /></a>
    <img src="https://img.shields.io/badge/macOS-14%2B-0E1630?style=for-the-badge" alt="macOS 14 or later" />
    <img src="https://img.shields.io/badge/offline-100%25%20local-0E1630?style=for-the-badge" alt="100% local" />
  </p>
</div>

PrayerScreen lives quietly in your menu bar. When a prayer comes in, it covers every display with a blurred,
dimmed overlay in midnight and gold, and it does not go away until you tick off the prayer you made.
If you were asleep, locked out, or the lid was closed, it catches you up with a checklist of every prayer
still due that day.

All prayer times are computed **locally** on your Mac from your coordinates - there is no account, no
analytics, and no tracking of any kind.

## Features

- **Every screen, blurred.** A full-screen overlay on all displays at shielding window level, with a real
  backdrop blur and Arabic typography (Amiri and Reem Kufi, bundled).
- **Catch-up checklist.** On launch or wake, every prayer due today that you haven't confirmed is listed;
  each row must be checked before the button unlocks. Confirmed prayers never nag you again that day.
- **No accidental dismissal.** Esc, ⌘W, clicking away and Mission Control won't close the overlay - only
  "I prayed" (صليت) will.
- **Menu-bar companion.** Next prayer and a live countdown, a crescent icon, and settings one click away.
- **Accurate, configurable times.** Automatic location via CoreLocation, or 30+ built-in cities / custom
  coordinates. Calculation methods: Muslim World League (default), ISNA, Egyptian, Karachi, Umm al-Qura.
- **Starts with your Mac.** Launch at login is one toggle (on by default).
- **Private by design.** No account, no ads, no network calls, no tracking.

## Screenshots

| Prayer-time overlay | Catch-up checklist |
| --- | --- |
| ![Prayer time overlay](docs/screenshots/overlay-single.png) | ![Catch-up checklist overlay](docs/screenshots/overlay-catchup.png) |

| Menu bar | Settings |
| --- | --- |
| ![Menu bar menu](docs/screenshots/menu-bar.png) | ![Settings window](docs/screenshots/settings.png) |

## Requirements

- macOS 14 (Sonoma) or later
- Apple silicon Mac
- A location (grant Location access, or pick a city in Settings)

## Install

1. **Download** [PrayerScreen-1.0.0.dmg](https://github.com/Djadweb/prayer-screen/releases/download/v1.0.0/PrayerScreen-1.0.0.dmg) from the Releases page
   (or from the [landing page](https://prayer-screen-djadwebs-projects.vercel.app)).
2. **Open the DMG** and drag **PrayerScreen** into **Applications**.
3. **First launch:** the app is ad-hoc signed, so macOS may refuse the first double-click.
   Right-click the app → **Open**, or go to **System Settings → Privacy & Security → Open Anyway**.
4. **Allow Location** on first run (or open **Settings…** from the menu bar and choose a city manually).

A crescent appears in your menu bar - that's PrayerScreen at work.

## Quit or disable

- **Quit:** click the crescent → **Quit PrayerScreen** (⌘Q).
- **Stop starting at login:** Settings… → General → turn off **Launch at login**.
- **Uninstall:** quit the app and delete it from Applications.
- While an overlay is showing, the only way out is confirming the prayers listed - that is by design.
  If you need to stop reminders entirely, quit the app from the menu bar first.

## Build from source

Requires macOS 14+ with the Command Line Tools (a full Xcode install is not needed).

```bash
git clone https://github.com/Djadweb/prayer-screen.git
cd prayer-screen
./scripts/build_app.sh     # release build → build/PrayerScreen.app
./scripts/install.sh       # installs to /Applications, registers login item, launches
```

Or run `swift build -c release` and assemble the bundle yourself.

Useful command-line helpers in the built app:

```bash
/Applications/PrayerScreen.app/Contents/MacOS/PrayerScreen --print-times
/Applications/PrayerScreen.app/Contents/MacOS/PrayerScreen --preview       # 10-second overlay preview
/Applications/PrayerScreen.app/Contents/MacOS/PrayerScreen --login-status
```

## Privacy

Prayer times are calculated on your Mac from your latitude and longitude using standard astronomical
formulas. Your location never leaves the device. The app makes no network requests, has no account
system, and collects no analytics.

## Credits

- Arabic type: [Amiri](https://github.com/aliftype/amiri) and [Reem Kufi](https://github.com/aliftype/reem-kufi),
  bundled under the SIL Open Font License (see `Resources/Fonts/`).
