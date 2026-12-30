# Current screen implementation update - 2026-12-27 (Phase 2 Checkpoint 2)

This update supersedes older implementation statuses below; the original inventory of 89 PDF references is retained.

| Screen | Current state |
|---|---|
| 01 Splash | Original mascot, exact PDF colors (`#14243D`, `#B6C5DE`), responsive positioning, loading/error states (including farm-lookup fail-closed recovery with Try again + Sign out), and Android launch styling. Clean Pixel 7 captures (`device-splash-flutter.png`, `device-splash.png`) verified. |
| 02 Welcome Onboarding | Original mascot, three source dots, centered copy, and full-width white bottom footer extending cleanly into bottom safe area. Clean Pixel 7 capture (`device-welcome.png`) and side-by-side comparison verified. |
| 03 Login | Centered brand/header, muted input placeholders (`#94A3B8`), email/password adaptation, official Google branding, and live links to `/register` and `/forgot-password`. Both Email/Password and Google Sign-In user-confirmed successful on Pixel 7. Clean Pixel 7 capture (`device-login.png`) verified. |
| 04 Registration | Implemented at `/register` (`register_screen.dart`) following `04 Registration.pdf` adapted to required email (no SMS), live password-mismatch validation, policy pill, and full-width white footer CTA. Automatically routes new accounts to `/verify-email`. |
| 05 Forgot Password | Implemented at `/forgot-password` (`forgot_password_screen.dart`) following `05 Forgot Password.pdf` adapted to email reset link, neutral confirmation notice, email-app launch, and link to Reset Password guidance. |
| 06 OTP Verification adaptation | Implemented at `/verify-email` (`email_verification_screen.dart`) with email-link verification, 60s cooldown, email-app launch/fallback, resume/manual refresh, full-width white footer CTA, and sign-out. |
| 07 Reset Password | Implemented at `/reset-password` (`reset_password_screen.dart`) following `07 Reset Password.pdf`: supports validated `oobCode` `confirmPasswordReset` as well as Firebase-hosted reset link guidance without simulating insecure local resets. |
| 08 Farm Setup | Implemented at `/farms/setup` (`farm_setup_screen.dart`) following `08 Farm Setup.pdf` with **approved deviation**: farm-level `Animals you keep` (`Cows`/`Buffaloes`/`Both`) removed so farms are not restricted by species. Retains `Farm name`, `Owner name`, `City / District`, `Animals (optional)` estimate, `Milk unit`, `Currency`, `Create farm` footer CTA, and `Sign out`. Side-by-side comparison in `output/auth-review/comparison-farm-setup-preview.png`. Multi-species (`Cow`, `Buffalo`, `Goat`, `Sheep`, `Camel`, `Other`) moves to Phase 5 `20 Add Animal`. |
| 10 Main Dashboard | Implemented at `/dashboard` (`main_dashboard_screen.dart`) faithful to `10 Main Dashboard.pdf`: active farm header, dark-navy milk hero & 7-day chart, 3-column summary tiles (`Total animals`, `Lactating`, `Healthy`), `Income / Expenses` summary, 4 blue gradient quick-action tiles with Phase 3.1 custom `64 × 64` livestock vector SVGs (`assets/icons/quick_actions/`), `Alerts and upcoming`, `Recent activity`, pull-to-refresh, loading/error states, and honest zero/empty states for new farms (never substitutes `estimatedAnimalCount` as registered count). Visual reviews in `output/auth-review/comparison-dashboard-preview.png` and `output/dashboard-icon-review/`. |
| S19 More Menu & 5-Tab Shell | Implemented persistent 5-tab bottom navigation (`Home`, `Herd`, `Milk`, `Finance`, `More` via `app_navigation_shell.dart`), `MoreMenuScreen` (`more_menu_screen.dart` with Sign out), and future module placeholder shells (`module_placeholder_screen.dart`). |
| Dashboard placeholder | Replaced by `MainDashboardScreen` in Phase 3. |

All other screens remain outside this authorized checkpoint. See [review report](output/auth-review/REPORT.md) and [visual comparisons](output/auth-review/index.html).

---

## Original inventory and historical checkpoint notes

# Screen inventory

