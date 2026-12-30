# Asset recovery update - 2026-12-27

This update supersedes older unavailable-asset findings below.

| Asset | Current evidence |
|---|---|
| A01 original mascot | Recovered embedded image and soft mask from 01 Splash.pdf, 544 x 452 RGBA; `assets/branding/cow-mascot.png`. Same art in 02/03. Higher-resolution master still desirable. |
| A02 Login mark | Original mascot in a real 72-point rounded blue Flutter widget; no screenshot background. |
| A06 component vectors | Recovered all 25 original vector outlines as transparent `assets/icons/*.svg`; no added runtime dependency and no unrelated screens modified. |
| A07 quick-action SVGs (Phase 3.1) | Four original custom `64 × 64` transparent white vector SVGs under `assets/icons/quick_actions/`: `add_milk.svg` (dairy milk can + drop), `add_animal.svg` (Cow + Buffalo livestock group), `feed_stock.svg` (vanda feed sack + fodder blades), `veterinary_health.svg` (veterinary medical kit + white cross + stethoscope). Rendered via `flutter_svg` (`2.3.4`) inside existing `56 × 56` blue gradient tiles. Original artwork created for this project; visual review in `output/dashboard-icon-review/`. |
| A08 Google mark | Official Android/Web brand download; `assets/branding/google-g.png`. Used with real Flutter button text/interaction. Provenance in `assets/branding/README.md`. |
| Original font | Still missing. All 89 local PDFs use unnamed Type 3 glyphs (`('', 'n/a')`) with no recoverable family/TTF/OTF. Connected Figma MCP account (`umtsufian846@gmail.com`) did not have access to file `yP2ngTs3qiDffVouo1rXKL`. Existing platform font remains explicitly provisional. |
| Password visibility icons | Existing Material eye controls retained; exact designed exports/approval still needed. |

[Exact export checklist](output/auth-review/ASSET_EXPORT_CHECKLIST.md) records source screens/layers, dimensions, formats, transparency and destination paths. [Current report](output/auth-review/REPORT.md) documents remaining visual differences. No full-screen Figma bitmap is used in the application.

---

## Historical asset audit

# Asset and reusable component inventory

Date: 2026-12-26. Audit: **Completed**. Production asset readiness: **Blocked** for missing original exports/font identification. No assets were substituted and no application theme was implemented.

## Supplied material

| Material | Status | Finding |
|---|---|---|
| 66 main screen PDFs | Completed | Received and reviewed in Figma/; 390 × 844 reference frame. |
| 21 supporting-state PDFs | Completed | Received and reviewed; same reference frame. |
| Components.pdf | Completed | Badges, CTA and all five navigation selections. |
| Components · Phase 1.pdf | Completed | Shared controls, rows, icons, images, date selector and feedback states. |
| Editable .fig file / shared inspectable Figma document | Blocked | Not supplied. Auto-layout constraints, named styles, interactions and exact font identity are unavailable. |
| Separate SVG/PNG/WebP production exports | Blocked | Figma folder contains only PDFs; imagery exists inside PDFs, but standalone original assets are absent. |
| Font files and license | Blocked | No TTF/OTF or font specification supplied; PDF text resources use Type 3 glyphs without an identifiable BaseFont family in inspected resources. Do not assume Inter/Roboto from appearance. |
| Existing Flutter assets | Completed | Generated platform launcher icons and iOS launch placeholders only; no declared custom assets/fonts in pubspec.yaml. These do not establish the Figma brand assets. |

## Observed visual tokens

**Completed:** colors below were extracted from PDF drawing operands and cross-checked visually. Role assignments are observed interpretations; named Figma token mapping is **Pending**. Gradients, opacity, image colors and nested graphic resources may include additional colors.

| Proposed token | Observed value | Use |
|---|---|---|
| primary | #2563EB | Buttons, active navigation, selected chips and chart emphasis |
| textPrimary | #14243D | Headings, values and main text |
| textSecondary | #4B5A72 | Subtitles, labels and secondary values |
| background | #F7F9FC | Screen canvas |
| surface | #FFFFFF | Cards, inputs, dialogs and bottom action areas |
| border / skeleton | #E2E8F0 | Borders, dividers and loading placeholders |
| successText | #15803D | Healthy/paid/success text |
| successSurface | #DCFCE7 | Healthy badges and confirmation banners |
| dangerText | #B91C1C | Error/negative text in some resources |
| dangerAction | #DC2626 | Destructive elements; verify specific button fills/opacity in source |
| warningText | #B45309 | Pregnancy/pending/low-stock accents |
| informationSurface | #EAF2FF | Information and icon backgrounds |

Dark navy hero/splash surfaces, lighter blue chart bars, pale red/yellow states and soft shadows are visibly present. Extract exact nested fill/shadow/gradient values from editable design before locking these remaining tokens; do not infer all colors from the limited flat-color frequency scan.

**Pending:** verify text family, weights, line heights and letter spacing using Figma typography styles. Visual hierarchy includes large hero values, bold screen titles, section titles, body text, labels and compact captions. Build centralized TextTheme/ThemeExtensions after identification.

**Completed observation / Pending exact token mapping:** reference frames typically have 24-point side margins, approximately 48-point fields, 52-point primary buttons, rounded cards/inputs, pill chips, 44-point header icon containers and a fixed bottom action area. These are measured/visual reference estimates, not approved universal tokens. Spacing/radii/shadows must be checked against the source per component. Preserve SafeArea, minimum touch targets, text scaling and keyboard access; do not draw the fake 9:41/5G/100% status bar as app content.

## Asset register

