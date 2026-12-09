# Khatt (خط) — App Store Screenshot Plan

> **Visual Rules:**
> - Show real app UI running on dark/light **Paper** (`#FBFAF7`) and **Ink** (`#0E1013`) themes with populated realistic content (zero placeholder text like `Lorem ipsum` or `Test 123`).
> - Keep all caption overlays free of third-party brand names and platform trademark strings.
> - Capture clean status bars (`9:41`, full battery, Wi-Fi icon) using Xcode Simulator status bar overrides (`xcrun simctl status_bar booted override --time "9:41"`).

---

## 1. Required Canvas Sizes

| Device Slot | Resolution (Portrait) | Resolution (Landscape) | Required Count |
|---|---|---|---|
| **6.9" Display** (iPhone 16 Pro Max / 17 Pro Max) | `1320 x 2868` px (or `1290 x 2796` px) | — | 5 to 6 screenshots |
| **13" Display** (M4 iPad Pro 13-inch) | — | `2752 x 2064` px (or `2064 x 2752` px portrait) | 5 to 6 screenshots |

---

## 2. iPad 13" Landscape Sequence (`2752 x 2064`)

1. **Shot 1 — Unified Library & Workspace Overview (Hero Shot)**
   - **Screen:** `LibraryView` (`NavigationSplitView`) in **Paper** light theme showing nested folders (`Work`, `Study`, `Architecture`), pinned favorites, and cards across Pages, Notebooks, and Boards.
   - **Caption Headline:** `One calm home for all your notes`
   - **Subcaption:** `Organize pages, notebooks, and visual boards in nested folders.`

2. **Shot 2 — Block Editor with Slash Menu**
   - **Screen:** `BlockEditorView` showing a structured project note with headings, checklists (some checked), a table block, and the compact slash-command popover open.
   - **Caption Headline:** `Write clearly, block by block`
   - **Subcaption:** `Headings, checklists, tables, code, and toggles with instant drag reorder.`

3. **Shot 3 — Handwriting Notebook & Templates**
   - **Screen:** `NotebookEditorView` on grid/dot paper template with clean vector ink diagram, handwritten notes, and floating capsule tool palette in **Ink** dark theme.
   - **Caption Headline:** `Low-latency ink on distraction-free paper`
   - **Subcaption:** `Ruled, grid, dot, and blank templates with lasso selection and OCR search.`

4. **Shot 4 — Infinite Canvas Board**
   - **Screen:** `BoardEditorView` showing sticky notes, text cards, freehand sketches, connectors, and the corner mini-map in **Paper** light theme.
   - **Caption Headline:** `Think spatially on an infinite canvas`
   - **Subcaption:** `Connect ideas with sticky notes, cards, images, ink, and smooth zoom.`

5. **Shot 5 — PDF Import & Markup + Instant Search**
   - **Screen:** `NotebookEditorView` displaying an imported multi-page PDF with ink highlights/annotations and search overlay highlighting matched text + handwriting.
   - **Caption Headline:** `Annotate PDFs and search everything`
   - **Subcaption:** `Find typed text and handwritten notes in milliseconds — even offline.`

6. **Shot 6 — Bilingual Persian (RTL) Support & Private Sync**
   - **Screen:** Clean split view demonstrating native Persian (`RTL`) document writing in `Vazirmatn` alongside `AccountSettingsView` showing local-only & optional private cloud sync controls.
   - **Caption Headline:** `Private by default, native English & Persian`
   - **Subcaption:** `Start without an account. Sync privately or export to PDF and Markdown.`

---

## 3. iPhone 6.9" Portrait Sequence (`1320 x 2868`)

1. **Shot 1 — Unified Library (Paper Theme):** `LibraryView` (`NavigationStack`) with top search bar, favorites row, folder grid, and clean bottom `+` menu.
   - **Caption:** `Pages, notebooks, and boards in one place`
2. **Shot 2 — Block Page Editor:** `BlockEditorView` with checklists, formatted text, and floating capsule formatting bar above the keyboard.
   - **Caption:** `Fast block writing built for mobile`
3. **Shot 3 — Quick Ink & Paper Templates (Ink Dark Theme):** `NotebookEditorView` showing crisp ink notes on dark grid paper with collapsible palette.
   - **Caption:** `Sketch and annotate anywhere`
4. **Shot 4 — Infinite Canvas Mini-Workspace:** `BoardEditorView` zoomed cleanly onto connected sticky notes and cards.
   - **Caption:** `Map ideas on an infinite board`
5. **Shot 5 — Global Search & Export Sheet:** Instant search results across blocks + handwriting plus PDF/Markdown/PNG export options.
   - **Caption:** `Instant search & clean exports`
6. **Shot 6 — No-Account Welcome & RTL Support:** `AuthView` highlighting "Continue without account" or Persian RTL writing view.
   - **Caption:** `Private local mode or optional cloud sync`

---

## 4. Capture Tips in Xcode Simulator

```bash
# Override simulator status bar for crisp screenshots
xcrun simctl status_bar booted override --time "9:41" --batteryState charged --batteryLevel 100 --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4
```

Sample documents for screenshots should cover realistic personal workflows (e.g., `"Weekly Reading Log"`, `"Geometry Lecture Notes"`, `"App Architecture Map"`, `"یادداشت‌های روزانه"`) rather than placeholder strings.