Date: 2026-12-26 (checkpoint 1 status updated 2026-12-27). Inventory and source review: **Completed**. Screens 01–03 have initial implementations; remaining screens await their approved checkpoint. Source: the supplied `Figma/` folder, 89 single-page PDFs. All pages were text-inspected and visually reviewed in rendered contact sheets; both component sheets were additionally inspected at full size. Static exports cannot establish prototype interactions or hidden scroll states.

Verified totals: **66 main application screens + 21 supporting states + 2 component sheets = 89 files/pages**. The 87 screen/state pages are 390 × 844 PDF points; component sheets are 480 × 664 and 1100 × 1428. These are reference frames, not fixed Flutter device dimensions.

## Main screens

Review is **Completed** for all rows. Implementation state is called out in each row; screens 01–03 have Phase 2 checkpoint 1 implementations, while remaining entries are **Pending**. The source filename is the ID plus title below, followed by `.pdf`. Phase numbers refer to DEVELOPMENT_PLAN.md. Route names are proposed implementation groupings, not Figma metadata.

| ID | Exact title | Phase / feature | Observed content and implementation note |
|---|---|---|---|
| 01 | Splash | 1 / startup | Navy background, cow mascot, product title; route from startup/session state, not an arbitrary timer. Implemented in Phase 2 checkpoint 1; standalone mascot artwork remains unavailable and Pixel visual review is pending. |
| 02 | Welcome Onboarding | 2 / auth | Large mascot, pagination dots, get started/existing-account actions. Implemented in Phase 2 checkpoint 1; standalone mascot artwork remains unavailable and Pixel visual review is pending. Only one onboarding frame supplied; additional slides require content/design. |
| 03 | Login | 2 / auth | Email/password adaptation, validation, password visibility, loading/error states and Continue with Google are implemented in Phase 2 checkpoint 1. Pixel visual review and live sign-in testing are pending. |
| 04 | Registration | 2 / auth | Name, mobile, optional email, password/confirmation; make email required, remove SMS dependency; mismatch validation already designed. |
| 05 | Forgot Password | 2 / auth | Mobile/code request; adapt to reset email and neutral email-sent confirmation. |
| 06 | OTP Verification | 2 / auth | Six-digit mobile code and resend timer; replace with email-verification status, resend and refresh controls. |
| 07 | Reset Password | 2 / auth | New password/confirmation and policy helper; Firebase hosted reset proposed initially, custom in-app action handler requires approval. |
| 08 | Farm Setup | 3 / farms | Farm/owner/city, species, animal count, milk unit, currency. Entered count is onboarding metadata, not fabricated animal records. |
| 09 | Farm Selection | 3 / farms | Farm cards, active selection, milk totals and add-farm action; membership-backed navigation. |
| 10 | Main Dashboard | 4 / dashboard | Milk hero/chart, herd/health/lactation metrics, finance summary, quick actions, alerts and five tabs. |
| 11 | Notifications | 4,12 / notifications | Priority groups, unread/urgent filters, mark-all-read; read state per user/farm. |
| 12 | Global Search | 4 / search | Animals/feed/records tabs, tag match rows; bounded search and scoped results. |
| 13 | Quick Actions | 4 / navigation | Six action cards: milk, animal, feeding, feed purchase, weight and milk sale. |
| 14 | Farm Overview | 3,4 / farms | Farm photo, counts, breakdowns and farm details; edit icon exists but edit-farm destination not supplied. |
| 15 | Herd Overview | 5 / animals | Search, species/status chips, thumbnail rows, yield and status; bottom navigation. |
| 16 | Animal List View | 5 / animals | Table, list/cards switch and column selector. Responsive table behavior needs definition. |
| 17 | Animal Card View | 5 / animals | Two-column photo cards and list/cards switch. Adapt column count to available width. |
| 18 | Search and Filters | 5 / animals | Species/type/health/lactation/age, yield/weight ranges, breed and sort; scrollable filter form. |
| 19 | Select Columns | 5 / animals | Checkbox list for visible table columns; scope saved preference to user/farm. |
| 20 | Add Animal | 5 / animals | Photo, type/tag/name/breed/gender/birth/weight/lactation; duplicate-tag error provided. |
| 21 | Edit Animal | 5 / animals | Animal summary, editable identity/lactation fields and save. |
| 22 | Animal Profile | 5 / animals | Photo hero, metrics, Overview/Health/Breeding/Records tabs, weight chart and activity. |
| 23 | Animal Milk History | 5,6 / milk | Animal summary, period chips, yield chart and morning/evening table. |
| 24 | Animal Feeding History | 5,7 / feed | Daily/per-litre costs and ingredient rows. |
| 25 | Animal Financial History | 5,8 / finance | Purchase/feed cost summary and transaction history; not a complete finance module. |
| 26 | Animal Reproduction History | 5,9 / reproduction | Cycle summary and breeding timeline; event entry/edit flows absent. |
| 27 | Animal Health History | 5,10 / health | Current status and treatment/vaccine history; detailed treatment entry absent. |
| 28 | Animal Weight History | 5,11 / weight | Date range, line chart, weight/delta table and add action. |
| 29 | Animal Activity Timeline | 5 / animals | Activity category chips and grouped timeline. |
| 30 | Add Weight Record | 5,11 / weight | Weight/date/method/note and previous-record helper. |
| 31 | Change Health Status | 5,10 / health | Healthy/Sick/Under treatment/Recovering, reason/date and preserved history. |
| 32 | Purchase Details | 5,8 / animals | Photo, seller/market, price/transport/total, age and payment; purchase-entry form absent. |
| 33 | Sell Animal | 5,8 / animals | Price, buyer, phone, date/payment and gain preview. |
| 34 | Animal Sale Confirmation | 5 / animals | Modal over sale summary; remove from active herd while preserving history. |
| 35 | Milk Production Overview | 6 / milk | Milk total/session/lactating hero, chart, inventory/sales links and add action. |
| 36 | Daily Milk Records | 6 / milk | Date chips and per-animal morning/evening totals. |
| 37 | Add Milk Record | 6 / milk | Animal, session, quantity/date/time, optional fat and note. |
| 38 | Edit Milk Record | 6 / milk | Negative-quantity error, save and delete; posted inventory implications require reversal policy. |
| 39 | Morning and Evening Milking | 6 / milk | Session switch, completion totals, missing-animal warning and next entry. |
| 40 | Individual Animal Yield | 6 / milk | Period filters, producer ranking and attention section. |
| 41 | Milk Analytics | 6 / milk | Week/month/year, totals, species breakdown and insights. |
| 42 | Milk Reports | 6,13 / reports | Date range, daily/weekly/monthly summary, daily table and PDF export. |
| 43 | Milk Inventory | 6 / milk | Stock hero, production/sales/calf-use movement, freshness banner; calf-use entry flow absent. |
| 44 | Milk Sales Overview | 6 / milk | Volume/value summary, period chips, paid/pending sale rows. |
| 45 | Add Milk Sale | 6 / milk | Customer, quantity/rate/total/date, Paid/Pending/Partial; partial-payment amount state absent. |
| 46 | Milk Sale Details | 6 / milk | Amount, details, edit icon and mark-as-paid; correction/payment history needs extension. |
| 47 | Feed Dashboard | 7 / feed | Stock/cost hero, low-stock banner, purchase/feeding actions and sections. |
| 48 | Feed Inventory | 7 / feed | Search/categories, quantities/costs/status, add item and purchase stock. |
| 49 | Feed Stock Details | 7 / feed | Stock/threshold/value/days-left, consumption chart, last purchase and stock actions. |
| 50 | Add Feed Item | 7 / feed | Name/category/unit, opening quantity/cost and threshold. Opening stock needs a movement. |
| 51 | Edit Feed Item | 7 / feed | Metadata/threshold/supplier; explicitly says stock/cost change through purchases/adjustments. |
| 52 | Purchase Feed Stock | 7 / feed | Item/quantity/total cost, calculated unit cost, supplier/date and new-stock preview. |
| 53 | Feed Purchase History | 7 / feed | Period/item filters and purchase rows. |
| 54 | Low Stock Alerts | 7 / feed | Threshold progress, days left, purchase action and above-threshold items. |
| 55 | Stock Adjustment | 7 / feed | Add/remove, quantity/reason/date/note and stock/value preview. |
| 56 | Feed Ration List | 7 / feed | Ration groups, ingredient counts, daily per-animal cost and create action. |
| 57 | Create Feed Ration | 7 / feed | Ration/group, ingredient rows and calculated daily cost; ingredient picker state absent. |
| 58 | Edit Feed Ration | 7 / feed | Ingredient quantities, cost, save/delete; version snapshots preserve past feeding history. |
| 59 | Ration Details | 7 / feed | Per-animal/group cost, ingredients, assigned animals and record-feeding action. |
| 60 | Feeding Sessions | 7 / feed | Date filters, morning/evening sessions, Done/Pending states and add action. |
| 61 | Record Feeding Session | 7 / feed | Stock-use warning, session/ration/count/portion/time, quantities/cost and save. |
| 62 | Feeding Session Details | 7 / feed | Ingredient deductions, per-animal cost, author, stock confirmation and edit icon. |
| 63 | Feed Consumption History | 7 / feed | Date range, feed filters, usage chart and cost table. |
| 64 | Animal Feed Consumption | 7 / feed | Daily/per-litre cost, example calculation and ingredient table. |
| 65 | Feed Cost Analytics | 7 / feed | Date range, total/average, feed-type costs and per-animal breakdown. |
| 66 | Feed Inventory Reports | 7,13 / reports | Stock/Purchases/Usage tabs, quantity/value table, PDF and CSV export. |

