<p align="center">
  <img src="docs/images/icon.png" width="112" height="112" alt="Intermezzo icon">
</p>

<h1 align="center">Intermezzo</h1>

<p align="center">
  <strong>A break reminder that lives in the macOS menu bar.</strong><br>
  It covers every display when a break starts, and stays out of the way when you are busy.
</p>

<p align="center">
  <a href="https://github.com/usenetj23/Intermezzo/releases/latest">Download</a> |
  <a href="docs/AUTOMATION.md">Automation</a> |
  <a href="PRIVACY.md">Privacy</a> |
  <a href="#support">Support</a> |
  <a href="#po-polsku">Po polsku</a>
</p>

<p align="center">
  <img src="docs/screenshots/break-screen.png" alt="The break screen: a countdown, an exercise to do, and a trend of recent breaks over the desktop" width="860">
</p>

For macOS 14 or later on Apple Silicon, in **English** and **Polish**.

- **Free, every feature.** Donationware and open source (GPL-3.0): no account, no telemetry, nothing held back. Donations are welcome.
- **Knows when not to interrupt**: meetings, videos, working hours, holidays and time away.
- **More than a timer**: exercises, Pomodoro, statistics, evening light and keep awake.
- **Stays on your Mac.** The few network features are optional. See the [privacy policy](PRIVACY.md).
- **Signed and notarised by Apple** since 1.45.2.

https://github.com/user-attachments/assets/40f744f5-ea90-47ec-8063-807d48bffce3

## Breaks on your rhythm

<table>
  <tr>
    <td align="center" valign="bottom"><img src="docs/screenshots/status-bar-popup.png" alt="The menu-bar panel: countdown, Break now, Long break, +1 and +5 minutes, Keep awake and Light shortcuts" height="360"></td>
    <td align="center" valign="bottom"><img src="docs/screenshots/break-warning.png" alt="A pill that warns a short break is coming, with a countdown ring next to the cursor" width="420"></td>
  </tr>
  <tr>
    <td align="center"><sub>The menu-bar panel</sub></td>
    <td align="center"><sub>A warning before the break, and the countdown next to the cursor</sub></td>
  </tr>
</table>

Short and long breaks, or Pomodoro. Choose how strict it is: postpone a few times a day, no Skip at all, a soft break that only dims the screen, or just a reminder. During the break there are exercises, breathing and eye care, and whatever was playing is paused and resumed afterwards. The health content is documented in [docs/zrodla-zdrowie-oczu.md](docs/zrodla-zdrowie-oczu.md), written in Polish.

## Knows when not to interrupt

It waits while you are away, in a video call (Zoom, Teams, Webex, Meet, Skype) or watching a video. Set working hours per weekday (a night shift such as 22:00–06:00 works too), holidays and time off, or a work zone: breaks then run only while a calendar event, a VPN, a Wi-Fi or wired network or a saved place says you are at work.

<p align="center">
  <img src="docs/screenshots/settings-script-gallery.png" alt="Script gallery: ready-made rules for video calls, games, presentations and more" width="760">
</p>

Need your own condition? Rules are small AppleScripts, with a gallery of ready-made ones.

## See how it goes

<p align="center">
  <img src="docs/screenshots/settings-status.png" alt="Status: live countdown, break trend and actions" width="760">
</p>

The trend of recent breaks, streaks and a 12-week regularity map, with an option to turn off the scoring. Projects, a daily plan and interruptions, with PDF and CSV reports.

<details>
<summary>Statistics</summary>

<p align="center">
  <img src="docs/screenshots/settings-statistics.png" alt="Statistics: the last 7 days, success rate and an AI weekly summary" width="760">
</p>

</details>

## Light that follows the day

<p align="center">
  <img src="docs/screenshots/settings-light.png" alt="Light: the screen colour through the day, drawn as an hourly chart" width="760">
</p>

