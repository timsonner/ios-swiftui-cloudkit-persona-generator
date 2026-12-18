# Persona Studio

Persona Studio is a local-first SwiftUI app for creating, organizing, and sharing fictional personas. Personas live on your device in an on-disk library, and when you are signed in to iCloud they sync through your private CloudKit database. There is no analytics layer and no third-party SDKs.

## Features

- Library with search, Favorites filter, and sort options
- Rich persona detail with contact links, gallery viewer, ShareLink export, edit, and delete
- Create and edit sheets with inline validation, PhotosPicker, optional camera capture, and optional random portrait download
- CloudKit sync with offline-friendly local storage
- About and Settings with sync controls and privacy copy

## Project layout

- `Package.swift` and `xtool.yml` for builds
- `Sources/PersonaCore/` pure Swift logic (Foundation only)
- `Sources/PersonaGenerator/` SwiftUI app target
- `Tests/PersonaCoreTests/` unit tests
- `Resources/AppIcon.png` and `Sources/PersonaGenerator/Resources/BrandMark.png`
- App Store plumbing at the repo root: `Info.plist`, `PersonaGenerator.entitlements`, `PrivacyInfo.xcprivacy`, `APP_STORE_CHECKLIST.md`

## Build

On a Mac with [xtool](https://github.com/xtool/xtool) and an iOS device (for example Omarchy over USB):

```bash
xtool dev
```

Cross-compile logic locally with SwiftPM:

```bash
swift build
```

## Test

```bash
swift test
```

## iCloud and App Store

See `APP_STORE_CHECKLIST.md` for container setup, CloudKit schema notes, usage strings, privacy manifest placement, and submission reminders.