# UI/UX audit — source-based (2026-11-28)

## Evidence boundary

This is a source and widget-test review. No local browser executable was available through the shell, and no browser session or screenshots were captured. Therefore visual appearance, overflow, focus order, and the requested 1920×1080, 1440×900, 1024×768, 768×1024, and 390×844 viewports remain **unverified in a rendered browser**. `responsive_shell_test.dart` covers sidebar at 1440, rail at 768, drawer at 390; this is widget behavior, not visual QA.

## Screen-by-screen

| Screen | Observed implementation and issue | Assessment / follow-up |
|---|---|---|
| Dashboard | Five KPI cards, stock alert, recent transactions and quick inventory action (`screens/dashboard/dashboard_screen.dart:45-117,136-196`). Content max width 1500; 5→3→2→1 cards. | Good core summary. At intermediate widths, 3+2 KPI grouping may feel uneven; consider a clearer 3/2 or 2/3 grid and actionable low-stock list. No chart exists; only add one if it answers a stock trend question using current data. |
| Product list | Search debounce 350 ms, category filter, sort, pagination, table/card modes (`screens/products/product_list_screen.dart`; `widgets/product_table.dart`). Table has horizontal scrolling and fixed 260 px product cell. | Functional. Wide desktop may leave blank area because table takes intrinsic width; check at 1440/1920. Preserve search/filter state when returning from details; verify in browser. |
| Product detail | Large image card 300 px or 220 px, info and stock sections, edit and movement actions (`product_detail_screen.dart:127-311`). | Clear image placement. Check image/content balance on tablet; broken image state is present in shared image widget. |
| Add product | Same 720 px dialog as edit; two-column form when inner width ≥560; image selection preview (`product_form_dialog.dart:270-455`). | A long form in a modal can require much scrolling on 390×844; consider a full-screen mobile form with a sticky save action. Image selection should state clearly that preview is local until saved. |
| Edit product | Product JSON save occurs before image mutation (`product_form_dialog.dart:214-239`). | Partial success feedback exists but user may expect one atomic save. Make separate product and image outcomes explicit; keep edit form open or offer retry when image fails. Enabled control currently predicts 403 when key is configured. |
| Categories | Category cards with counts and creation dialog (`categories_screen.dart:54-135,233-395`). | Creation and browsing are present. Editing/deleting categories is absent in current UI/API; the label “management” should not imply those functions. |
| Inventory import/export | `inventory_screen.dart:269-435` implements **stock-in and stock-out transactions**, not file import/export. | Clarify wording in navigation/docs. CSV/file import/export is a separate feature and should not be treated as already implemented. |
| Transaction history | Filter controls and paginated table/card in inventory screen (`inventory_screen.dart:476-550`; `widgets/transaction_table.dart:20-110`). | Good responsive swap. On desktop the table uses intrinsic width and horizontal scrolling; inspect use of available width. |
| Navigation | Sidebar width 252, drawer 286; rail/tablet and drawer/mobile shell (`screens/shell/app_shell.dart:90-145,174,236`). | Three modes are implemented. Verify labels, selected state, and discoverability with keyboard and screen reader at each breakpoint. |

## Cross-cutting findings

- Theme uses Material 3 with a coherent indigo/blue palette, semantic success/warning/danger colors, 10 px inputs/buttons and 16 px cards (`core/theme/app_colors.dart`, `app_theme.dart`). A formal spacing/type token layer is missing; screen files repeat 12/14/16/18/20/22/28 px values. This is a consistency risk, not a demonstrated visual defect.
- Reusable `PageHeader`, `SectionCard`, `StatCard`, `EmptyState`, `ErrorState`, badges, pagination, and confirmation dialog exist. Loading is primarily spinners/progress indicators; skeletons could reduce perceived wait for data-heavy screens.
- Image thumbnails are 48 px in table, 52 px in cards; detail is 300/220 px. Placeholder, loading, broken-image fallback, picker validation, and local preview exist (`widgets/product_image.dart`, `product_image_field.dart`). No drag/drop or upload progress is implemented. These are enhancements, not release blockers.
- The health flag tells the UI the switch is enabled but conveys no user permission. The form currently allows upload/delete in that state; backend requires `X-Admin-Key` when configured. This is a verified broken workflow (see code review).
- Accessibility needs browser verification: tab order, visible focus, image semantics, table horizontal-scroll discoverability, contrast, and 200% zoom. Widget tests do not establish these.
- Vietnamese copy is broadly consistent. “Nhập/xuất kho” means stock movement; avoid calling it data import/export. The preview-only badge is useful but should use plain user-facing wording instead of explaining implementation/security details.
