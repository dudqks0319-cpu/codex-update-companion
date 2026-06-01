# Codex Update Companion

> Understand what changed in Codex before updating.

[한국어 README](README.ko.md)

![Codex Update Companion promotional screenshot](docs/assets/codex-update-companion-promo.png)

Codex Update Companion is a privacy-first, unofficial macOS menu bar app for tracking Codex Mac app and CLI updates. It turns long release notes into readable, source-backed summaries from your menu bar.

It checks whether the Codex app is running, compares installed and latest Codex versions, and shows updates from the official OpenAI Codex changelog, the Codex Mac app update feed, and the public `openai/codex` GitHub releases.

Unofficial companion app. Not affiliated with OpenAI.

## Features

- Native macOS menu bar app built with `NSStatusItem`
- Dock icon hidden by default
- Codex app launch/quit detection through `NSWorkspace`
- Installed Codex Mac app version and latest appcast comparison
- Public GitHub Releases API fetcher
- Official OpenAI Codex changelog fetcher
- Surface classification for Mac App, CLI, IDE, GitHub Review, model, plugin, and security-related updates
- Release cards with version, date, title, rule-based summary, impact level, and original source link
- Detail window with plain-language explanation, user impact, cautions, source evidence, and original release notes
- Long GitHub release notes parsed into `New Features`, `Bug Fixes`, `Documentation`, `Chores`, and `Changelog`
- PR numbers, authors, and source evidence preserved where available
- Local JSON cache that survives app restarts
- Read/unread state
- New-release notification toggle
- Login item toggle
- Error and empty states instead of crashes when the network fails
- Localized UI resources for English, Korean, Japanese, and Simplified Chinese

## Localization

Codex Update Companion supports English, Korean, Japanese, and Simplified Chinese. The app follows the user's macOS language settings.

| English | Korean |
|---|---|
| ![English localization screenshot](docs/assets/localization/codex-update-companion-en.png) | ![Korean localization screenshot](docs/assets/localization/codex-update-companion-ko.png) |

| Japanese | Simplified Chinese |
|---|---|
| ![Japanese localization screenshot](docs/assets/localization/codex-update-companion-ja.png) | ![Simplified Chinese localization screenshot](docs/assets/localization/codex-update-companion-zh-Hans.png) |

## Build

Terminal:

```bash
swift build
```

Xcode:

1. Open `Package.swift` in Xcode.
2. Select the `CodexUpdateCompanion` scheme.
3. Build or run for macOS.

## Run

Create and launch a development app bundle:

```bash
./script/build_and_run.sh
```

Run verification:

```bash
./script/build_and_run.sh --verify
```

Verify the app bundle structure for CI:

```bash
./script/build_and_run.sh --verify-bundle
```

Show logs:

```bash
./script/build_and_run.sh --logs
```

The generated app bundle is written to:

```text
dist/Codex Update Companion.app
```

## Scripts

- `script/build_and_run.sh`: development script for building, launching, logging, and verification.
- `script/build_bundle.sh`: creates a debug or release app bundle without launching it.
- `script/verify_bundle.sh`: validates the app bundle structure. Add `--strict-signing` to verify signing and Gatekeeper assessment.
- `script/package_dmg.sh`: packages the app bundle into a DMG. It uses `hdiutil`, so it can fail in sandboxed or CI environments; verify locally on macOS before distribution.
- `script/notarize.sh`: submits the DMG for notarization and staples the result.

## CI

`.github/workflows/release-gate.yml` runs on pushes to `main` and pull requests:

```bash
swift build
swift test
./script/build_bundle.sh debug
./script/verify_bundle.sh "dist/Codex Update Companion.app"
```

## Data And Permissions

This app does **not**:

- Ask for OpenAI login information
- Ask for a GitHub personal access token
- Read or modify Codex app internal files
- Scan user project folders
- Request Accessibility permission
- Request Screen Recording permission

This app only uses:

- Running application metadata to detect whether Codex is open
- Public GitHub Releases API: `https://api.github.com/repos/openai/codex/releases?per_page=20`
- Official OpenAI Codex changelog: `https://developers.openai.com/codex/changelog`
- Public Codex Mac app update feed: `https://persistent.oaistatic.com/codex-app-prod/appcast.xml`
- `/usr/bin/env codex --version` to check the local CLI version, with a 3-second timeout
- Local JSON cache under Application Support
- macOS notifications, only when enabled by the user

## Distribution

This repository is public under the MIT license. Distribution builds are provided as notarized DMGs through GitHub Releases.

Install the current beta with one terminal command:

```bash
tmp="$(mktemp -d)" && curl -L "https://github.com/dudqks0319-cpu/codex-update-companion/releases/download/v0.1.0-beta.2/CodexUpdateCompanion.dmg" -o "$tmp/CodexUpdateCompanion.dmg" && hdiutil attach "$tmp/CodexUpdateCompanion.dmg" -mountpoint "$tmp/CodexUpdateCompanion" -quiet && cp -R "$tmp/CodexUpdateCompanion/Codex Update Companion.app" /Applications/ && hdiutil detach "$tmp/CodexUpdateCompanion" -quiet && open "/Applications/Codex Update Companion.app"
```

Current beta release:

- `v0.1.0-beta.2`
- Asset: `CodexUpdateCompanion.dmg`
- SHA-256: `f01a5b3df44506c11e90095476ec599757adbf6ce4a4ee7a07428c33a6b73a82`
- Apple notarization: Accepted
- Stapling: complete

## Why This Exists

Codex updates move fast. Some releases include dozens of changes across CLI, TUI, MCP, OAuth, tool schemas, packaging, remote sessions, permission behavior, and the Mac app.

Codex Update Companion turns those long release notes into a readable, source-backed explanation from your macOS menu bar.

## Direct Distribution Checklist

Early beta release notes are kept in `docs/releases/`.

1. Prepare an Apple Developer Program account.
2. Sign with a Developer ID Application certificate.
3. Enable Hardened Runtime.
4. Notarize the app bundle or DMG.
5. Package the DMG.
6. Include README and privacy documentation.

Example flow:

```bash
./script/build_bundle.sh release
./script/verify_bundle.sh "dist/Codex Update Companion.app"
codesign --force --deep --options runtime --sign "Developer ID Application: <Team>" "dist/Codex Update Companion.app"
./script/verify_bundle.sh "dist/Codex Update Companion.app" --strict-signing
./script/package_dmg.sh
./script/notarize.sh "dist/CodexUpdateCompanion.dmg" "<profile>"
```

## Notice

Unofficial companion app. Not affiliated with OpenAI.

## License

MIT. See `LICENSE`.