## Supporting UI states

For every row: review **Completed**, implementation **Pending**. Source filename is ID plus exact title and `.pdf`. Some S-series files are full destination screens, not merely overlays; retain their supplied classification while routing them appropriately.

| ID | Exact title | Parent / phase | Observed behavior |
|---|---|---|---|
| S01 | Delete Milk Record Dialog | 38 / 6 | Destructive confirmation and keep-record action; must respect posted stock constraints. |
| S02 | Delete Ration Dialog | 58 / 7 | Delete/cancel; historical feeding sessions remain. |
| S03 | Confirm Health Status Dialog | 31 / 10 | Confirm transition while preserving prior entries. |
| S04 | Milk Record Saved | 36 / 6 | Navy success snackbar. |
| S05 | Sale Saved | 44 / 6 | Sale success snackbar. |
| S06 | Purchase Saved | 48 / 7 | Feed purchase success snackbar; example stock value remains stale. |
| S07 | Animal Sold | 15 / 5 | Sold animal removed from list, snackbar; example herd total remains stale. |
| S08 | Empty Milk Records | 36 / 6 | Empty illustration/icon, explanation, add action. |
| S09 | Empty Search Results | 12 / 4 | No-result icon and retry-search guidance. |
| S10 | Empty Feed Inventory | 48 / 7 | Empty illustration/text; stock value and purchase CTA need semantic correction. |
| S11 | Loading Herd | 16 / 5 | Six skeleton rows and persistent navigation. |
| S12 | Loading Feed | 47 / 7 | Skeleton rows and persistent navigation. |
| S13 | Connection Error | 36 / 6 | Error icon, explanation and retry. Reuse style across modules. |
| S14 | Recent Searches | 12 / 4 | Recent query chips and recently viewed animals. |
| S15 | No Filter Matches | 18 / 5 | Filter-empty result and change-filter action. |
| S16 | Health Breakdown | 10 / 4,10 | Healthy/sick summary and affected-animal rows. |
| S17 | Lactating Animals | 10 / 4,6 | Per-animal yield drilldown. |
| S18 | Month Summary | 10 / 4,8 | Income/expenses/balance; explicitly defers full finance screens. |
| S19 | More Menu | bottom navigation / 4 | Feed, farm overview, notifications, quick actions and farm switching. |
| S20 | Date Range | charts/reports / 6,7,13 | Preset/custom date range, from/to and apply. |
| S21 | All Notifications Read | 11 / 12 | Unread styling removed; two update rows render black and need source clarification. |

