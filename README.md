# Khatt (خط)

[نسخه فارسی (Persian README)](README.fa.md)

A native iOS and iPadOS workspace combining block-based notes, Apple Pencil notebooks, and infinite canvas boards.

## Overview

Khatt unifies structured writing, freehand sketching/PDF annotation, and spatial brainstorming in a single native SwiftUI application so users do not have to switch between separate note, notebook, and whiteboard apps.

## Implemented Features

- **Block-Based Pages**: Modular rich-text blocks (headings, body, to-dos, code, toggles, callouts, tables, inline links) with slash commands (`/`) and drag-and-drop reordering.
- **Apple Pencil Notebooks**: 120Hz ProMotion `PencilKit` ink canvas, PDF import and annotation, paper templates (ruled, grid, dot, blank), and on-device handwriting OCR search via `Vision`.
- **Infinite Canvas Boards**: 2D canvas with spatial bounding-box culling supporting sticky notes, shapes, connectors, images, and live ink.
- **Persistence, Search & Sync**: `SwiftData` metadata store, local file storage, hybrid private CloudKit (`CKAsset`) sync, global search, and PDF/Markdown/PNG export.
- **Localization & Compliance**: Native English and Persian localization with RTL layout mirroring, Sign in with Apple and Guest Mode, in-app account deletion, and `PrivacyInfo.xcprivacy`.
- **Tests & Release Assets**: Unit tests (`KhattTests/`), UI tests (`KhattUITests/`), wireframes (`Wireframes/`), privacy/support docs (`docs/`), and App Store submission materials (`ReleasePackage/`).

## Installation & Build

### Downloading Packaged Releases

Non-developers can download packaged source/release bundles from the [GitHub Releases](https://github.com/VoidStudioos/Khatt/releases) page.

### Building from Source

Requirements:
- Xcode 16.0 or later
- iOS 17.0+ / iPadOS 17.0+
- Swift 6.0

Steps:
1. Clone the repository:
   ```bash
   git clone https://github.com/VoidStudioos/Khatt.git
   cd Khatt
   ```
2. Open `Khatt.xcodeproj` in Xcode.
3. Select your Apple Developer Team under Signing & Capabilities.
4. Choose an iOS/iPadOS 17+ Simulator or connected device and press **Run** (`Cmd+R`).

## Usage

- Create folders and switch between Block Pages, Notebooks, and Infinite Boards from the unified library.
- Type `/` inside a block page to insert structured blocks.
- Import PDFs into a notebook to annotate with Apple Pencil and search handwritten text.
- Use global search to find text across pages, OCR-indexed notebooks, and boards, or export documents to PDF, Markdown, or PNG.

## Contributing

1. Fork the repository and create a feature branch.
2. Run the test suite in Xcode (`KhattTests` and `KhattUITests`) before opening a PR.
3. Submit a pull request describing the change and how it was verified.
