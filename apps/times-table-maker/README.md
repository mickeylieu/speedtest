# Times Table Maker (iOS)

A native iOS wrapper around the Times Table Maker web app. Kids get randomised
times-table grids; parents get an A4-landscape PDF with four worksheets per page and
dashed cutting guides, straight to AirPrint or the share sheet.

Everything is bundled. The app makes **no network requests at all**, so it works in
airplane mode and has nothing to declare beyond "Data Not Collected".

## Opening it

```
open apps/times-table-maker/TimesTableMaker.xcodeproj
```

Requires Xcode 14 or newer. Targets iOS 16+, iPhone and iPad, portrait and landscape.

## Running on a device

1. Select the **TimesTableMaker** target → **Signing & Capabilities**.
2. Set **Team** to your Apple developer team.
3. Change **Bundle Identifier** from the placeholder `com.PLACEHOLDER.timestablemaker`
   to something you own, e.g. `com.yourname.timestablemaker`.
4. Pick your device and hit Run.

Signing is set to Automatic and `DEVELOPMENT_TEAM` is deliberately empty, so the project
builds for the simulator as-is and only needs step 2 for a real device.

## How it works

`TimesTableMaker/Web/index.html` is the app — the same web app, with local assets and a
native hand-off for the PDF. The Swift side is a thin shell:

| File | Role |
|---|---|
| `WebView.swift` | `WKWebView` over `Web/index.html`; installs the bridge and blocks non-`file:` navigation |
| `PDFBridge.swift` | reassembles the PDF the page streams over, writes it to a temp file |
| `PDFPresenter.swift` | AirPrint via `UIPrintInteractionController`, sharing via `UIActivityViewController` |
| `ContentView.swift` / `TimesTableMakerApp.swift` | SwiftUI shell |

### The PDF bridge

`pdf.save()` is a browser download and WKWebView has nowhere to download to, so the page
posts the finished document to the native side instead. A full set is a megabyte or so of
base64, so it goes over in 256 KB slices rather than one string:

```js
{ action: 'begin', intent: 'print' | 'export', name: 'times-tables-worksheets.pdf' }
{ action: 'chunk', data: '…' }   // × n
{ action: 'end' }
{ action: 'error', message: '…' }
```

`PDFBridge` joins the slices, base64-decodes them, and writes
`times-tables-worksheets.pdf` into the temp directory, replacing the previous run.
Then, depending on the intent:

- **`print`** — the 🖨️ Print them button — goes straight to the AirPrint preview.
- **`export`** — the 📄 Make PDF button — offers **Print** and **Share or Save**
  (Files, AirDrop, Mail, anything else installed).

`window.print()` is overridden at document start in `WebView.swift` and routed to the
same place. That is deliberate: printing the web view directly would ignore
`@page { size: A4 landscape }` and lose the four-up layout, so AirPrint gets the real
jsPDF document instead.

### Editing the web app

Edit `TimesTableMaker/Web/index.html` and rebuild — `Web/` is a folder reference, so
anything you add inside it is bundled automatically without touching the project file.
The page still runs standalone in a desktop browser: when the native bridge is absent it
falls back to `pdf.save()`, which makes it easy to iterate before testing on a device.

Two things to leave alone unless you mean it:

- the PDF geometry in `buildPdf()` — A4 landscape, four 138.5 × 95 mm quadrants at a 5 mm
  margin, with the dashed cross between them;
- `compress: true` on the `jsPDF` constructor. Without it the images are stored raw and
  16 sheets come to about **103 MB** instead of **1 MB**. It is lossless; the pixels are
  identical either way.

## App Store Connect

| Field | Value |
|---|---|
| Category | **Education** (suggested secondary: Utilities) |
| Age rating | **4+** — answer "None" to every content question |
| Privacy | **Data Not Collected** — no analytics, no third-party SDKs, no requests |
| Encryption | already answered — `ITSAppUsesNonExemptEncryption` is `false` in `Info.plist` |
| Copyright / support URL | yours to fill in |

The privacy answer is genuinely "no data" — worth stating plainly in the description,
since parents and schools care. Nothing leaves the device; the generated PDF only goes
where the user sends it from the share sheet.

You will also need screenshots (6.7" iPhone and 12.9" iPad), a description, and keywords.
The 1024×1024 marketing icon is `TimesTableMaker/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`
— it is RGB with no alpha channel, which App Store validation requires.

## Third-party assets

All bundled, all unmodified, none fetched at runtime.

| Asset | Version | Licence |
|---|---|---|
| [html2canvas](https://html2canvas.hertzen.com) | 1.4.1 | MIT — `Web/vendor/LICENSES.md` |
| [jsPDF](https://github.com/parallax/jsPDF) | 2.5.1 | MIT — `Web/vendor/LICENSES.md` |
| Fredoka, Nunito | Google Fonts, latin + latin-ext | SIL OFL 1.1 — `Web/fonts/OFL.txt` |

## State of the code

The project was authored on Linux, so **it has not been compiled and the Swift has not
been type-checked** — that needs a Mac with Xcode, and the AirPrint and share sheets need
a real device to exercise.

What has been verified, by driving the bundled page in headless Chromium with the network
switched off and the native bridge stubbed:

- the page loads over `file://` with zero network requests and no JS errors;
- both libraries and both fonts resolve from the bundle;
- sheet count, both shuffle toggles, the answers toggle, per-sheet jokes and the tab strip
  all still work;
- 16 sheets produce a **4-page** PDF, every page **A4 landscape** (841.89 × 595.28 pt),
  each carrying **four 138.5 × 95 mm worksheets** and the dashed cut cross;
- the payload arrives over the chunked bridge intact, and `window.print()` produces the
  same document with `intent: "print"`.
