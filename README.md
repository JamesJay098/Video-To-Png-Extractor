# Video to PNG

A native iPhone and iPad app written in SwiftUI. It extracts a single frame from a video and saves it as a PNG.

## Open it in Xcode

You need a Mac with Xcode 15 or later.

1. Install XcodeGen, which turns `project.yml` into an Xcode project: `brew install xcodegen`.
2. In this folder, run `xcodegen`. It writes `App.xcodeproj`.
3. Open `App.xcodeproj` in Xcode.
4. Select the App target, open Signing & Capabilities, and pick your team.
5. Choose a simulator or your iPhone, and press Run.

## Build an IPA with GitHub Actions

Push to `main` and the workflow in `.github/workflows/ios.yml` builds an unsigned IPA on macOS and uploads it as an artifact named `VideoToPNG-IPA`.

## What is in this folder

- `Sources/`: the app's Swift code.
- `Resources/`: the app icon and the privacy manifest Apple asks for.
- `project.yml`: the project settings XcodeGen reads. The bundle identifier is `com.videotopng.app`; change it there before you publish the app under your own Apple account.
