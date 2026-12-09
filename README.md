# ✦ ShipLog

A lightweight, native macOS menu bar app that quietly turns your local Git activity across all your projects into a daily, weekly, and monthly momentum snapshot.

Built for builders who juggle multiple repositories at once and rarely stop to look back at how much they actually shipped.

<p align="center">
  <img src="assets/preview.png" alt="ShipLog menu bar panel in Preview Mode with the Liquid Glass design" width="440" />
</p>

---

## Features

- **Lives in Your Menu Bar:** Displays a minimal `✦` icon and today's commit count — zero Dock clutter.
- **Dynamic Builder Persona:** Automatically adapts to your coding rhythm (*Multiverse Commander*, *Night Architect*, *Code Surgeon*, *Unstoppable Force*, *Heavy Builder*, *Relentless*, *In The Zone*).
- **Peak Hour & 24-Hour Rhythm:** See the exact hour you hit peak momentum with a sleek hourly bar chart.
- **Deep Flow & Streak:** Tracks your longest uninterrupted coding run and consecutive shipping days (`🔥`).
- **Impact & MVP Project:** Highlights your top project of the day/week/month, commit share, lines added/removed, files changed, and latest commit message. Click any project to open it in Finder.
- **One-Click Summary:** Copy a clean text recap of your day/week/month to share anywhere.
- **Launch at Login & Preview Mode:** Toggle auto-start on boot or test the UI with sample data from Settings.
- **100% Local & Private:** Reads local `.git` history using your configured `git user.email` (ignoring merges and other authors). No accounts, no tokens, no telemetry.

---

## Download

Grab `ShipLog.zip` from the [Releases](https://github.com/selinihtyr/ShipLog/releases) page, unzip it, and drag `ShipLog.app` into `/Applications`.

The app is not notarized by Apple, so macOS blocks its first launch. Open **System Settings → Privacy & Security** and click **Open Anyway**. The prebuilt app targets Apple Silicon and was built on macOS 27; on other Macs, build from source below.

## Build from Source

Requirements:

- macOS 14.0+ (Sonoma or newer)
- Swift 6+ / Xcode Command Line Tools (`xcode-select --install`)

```bash
git clone https://github.com/selinihtyr/ShipLog.git
cd ShipLog
chmod +x build_app.sh
./build_app.sh
open ShipLog.app
```

Drag `ShipLog.app` into `/Applications` and enable **Launch at Login** from the gear icon inside the popover.

---

## Tech Stack

- **Swift & SwiftUI** (`MenuBarExtra`, zero external dependencies)
- **ServiceManagement** (`SMAppService` for Launch at Login)
- Local `git log` scanning across user-selected project folders (up to 3 levels deep)

---

## License

MIT — see [LICENSE](LICENSE).
