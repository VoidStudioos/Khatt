# Khatt (خط) — Bundle IDs, Signing & Capabilities Guide

This document records the authoritative identifiers, signing settings, entitlements, and Xcode SDK checks needed to archive and upload **Khatt** to App Store Connect.

---

## 1. Bundle Identifiers & Build Configuration

Verified in [project.pbxproj](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt.xcodeproj/project.pbxproj) and [Info.plist](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/Configuration/Info.plist):

| Target | Bundle Identifier | Device Family | Deployment Target | Version / Build |
|---|---|---|---|---|
| `Khatt` (App) | `com.khatt.app` | Universal (`1,2` — iPhone + iPad) | iOS / iPadOS `17.0` | `1.0.0` (`1`) |
| `KhattTests` | `com.khatt.appTests` | Universal (`1,2`) | iOS / iPadOS `17.0` | `1.0.0` (`1`) |
| `KhattUITests` | `com.khatt.appUITests` | Universal (`1,2`) | iOS / iPadOS `17.0` | `1.0.0` (`1`) |

- **Swift Version / Concurrency:** Swift 6 (`SWIFT_STRICT_CONCURRENCY = complete`).
- **Multitasking:** `UIRequiresFullScreen = false`, `UIApplicationSupportsMultipleScenes = true` (supports iPad Split View, Slide Over, Stage Manager, and all orientations).
- **Localizations:** `en` (English, LTR) and `fa` (Persian, RTL) in `CFBundleLocalizations` and [Localizable.xcstrings](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/Resources/Localizable.xcstrings).

> **Note:** Before archiving on your Apple Developer team, verify in Apple Developer Portal (`Certificates, Identifiers & Profiles`) whether `com.khatt.app` is available under your Team ID. If you register a reverse-domain prefix specific to your organization (for example `com.<yourorg>.khatt`), update `PRODUCT_BUNDLE_IDENTIFIER` in `Khatt.xcodeproj` and keep the iCloud container identifier aligned (`iCloud.<new-bundle-id>`).

---

## 2. Entitlements & Capabilities

Configured in [Khatt.entitlements](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/Configuration/Khatt.entitlements):

| Capability | Entitlement Key | Configured Value | Purpose |
|---|---|---|---|
| Sign in with Apple | `com.apple.developer.applesignin` | `["Default"]` | Optional user login to unlock private iCloud sync (Guideline 4.8 / 5.1.1 compliant; guest mode requires no account). |
| iCloud (`CloudKit`) | `com.apple.developer.icloud-services` | `["CloudKit"]` | Syncs user notes, folders, and asset payloads (`CKAsset`) strictly in the user's private database via `CloudSyncManager`. |
| iCloud Container | `com.apple.developer.icloud-container-identifiers` | `["iCloud.com.khatt.app"]` | Dedicated private CloudKit container. |

No unused entitlements, push notification entitlements, background modes, or third-party SDKs are included.

---

## 3. Signing Setup Steps in Xcode (macOS)

1. Open [Khatt.xcodeproj](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt.xcodeproj/project.pbxproj) in Xcode.
2. Select target **Khatt** -> **Signing & Capabilities**.
3. Enable **Automatically manage signing** and select your paid **Apple Developer Program Team**.
4. Confirm the following two capabilities appear without red error badges:
   - **Sign in with Apple**
   - **iCloud** -> check **CloudKit** -> select container `iCloud.com.khatt.app` (create it in the portal if first time).
5. In **App Store Connect** -> **My Apps**, register a new iOS app using:
   - **Platform:** iOS (Universal for iPhone + iPad)
   - **Name:** `Khatt: Notes, Ink & Canvas`
   - **Primary Language:** English (U.S.) — add **Persian (`fa`)** localization or Arabic/system RTL notes as supported
   - **Bundle ID:** `com.khatt.app`
   - **SKU:** `KHATT-IOS-100`
6. Confirm CloudKit schema deployment: before shipping to production users, sign into a development build with an Apple ID on a real device once to auto-provision private record types in the CloudKit Console (`Development`), then click **Deploy Schema Changes -> Production** in CloudKit Console.

---

## 4. Xcode & SDK Submission Check

Before creating the final App Store archive (`Product -> Archive`), verify Apple's current minimum Xcode / iOS SDK requirement on the Apple Developer Upcoming Requirements page:

- **Minimum requirement check:** Run `xcodebuild -version` on your release Mac and confirm it meets or exceeds Apple's active App Store Connect submission cutoff (for example, iOS 18 SDK / Xcode 16+ or current Xcode 26.x release used in CI).
- **CI Reference:** GitHub Actions workflow `.github/workflows/ios-build-test.yml` currently builds and passes Debug, Release, iPad Simulator, `KhattTests` (38 tests), and `KhattUITests` (2 tests) on **Xcode 26.6 (`17F113`)**.