## Reusable component sheets

| File | Review | Implementation | Contents |
|---|---|---|---|
| Components.pdf | Completed | Pending | Healthy/Sick/Pregnant badges, primary add-record CTA, five active-state bottom-navigation variants. |
| Components · Phase 1.pdf | Completed | Pending | 25 line icons; text field normal/value/error, outline/destructive buttons, generic and animal rows, confirmation dialog, snackbar, empty state, date chip and animal image examples. Some sheet elements overlap near the dialog example. |

## Design coverage versus future work

| Requirement | Existing evidence | Remaining task / status |
|---|---|---|
| Foundation | Both component sheets and repeated screen patterns | Pending token confirmation, responsive behavior and original asset exports |
| Authentication | 01–07 mobile/password flows | Splash, Welcome and email/Google Login are implemented for checkpoint 1; Pixel review and live sign-in pending. Registration, verification email, email-sent, recovery, provider error/cancellation, expired action and logout confirmation screens remain pending. |
| Farm setup/management | 08,09,14 and S19 switch | Pending edit farm, members/roles/invitations, empty-farm and permission states |
| Dashboard/navigation | 10–13, S14,S16–S19 | Pending startup failure, no-data dashboard and farm-switch failure states |
| Animals/herd | 15–34 and related states | Pending animal purchase entry, photo picker/error, archive/death/transfer and complete detail-tab destinations |
| Milk | 35–46, S01,S04,S05,S08 | Pending milk use/waste entry, partial payment, payment reversal, insufficient stock, exports and sync states |
| Feed | 47–66, S02,S06,S10,S12 | Pending ingredient/group pickers, assignment editor, stock conflicts, edit-posted-session policy and export outcome states |
| Finance | 25 and S18; summary on dashboard | Blocked full module implementation until ledger/income/expense/payment/category/report designs approved |
| Reproduction | 26 and timeline references | Blocked full module implementation until event forms, calendars and outcome designs approved |
| Animal health | 27,31,S03,S16 | Blocked full module implementation until treatment/vaccine/withdrawal/scheduling designs approved |
| Weight | 28,30, profile chart | Pending implementation; advanced cohort trends/edit/delete are future design work |
| Notifications/reminders | 11,S21 and alert rows | Pending reminder creation/edit, permission request/denial, timezone and schedule-failure states |
| Reports/settings | 42,66,S20; partial analytics | Blocked full settings/cross-module reports until profile, units, preferences, account/security and report designs approved |

