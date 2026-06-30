# Space Zoo

An interactive iOS storybook app — swipe through illustrated pages with narration, sound effects, and animated layers.

Originally built in 2012–2013 on the CodeStore storybook template, Space Zoo is a landscape-only iPhone experience with 57 story pages.

## Requirements

- macOS with **Xcode 15+** (tested on Xcode 26)
- iOS **26.0+** device or simulator
- Apple Developer account for device deployment (automatic signing is configured)

## Getting started

1. Clone the repository:

   ```bash
   git clone https://github.com/dmoniker/space-zoo.git
   cd space-zoo
   ```

2. Open the project in Xcode:

   ```bash
   open StoryAppiPhone.xcodeproj
   ```

3. Select the **StoryAppiPhone** scheme and an iPhone simulator or connected device.

4. Build and run (`⌘R`).

### Command-line build

```bash
xcodebuild -project StoryAppiPhone.xcodeproj \
  -scheme StoryAppiPhone \
  -destination 'generic/platform=iOS' \
  build
```

## Project structure

| Path | Description |
|------|-------------|
| `StoryApp/` | Application source, story assets, and UI |
| `StoryApp/Pages/` | Page images, animation layers, and audio |
| `StoryApp/App Images/` | UI chrome (buttons, menu, textures) |
| `StoryApp/Assets.xcassets/` | App icon asset catalog |
| `StoryAppiPhone.xcodeproj/` | Xcode project |

## App details

- **Bundle ID:** `com.funkylittlebirds.spacezoo`
- **Version:** 2.0 (build 7)
- **Orientation:** Landscape only
- **Audio:** Narration, page tap sounds, and optional chime via AVFoundation

User preferences (sound, narration, chime, last page) are persisted with `NSUserDefaults`.

## Modernization notes

This project has been updated for current Xcode and iOS toolchains:

- iOS 26 minimum deployment target with automatic code signing
- ARC (Automatic Reference Counting) enabled
- Single 1024×1024 universal app icon in the asset catalog
- Export compliance declaration (`ITSAppUsesNonExemptEncryption`) in Info.plist
- Privacy manifest for App Store compliance (`PrivacyInfo.xcprivacy`)
- Shared Xcode scheme for reproducible builds
- Aspect-fill stage layout for consistent page framing on modern iPhone sizes

### App Store

Version 2.0 (build 7) was submitted to App Store review in June 2026.

## License

Copyright © Funky Little Birds. All rights reserved.