| ID | Required asset | Reference | Status / required action |
|---|---|---|---|
| A01 | Cow mascot illustration | 01,02,03 | Blocked: obtain original transparent high-resolution or vector export; PDF contains rendered artwork. |
| A02 | Blue rounded mascot app mark | 03 | Blocked: obtain brand mark/adaptive launcher foreground and background; do not simply crop a screenshot for release icons. |
| A03 | Brown cattle/calf/bull imagery | 12–17,20–30,32, animal rows | Blocked: obtain originals, crop/focal-point guidance and licensing; sample imagery must not impersonate real user animal records. |
| A04 | Black/white cow and buffalo imagery | 12–17,31,33–40 and history rows | Blocked: originals and species labeling need verification; visible image subjects are not reliable animal metadata. |
| A05 | Farm/animal hero banner | 14,22,32 | Blocked: original image export and crop treatment required. |
| A06 | Line icon set | Components · Phase 1.pdf | Blocked production exports; 25 glyphs visible. Obtain matching SVGs or confirmed source icon set/version; do not replace with vaguely similar Material icons. |
| A07 | Blue gradient quick-action tiles | 10,13 | Implemented (Phase 3.1): `56 × 56` blue gradient tiles (`#3B82F6` → `#2563EB`) with 4 custom 3D realistic full-color transparent PNGs (`256 × 256` RGBA) under `assets/icons/quick_actions/`: `add_milk.png`, `add_animal.png`, `feed_stock.png`, `veterinary_health.png` (earlier white vector SVGs also preserved in the same folder). Awaiting user visual approval. |
| A08 | Google sign-in mark/button | Not present in supplied screens | Continue with Google action is implemented in Login; official Google branding asset remains unavailable and was not substituted. Retain app visual identity when the approved mark is supplied. |
| A09 | Empty/error-state icons | S08–S10,S13,S15 and component sheet | Pending vector exports using the same line icon set; no new illustrations necessary. |
| A10 | Chart shapes, tables and progress bars | Dashboard, weight, milk and feed reports | Pending reusable Flutter drawing/widgets; they are data-driven UI, not raster image assets. |
| A11 | Android monochrome notification icon | Not supplied | Blocked release asset; derive approved brand-compatible icon with required Android treatment. |
| A12 | Production user photos/receipts | Add animal photo action and future record attachments | Pending storage product decision; local-only has no cross-device recovery/sync. Do not assume Firebase Storage on Spark. |

The 25 visible icon glyphs are home, milk bottle, payment/card, more/ellipsis, bell, search, filter, plus, left chevron, down chevron, right chevron, sprout, medical cross, cattle head, check, warning triangle, calendar, pencil, banknote, chart, cube/stock, lock, farm/shed, weighing scale and heart. Stroke width, corner treatment and active/inactive colors need original export fidelity.

## Reusable widget register — Pending implementation

| Proposed component | Reference / variants | Required behavior |
|---|---|---|
| AppScaffold / screen header | Most screens; fixed CTA + optional bottom nav | Scroll/keyboard/large-text-safe body; reserve footer space |
| FarmBottomNavigation | Components.pdf | Home, Herd, Milk, Finance, More; selected/idle states and semantics |
| Primary/Secondary/DestructiveButton | Both sheets, forms/dialogs | Loading/disabled/focus states and no duplicate submissions |
| LabeledField / PasswordField / QuantityField | Phase 1 sheet, 03–08,20,37,52 | Normal/error/helper, keyboard types, validation, visible labels |
| SearchField / FilterChip / SegmentedControl | 12,15–18,35–66 | Clear/search debounce, selected state, accessible horizontal overflow |
| StatusBadge / InfoBanner | Components, health/feed screens | Separate status domains, text+color, readable contrast |
| AnimalSummaryRow / AnimalCard | 15,17,21–31 | Original thumbnail crop, fallback approved separately, status/yield |
| MetricCard / HeroSummary / DetailCard | 10,14,35,43,47 | Loading/empty/error/pending values and responsive layouts |
| IconValueRow / TransactionRow | Feed, finance, notifications | Leading icon, two-line labels, trailing amount/status/date |
| DateRangeSelector | S20 and report screens | Farm timezone, inclusive range validation and date presets |
| DataTable / ColumnSelector | 16,19,23,28,42,59,66 | Narrow-width access, chosen columns, units and no clipped values |
| BarChart / LineChart / BreakdownBar | 10,14,23,28,35,40–42,49,63,65 | Real data, zero/one-point cases, labels and accessible descriptions |
| ConfirmationDialog | 34,S01–S03 | Explicit consequence, cancel, safe loading and retained context |
| SuccessSnackbar | S04–S07 | Do not cover critical footer actions; announce accessibly |
| EmptyState / ErrorState / SkeletonRows | S08–S13,S15 | Correct CTA, retry, cache/offline distinction and reduced-motion behavior |
| Timeline / NotificationRow | 11,26,27,29,S21 | Grouping, read/unread, priority and scoped source navigation |

## Source issues and asset handoff

**Pending:** S21's two black update-row backgrounds and the component sheet's overlapping dialog sample need original-source confirmation. Static PDF exports clip longer screen content; PDF text includes some off-frame fields, but it does not specify scrolling constraints. No full dark theme, tablet, landscape, keyboard-open or large-text layouts are supplied.

**Pending handoff:** supply the editable design or inspectable link; original mascot/brand/photos; SVG icon exports; font family/weights/files/license; named color/type/spacing/radius/elevation tokens; crop specifications; and confirmation of the identified anomalies. Preserve originals under a dedicated source folder and later organize approved runtime assets under assets/{branding,icons,images,fonts}. Declare only used assets in pubspec.yaml. Never substitute missing production assets silently.

Audit reference renders and extraction metadata are under `tmp/pdfs/`; they are review aids, not production assets. No PDF or screenshot should become a full-screen bitmap implementation.