Warmer colour in the evening, by the clock, the sun or your own 24-hour curve, and brightness that can follow the ambient light. Exceptions per app and for full screen. Every monitor model keeps its own settings, and external displays can be dimmed through [BetterDisplay](https://github.com/waydabber/BetterDisplay).

<details>
<summary>Settings per monitor, and the offline map for your location</summary>

<p align="center">
  <img src="docs/screenshots/settings-light-monitors.png" alt="Light: settings per monitor model, and picking the location on a map" width="760">
</p>

</details>

**Keep awake** holds the Mac awake on request, during a focus session or while chosen apps run, with battery, Low Power Mode and heat limits.

## Optional AI

<p align="center">
  <img src="docs/screenshots/settings-ai.png" alt="AI: the Apple on-device model or a server compatible with the OpenAI API" width="760">
</p>

Off by default. It turns "I work Monday to Friday, 8 to 16, no breaks in meetings" into a list of changes you approve and can undo, writes the AppleScript for a rule from a description, and sums up your week. It runs on the model built into macOS 26 or newer, or on a server that speaks the OpenAI API, such as a local LM Studio or Ollama.

Nothing is sent unless you click one of these features. Window titles, network names, projects and file paths are never sent, and no answer is run or applied without your approval. An API key is kept in the Keychain.

## Works with other tools

`intermezzo://` addresses, Break Actions that run your Shortcuts, its own actions in the Shortcuts app, and an optional state file with event notifications: see [docs/AUTOMATION.md](docs/AUTOMATION.md). Settings sync between your Macs through any shared folder (iCloud Drive, OneDrive, Dropbox, SMB), with no server.

## More windows

<details>
<summary>All settings panes</summary>

<table>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/settings-breaks.png" alt="Breaks: presets, strictness and micro-reminders" width="440"><br><sub>Breaks</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/settings-general.png" alt="General: startup, idle time, working hours and the settings assistant" width="440"><br><sub>General</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/settings-focus-sessions.png" alt="Focus sessions: Pomodoro, natural seam and rhythm experiment" width="440"><br><sub>Focus sessions</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/settings-rules.png" alt="Rules: scripts that postpone or skip a break" width="440"><br><sub>Rules</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/settings-end-of-day.png" alt="End of day: an evening reminder to stop working" width="440"><br><sub>End of day</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/settings-flash-reminder.png" alt="Flash reminder: gentle flashes and a blink reminder" width="440"><br><sub>Flash reminder</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/settings-keep-awake.png" alt="Keep awake: keeps the Mac awake, with safety limits" width="440"><br><sub>Keep awake</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/settings-messages.png" alt="Messages: tips and articles shown during breaks" width="440"><br><sub>Messages</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/settings-exercises.png" alt="Exercises: a library of eye, neck, wrist and back exercises" width="440"><br><sub>Exercises</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/settings-appearance.png" alt="Appearance: surface themes, language and notifications" width="440"><br><sub>Appearance</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/settings-sync.png" alt="Sync and backup through any shared folder" width="440"><br><sub>Sync and backup</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/settings-advanced.png" alt="Advanced: natural-break detection and permissions" width="440"><br><sub>Advanced</sub></td>
  </tr>
</table>

</details>

## Install

1. Download `Intermezzo-<version>.dmg` from the [latest release](https://github.com/usenetj23/Intermezzo/releases/latest), open it and drag **Intermezzo** to **Applications**. Releases up to 1.45.2 came as a zip.
2. Open it and grant only the permissions you want to use. It works without any of them, and **Settings › Advanced › Permissions** shows what each one is for:
   - Calendar: meeting and holiday detection.
   - Location: weather, sun position, the saved-place work zone and the Wi-Fi network name.
   - Input Monitoring: detecting a natural pause in typing.
   - Screen Recording: the real desktop behind the rain and glass effects.
   - Accessibility and Automation: AppleScript rules and gallery scripts.

**Coming from 1.45.0 or older:** macOS ties permissions to the signature, which changed in 1.45.2, so it asks for them once more. If a switch in System Settings is on but Intermezzo does not see it, remove the entry and add it again.

Since 1.46 Intermezzo can update itself through [Sparkle](https://sparkle-project.org) (off by default). In **Settings › About › New versions** choose to be asked about each new release or to have it installed when the app quits. An update is installed only if its EdDSA signature matches the key built into the app and the new app carries the same Developer ID signature. Releases are notarised by Apple, but Sparkle does not check that itself. Versions up to 1.45.2 have to be updated by hand once.

### Verifying a download

Releases are built on GitHub's servers from the tagged source by the [Release workflow](.github/workflows/release.yml). Since 1.45.2 that build is then signed with a Developer ID, notarised by Apple and packed again on the developer's Mac ([how](docs/NOTARIZATION.md)); since 1.46.1 it is packed into a disk image that is signed and notarised as well. To check the disk image and the installed app:

```bash
spctl --assess --type open --context context:primary-signature --verbose=2 Intermezzo-1.46.1.dmg
```

```bash
spctl --assess --type execute --verbose=2 /Applications/Intermezzo.app
```

It must say `accepted` and `source=Notarized Developer ID`.

Other checks:
- Zips up to 1.45.0 carry a [build provenance attestation](https://docs.github.com/en/actions/security-for-github-actions/using-artifact-attestations): `gh attestation verify <zip> -R usenetj23/Intermezzo`. Signing changes the file, so it does not match the zip of later releases.
- Every push is scanned by [CodeQL](https://github.com/usenetj23/Intermezzo/security/code-scanning), GitHub's static security analysis, and the unit tests run on each change.
- Each release lists the disk image's SHA-256 checksum. Compare it with `shasum -a 256 Intermezzo-1.46.1.dmg`.
- You can always build the app yourself from source (see [Building](#building)).

## Privacy

No account, no telemetry, no server. The only network requests are the optional weather effect on the break screen ([Open-Meteo](https://open-meteo.com), receives the coordinates of your location), an optional YouTube background, the optional update check (Sparkle) and the AI features if you turn them on. [PRIVACY.md](PRIVACY.md) lists each one and what it sends.

## Known limitations

- Drinks stay in Intermezzo's own log: writing them to Health needs an entitlement that Apple restricts and the releases do not have.
- Some features use private macOS frameworks: MediaRemote for pausing media and DisplayServices for the ambient-light reading. They may stop working after a macOS update, and the app then falls back to simpler behaviour.
- URL commands such as `intermezzo://skip` can be opened by any web page. Turn off the ones you do not need in **Settings › General › Automation**. `button/<title>` never runs scripts or Shortcuts, and the `debug/…` addresses answer only after `defaults write com.automit.Intermezzo debugURLCommands -bool true`.
- Sync never carries code: a script path or a Shortcut name in a Break Action or a Rule stays on the Mac where it was chosen. Such an item made on another Mac arrives switched off, and you pick the script on this Mac.
- Tested on a MacBook Pro (M5, 128 GB), a MacBook Air (M4, 16 GB) and a Mac Studio (M3 Ultra, 96 GB). Not tried on Intel Macs or on many monitor models. **Settings › About › Copy diagnostics** puts what a bug report needs on your clipboard; nothing is sent.

## Building

You need the Xcode command-line tools with Swift 5.10 or later.

```bash
cd app
swift test --scratch-path ~/.cache/intermezzo-test   # unit tests
./scripts/build_app.sh                               # builds dist/Intermezzo.app
./scripts/build_app.sh --run                         # builds and launches it
```

Build outside folders synced by OneDrive or iCloud (the default scratch path is `~/.cache/intermezzo-build`). The extended attributes those services add can break code signing.

The script signs the app ad hoc, not like the releases, with a designated requirement based on the bundle identifier, so macOS keeps granted permissions across rebuilds.

### Project layout

```
app/
├── Package.swift
├── Sources/IntermezzoKit/    # pure logic (break engine, rules, sync, light, statistics), fully tested
├── Sources/IntermezzoApp/    # AppKit + SwiftUI app: menu bar, break screen, Settings
├── Tests/IntermezzoKitTests/ # unit tests
├── Support/                  # Info.plist, icon, sounds, translations (en.lproj, pl.lproj)
├── scripts/                  # build, localisation, end-to-end and performance scripts
└── tools/                    # generator for the synthesised ambient sounds
docs/                         # sources for the health content (Polish)
```

### Translations

UI strings are written in Polish in the code. Translations live in `app/scripts/l10n/{pl,en}/*.py`, and this command generates `Support/{en,pl}.lproj`:

```bash
cd app
python3 scripts/gen_localization.py --check --orphans
```

A missing translation falls back to the original text.

## Support

Intermezzo is donationware: free, with every feature, and it stays that way. If it helps you take better breaks, you can [buy me a coffee through GitHub Sponsors](https://github.com/sponsors/usenetj23). Bug reports and ideas in [Issues](https://github.com/usenetj23/Intermezzo/issues) help just as much.

See [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md). Report security issues privately, as described in [SECURITY.md](SECURITY.md).

## Licence

Copyright (C) 2026 usenetj23. The code is under the [GNU General Public License, version 3](LICENSE): you may use, change and share it, and a version you share must stay under the same licence, with its source. Versions up to and including 1.45.2 were released under the MIT licence and stay under it.

The licence does not cover:

- **The name Intermezzo and its icon.** Give a changed version its own name and icon.
- **Bundled music and map data.** They have their own licences, listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). As an additional permission under section 7 of the GPL, you may share Intermezzo together with these files.

---

## Po polsku

Intermezzo to przypominacz o przerwach dla macOS, działający z paska menu. Przerwa zasłania wszystkie ekrany naraz. Aplikacja wstrzymuje się w trakcie spotkań, filmów i poza godzinami pracy. Ma tryb Pomodoro i statystyki, cieplejsze światło wieczorem oraz synchronizację między Macami przez wspólny folder. Interfejs jest po polsku i po angielsku. Instrukcja budowania jest wyżej, w sekcji [Building](#building). Program jest darmowy, ze wszystkimi funkcjami, a rozwój możesz wesprzeć przez [GitHub Sponsors](https://github.com/sponsors/usenetj23).
