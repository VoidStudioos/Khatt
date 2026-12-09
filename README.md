# Khatt (خط)

> **A native iOS & iPadOS workspace combining block-based notes, Apple Pencil notebooks, and infinite canvas boards.**

[![Swift](https://img.shields.io/badge/Swift-6.0-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B%20%7C%20iPadOS%2017%2B-blue.svg)](https://apple.com)
[![License](https://img.shields.io/badge/License-Proprietary-red.svg)](#)

---

## ✦ Overview

**Khatt (خط)** is a unified personal knowledge and creation environment built exclusively with Apple's native frameworks:

1. **Notion-Style Block Pages**: Modular rich-text blocks (headings, body, to-dos, code, toggles, callouts, tables, inline links) with slash commands (`/`) and drag-and-drop reordering.
2. **GoodNotes-Style Notebooks**: 120Hz ProMotion Apple Pencil ink canvas, PDF import & annotation, paper templates (ruled, grid, dot, blank), and on-device handwriting OCR search via the Vision framework.
3. **Freeform-Style Infinite Boards**: Boundless 2D canvas with spatial culling supporting sticky notes, shapes, connectors, images, and live ink.

---

## ✦ Core Technical Architecture

- **Language & Runtime**: Swift 6 (Strict Concurrency `complete`), SwiftUI, iOS & iPadOS 17+ Universal.
- **Persistence & Sync**: SwiftData decoupled metadata engine + local file-store with on-demand CloudKit `CKAsset` synchronization.
- **Ink & Vision Engine**: Low-latency `PencilKit` with background `Vision` handwriting tokenization into an indexed search catalog (<100ms query time).
- **Infinite Viewport Engine**: 2D Spatial Bounding-Box Culler maintaining 60 FPS across 500+ canvas objects.
- **App Store & Compliance Guards**:
  - Full compliance with App Store Review Guidelines (5.1.1, 4.8, 5.1.1(v) in-app account deletion, 2.1 iPad Split View/Slide Over).
  - Clean `PrivacyInfo.xcprivacy` declaring required-reason APIs (`UserDefaults`, `FileTimestamp`, `DiskSpace`) with zero user tracking.
  - Native bilingual localization: English and Persian with dynamic RTL layout mirroring.

---

## ✦ Milestone Roadmap

- [x] **Milestone 1**: Project Skeleton, Auth & App Store Foundations (Sign in with Apple, Guest Mode, Typography Engine, Privacy Manifest).
- [x] **Milestone 2**: SwiftData Schema & Unified Library (Hierarchical folders, multi-type document store, lazy pagination).
- [x] **Milestone 3**: Block Editor Engine (8 core block types, slash command menu, stable-identity diffing).
- [x] **Milestone 4**: PencilKit Notebook & PDF Annotation Engine (120Hz canvas, templates, background OCR).
- [x] **Milestone 5**: Freeform-Style Infinite Canvas Board (Spatial hash culling, connectors, sticky notes).
- [x] **Milestone 6**: Global Search, Export & Hybrid CloudKit Sync (PDF/Markdown/PNG export, private database sync).
- [x] **Milestone 7**: App Store Release Package (Assets, localized screenshots, compliance audit & pre-submission check).

See [ReleasePackage/](ReleasePackage/) for Signing, App Store Listing, Screenshot Plan, App Review Notes, and Pre-Submission Audit, plus [docs/](docs/) for the Privacy Policy and Support pages.

---

## ✦ Requirements & Build

- **Xcode**: 16.0 or later
- **Target OS**: iOS 17.0+ / iPadOS 17.0+
- **Signing**: Configured for automatic signing with your Apple Developer Team.