## Design decisions and inconsistencies — Pending resolution

1. Keep the five tabs **Home, Herd, Milk, Finance, More**. Feed lives under More; do not substitute Feed for Finance without approval. Use S18 as the designed interim finance summary.
2. Login/registration lack Google branding/button and email verification states. The authorized email conversion needs a reviewed layout within existing styling, not a new visual identity.
3. Sample numbers are illustrative. S10 shows an empty inventory with PKR 184,850; S06 still shows 180 kg after adding 100 kg; S07 still shows 86 animals after removing Heer. Never hardcode these as production data.
4. S10 says add a feed item but the main CTA says purchase feed stock. Approve CTA routing/copy that makes the empty state usable.
5. The exported S21 has black backgrounds under two update rows, unlike the white rows in 11. Treat as an unresolved source/export anomaly; verify original Figma styling before reproducing or correcting it.
6. Long screens show clipped content below the visible frame and behind fixed footers. Implement scrollable bodies with footer/bottom-navigation padding; exact hidden content/constraints need original Figma access. Large-text and landscape behavior are not specified.
7. Health, pregnancy, lifecycle, animal type and species are distinct data dimensions. Pregnant is a breeding badge, not a replacement for health; the design's cow/buffalo/calf/bull categories need consistent filtering definitions. S16 groups under-treatment animals under sick; define rollups explicitly.
8. Farm setup's animal count must not create placeholder animals. Confirm whether it is an estimate to reconcile during onboarding or should be removed after approval.
9. Milk/feed edit and delete controls must keep stock and accounting consistent. Approve reversal/correction flows for posted records rather than silently deleting history.
10. Photo capture/storage is visible in 20, but Spark-only shared cloud photo storage is not available through Firebase Storage. Asset export and user-photo persistence are separate decisions.

Proposed route groups: `/welcome`, `/auth/*`, `/farms/setup`, `/farms/select`, and `/farms/:farmId/{dashboard,animals,milk,feed,finance,more}` with entity detail/form subroutes and modal dialogs. Farm ID is navigation context only; membership rules authorize every request. Preserve deep links through session gates and reject inaccessible farms.
