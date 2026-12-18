# App Store checklist

## App identity

- Bundle ID: `com.timsonner.PersonaGenerator`
- Display name: Persona Studio (see `Info.plist`)
- Marketing version: 2.0 (`CFBundleShortVersionString`)
- Build number: 1 (`CFBundleVersion`)
- Suggested category: Productivity (secondary Lifestyle)

## Signing and entitlements

- Entitlements file: `PersonaGenerator.entitlements`
- iCloud container: `iCloud.com.timsonner.PersonaGenerator`
- Enable iCloud capability with CloudKit in the Apple Developer portal and assign the container to the app ID.
- `aps-environment` is set to `development` as a placeholder. The app does not register for push notifications. Switch to `production` before App Store distribution if you keep push entitlement, or remove the key if you do not use push at all.

## CloudKit schema

Deploy the `Persona` record type to the private database. Fields used by the app:

- `title` (String)
- `name` (String)
- `headline` (String)
- `bio` (String)
- `birthdate` (Date/Time, optional)
- `email` (String)
- `phone` (String)
- `website` (String)
- `image` (Asset)
- `images` (Asset List)
- `isFavorite` (Int64 or Bool)
- `modifiedAt` (Date/Time)

Deploy development schema while testing, then deploy to production before release.

## Usage descriptions

`Info.plist` includes camera and photo library usage strings for profile and gallery images. `ITSAppUsesNonExemptEncryption` is `false`.

## Privacy

- Privacy nutrition label: Data Not Collected (`PrivacyInfo.xcprivacy` declares no tracking and no collected data types).
- A copy of `PrivacyInfo.xcprivacy` is included in `Sources/PersonaGenerator/Resources/` for SwiftPM bundling. Confirm it appears at the app bundle root after `xtool` packaging; copy to the bundle root manually if your toolchain requires it.

## Assets and screenshots

- App icon: `Resources/AppIcon.png` (1024 by 1024, opaque)
- In-app brand mark: `Sources/PersonaGenerator/Resources/BrandMark.png`
- Capture screenshots from the library, detail, editor, empty state, and About sheet on a 6.7 inch iPhone and iPad if you support tablet layouts.

## Submission

Signing, archive, upload, and TestFlight are performed on Tim's machine. This repository supplies metadata, entitlements, and the privacy manifest only.