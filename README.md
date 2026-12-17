<div align="center">
  <img src="assets/icon/icon.png" width="96" alt="Let's Cook Together icon" />
  <h1>Let's Cook Together</h1>
  <p><i>A black screen, a big clock and a 25-minute timer. Nothing else in the way.</i></p>
  <p><b>v1.0.0</b> · Flutter · Archived</p>
</div>

---

> [!IMPORTANT]
> This branch preserves **version 1** of the app, as it stood on **30 November 2025**.
> The project has since been renamed **Niyata**. See the
> [`master` branch](https://github.com/ShaijoGeorge/niyata/tree/master) for the current project.

## Overview

Let's Cook Together is a minimal focus clock with a Pomodoro timer. It runs full screen on a true black background, keeps the display awake, and hides its controls after a few seconds so only the time remains.

## What it does

- **Clock** in three formats: 24-hour, 12-hour with AM/PM, and 12-hour without AM/PM
- **Date** shown in the corner while the controls are visible
- **Pomodoro timer** with a fixed 25-minute focus session
- **Portrait and landscape**, switched from inside the app
- **Built-in guide** that opens on first launch

## Controls

| Action | Clock | Timer |
|:---|:---|:---|
| Tap | Show or hide controls | Show or hide controls (resets a finished timer) |
| Double tap | Change time format | Start or pause |
| Long press | | Reset |
| Top-left button | Open the guide | Open the guide |
| Top-right button | Rotate screen | Rotate screen |
| Bottom-right button | Switch to timer | Switch to clock |

## Built with

| Package | Used for |
|:---|:---|
| Flutter (Dart) | App framework |
| `intl` | Time and date formatting |
| `wakelock_plus` | Keeping the screen on |
| `audioplayers` | Timer audio |
| `shared_preferences` | Remembering that the guide has been shown |

The app code for this version lives in a single file, [`lib/main.dart`](lib/main.dart).

## Run locally

You need a Flutter release that includes Dart 3.10.1 or later.

```bash
git clone -b v1 https://github.com/ShaijoGeorge/niyata.git
cd niyata
flutter pub get
flutter run
```

Release builds for Android need your own signing details in `android/key.properties`.

## License

Copyright © 2025-2026 Shaijo George. All rights reserved. See [LICENSE](LICENSE).

---

<div align="center">
  <sub>Designed and developed by <a href="https://github.com/ShaijoGeorge">Shaijo George</a> · <a href="https://shaijogeorge.vercel.app/">Portfolio</a></sub>
</div>
