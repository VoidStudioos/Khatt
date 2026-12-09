# Khatt (خط) — TestFlight Checklist, Instruments Plan & Pre-Submission Rejection Audit

---

## 1. Latest Automated Build & Test Verification (CI)

Verified on **Xcode 26.6 (`17F113`)** (`macos-latest`, GitHub Actions run `#48162732147`, commit `dc927f3`):

- [x] `Clean Build for iOS Simulator (Debug)` — `BUILD SUCCEEDED` (0 errors, 0 Swift compiler warnings in `Khatt`)
- [x] `Build for iOS Simulator (Release)` — `BUILD SUCCEEDED`
- [x] `Verify Build for iPad Simulator` — `BUILD SUCCEEDED`
- [x] `KhattTests.xctest` — `38 tests executed, 0 failures`
- [x] `KhattUITests.xctest` — `2 tests executed, 0 failures` (`XCTApplicationLaunchMetric` avg `3.175s` on CI VM; `XCTOSSignpostMetric.scrollingAndDecelerationMetric` avg `0.811s`)

> **Remaining Mac / Hardware Verification Required Before Public App Store Release:**
> CI VMs measure virtualization speed, not physical Silicon hardware. Run Xcode **Instruments** (`Time Profiler`, `Allocations`, `Hangs`, `SwiftUI`) on a physical **iPhone** and **iPad** in **Release** mode to confirm `< 1s` real-device cold launch, zero memory leaks while flipping 50+ PencilKit pages, and 60fps+ pan/zoom on 500+ board nodes.

---

## 2. TestFlight Beta Checklist

1. **Archive & Upload:**
   - Open `Khatt.xcodeproj` on Mac with paid Apple Developer team signing configured.
   - Select **Any iOS Device (arm64)** -> **Product -> Archive** -> **Distribute App -> App Store Connect**.
2. **TestFlight Setup:**
   - Fill out **Test Details / What to Test** (focus on Guest Mode, Block Editor, PencilKit + PDF markup, Infinite Board, Search, Export, and Persian RTL).
   - Confirm **Export Compliance** in App Store Connect (`ITSAppUsesNonExemptEncryption`: uses only standard iOS HTTPS/Apple CloudKit OS encryption).
3. **Real-Device Matrix (iPhone + iPad):**
   - [ ] Cold launch -> first interactive frame under `1s` on physical device (Release build).
   - [ ] First launch -> tap **Continue without account** -> create Page, Notebook, Board within 10 seconds.
   - [ ] Block Editor: type across 1,000+ blocks, open `/` slash menu, drag-reorder blocks, undo/redo, verify smooth typing.
   - [ ] Notebook: test Apple Pencil / touch ink across Ruled, Grid, Dot, Blank templates; import a real multi-page PDF, annotate, save, reopen, verify ink persists and Vision OCR indexes handwritten text.
   - [ ] Board: pan/zoom with 500+ nodes, test mini-map jump, connectors, sticky notes, image insertion (Photos & Camera permission prompts appear *only* on action).
   - [ ] Search & Export: search English & Persian text + handwritten ink; export PDF, Markdown, and PNG via share sheet.
   - [ ] iPad Multitasking: Split View (1/3, 1/2, 2/3), Slide Over, portrait & landscape rotation without clipped toolbars.
   - [ ] Accessibility & Localization: Dynamic Type (`AX3`–`AX5`), Ink dark mode & Paper light mode, VoiceOver navigation, Persian (`fa`) RTL layout.
   - [ ] Account Lifecycle: Sign in with Apple (including *Hide My Email*), verify iCloud sync across 2 devices -> Sign Out -> Sign Back In -> Delete Account (verify local + private CloudKit data wiped and returns cleanly to Welcome screen).

---

## 3. Final Pre-Submission Rejection-Risk Audit

| Guideline | Requirement | Khatt Verification Status | Reference |
|---|---|---|---|
| **2.1 App Completeness** | No crashes, no placeholders, works on iPhone + iPad | **PASS** — Real native Block, Notebook/PDF, Board, Search, Export, Sync engines; 0 crashes across 40 CI unit/UI tests; real-device Instruments profiling pending hardware run | [KhattApp.swift](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/KhattApp.swift) |
| **3.1 Payments / IAP** | No external payment links | **PASS** — App is 100% free with zero payment links or external checkout flows | — |
| **4.2 Minimum Functionality** | Native iOS/iPadOS experience, not web wrapper | **PASS** — 100% Swift 6 / SwiftUI / SwiftData / PencilKit / PDFKit / Vision / SQLite3 FTS5 | [Package & Sources](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt) |
| **4.8 Login Services** | Sign in with Apple if third-party auth exists | **PASS** — Uses Sign in with Apple exclusively; no third-party auth SDKs | [AuthManager.swift](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/Core/Auth/AuthManager.swift) |
| **5.1.1 Data Collection & Permissions** | Core features usable without forced account; clear permission strings | **PASS** — "Continue without account" unlocks full offline app; `NSCameraUsageDescription` & `NSPhotoLibraryUsageDescription` set in `Info.plist` | [Info.plist](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/Configuration/Info.plist) |
| **5.1.1(v) Account Deletion** | In-app account deletion purging account data | **PASS** — In-app **Delete Account** button clears Keychain, wipes local DB/assets/search index, and calls `CloudSyncManager.purgePrivateRecords()` | [AccountSettingsView.swift](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/Features/Settings/AccountSettingsView.swift) |
| **5.1.2 / 5.1.3 App Privacy & Manifest** | Accurate `PrivacyInfo.xcprivacy`, no unauthorized tracking, live Privacy Policy URL | **PASS** — `PrivacyInfo.xcprivacy` declares `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, and required-reason codes `CA92.1` (UserDefaults), `C617.1` (FileTimestamp), `E174.1` (DiskSpace); zero third-party SDKs; Privacy Policy HTML ready in `docs/privacy.html` | [PrivacyInfo.xcprivacy](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/Configuration/PrivacyInfo.xcprivacy) |
| **Trademarks & Naming** | No competitor names or Apple trademarks in listing/keywords/captions | **PASS** — Verified clean across `AppStoreListing.md` and `ScreenshotPlan.md` | [AppStoreListing.md](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/ReleasePackage/AppStoreListing.md) |
| **iPad Support** | All orientations + Split View / Slide Over | **PASS** — `UIRequiresFullScreen = false`, `UIApplicationSupportsMultipleScenes = true`, adaptive `NavigationSplitView` vs iPhone `NavigationStack` | [Info.plist](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/App/Configuration/Info.plist) |
| **Localization & Accessibility** | English + Persian RTL, Dynamic Type, VoiceOver, Dark/Light | **PASS** — `en` + `fa` in `Localizable.xcstrings`, Paper/Ink themes, Dynamic Type font scaling | [Localizable.xcstrings](file:///c:/Users/Administrator/Desktop/AG/Project-Note-Kad-rafe/Khatt/Resources/Localizable.xcstrings) |
