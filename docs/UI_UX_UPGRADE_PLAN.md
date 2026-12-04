# UI/UX upgrade plan (proposal only, 2026-11-28)

No application UI change was made in this audit. Keep Flutter Web, Material 3, existing providers/router, API behavior, and business workflows. The visual direction is a restrained SaaS inventory console: clear hierarchy, dense but readable tables, strong status cues, and obvious task actions. Use existing widgets before adding packages.

## Design system proposal

| Element | Proposed rule | Affected files |
|---|---|---|
| Color | Retain indigo `#4F46E5` primary and blue secondary; neutral background `#F5F7FB`, white surface, border `#E5E7EB`; retain semantic green/amber/red/sky. Validate contrast for text, chips, disabled states. | `core/theme/app_colors.dart`, `app_theme.dart`, badges |
| Type | Roboto as existing; scale 28 page title, 20 section title, 16 card title, 14 body/controls, 12 metadata. Use weight and spacing before extra colors. | `app_theme.dart`, headers, cards |
| Spacing | Token ladder 4/8/12/16/24/32; page gutter 16 mobile, 24 tablet, 32 desktop. | theme, all screens, shared widgets |
| Radius/elevation | 8 small control, 12 panel, 16 major card; hairline border and minimal shadow only for overlays. | theme, cards/dialogs |
| Buttons/inputs | One primary action per surface; consistent 44 px minimum target, explicit disabled reason; labels and errors close to inputs. | theme, forms/dialogs |
| Tables/chips | Full available desktop width, consistent column priorities, sticky/filter toolbar where useful; status chip always text plus color. | product/transaction tables, badges |
| Dialog/navigation | Desktop dialog max widths by task; full-screen mobile forms where long; preserve sidebar/rail/drawer with clear selected state. | product form, shell, dialogs |
| Loading/empty/image | Reuse shared empty/error states; add skeletons for major list/KPI regions; consistent 48/52 px thumbnails and aspect-ratio-preserving detail image. Distinguish local preview from saved image and show per-image operation state. | shared widgets, screens |

## Prioritized recommendations

Evidence codes: **V** = verified from source; **S** = design suggestion pending browser review. Complexity: L/M/H.

| # / priority | Issue and evidence | Change and benefit | Files; complexity; dependency | Acceptance criteria |
|---|---|---|---|---|
| 1 P0 V | Health `enabled` drives form controls without user authority (`HealthProvider:20`, `product_form_dialog:265`). | Disable mutation controls until a real authenticated capability exists; eliminate predictable 403. | health/provider/form/API; H; auth decision | Anonymous UI cannot offer image mutation; authorized flow succeeds without web-embedded secret. |
| 2 P0 V | Dev mode with empty admin key accepts enabled mutations (`image-guard.js:42-50`). | Require server-side key in all environments; avoid accidental public uploads. | backend guard/tests; M; dev credential setup | Missing key always rejects image write. |
| 3 P1 V | Concurrent image changes lack row lock/CAS (`image.service.js:106-169`). | Serialize/compare changes; preserve correct final image. | backend service/repository; H; transaction design | Race tests show valid final reference and no wrong deletion. |
| 4 P1 V | Failed Cloudinary deletion only logs (`image.service.js:45-59`). | Durable cleanup retry and soft-delete policy; prevent storage leakage. | backend/DB; H; retention policy | Simulated delete failure is retried and reconciled. |
| 5 P1 S | Product/transaction `DataTable` sits in horizontal scroll (`product_table.dart:25`, `transaction_table.dart:36`). | Use available desktop width and prioritize columns; faster scanning. | table widgets; M; browser widths | No excessive empty right area at 1440/1920; no clipped data at 1024. |
| 6 P1 S | Long product form is 720 px scroll dialog (`product_form_dialog.dart:270-277`). | Full-screen mobile flow with sticky action; fewer missed fields. | product form; M; browser review | At 390×844, all fields reachable, save visible, no keyboard obscuring action. |
| 7 P1 V | Product save precedes image save (`product_form_dialog.dart:214-239`). | Explicit two-stage progress/result and retry; avoid ambiguous success. | form/snackbar; M; image API | User sees saved product vs failed image as separate outcomes and can retry. |
| 8 P1 S | KPI grid is 5/3/2/1 columns (`dashboard_screen.dart:136-196`). | Balance KPI groupings and add a direct low-stock list; quicker decisions. | dashboard/stat card; M; existing summary data | Low-stock items reachable in one action; card layout verified at all target widths. |
| 9 P2 V | Spacing values repeat across screens; no shared spacing tokens (`app_theme.dart`, screen sources). | Define spacing/radius/type tokens; consistent polish and cheaper maintenance. | theme/shared widgets; M; visual baseline | New/updated views use shared tokens; no regression at target widths. |
| 10 P2 S | Loading uses spinner/progress in major regions (`loading_state.dart`, screens). | Skeletons for list and KPI shapes; clearer loading state. | shared loading/widgets; M; accessibility | Loading layout is stable and announced accessibly. |
| 11 P2 V | No drag/drop or byte progress for image picker (`product_image_field.dart`, `api_client.dart`). | Add drop target and progress only after secure upload path exists; easier bulk desktop use. | picker/client; M; #1 | Pick and drop validate identically; progress resets on failure. |
| 12 P3 V | No charts/category edit/delete/file import-export in current UI. | Consider only when backed by actual user/demo requirements. | dashboard/categories/inventory; H; API scope | Each added feature has defined data and task-level acceptance tests. |

## Implementation phases and tests

1. **Security and correctness gate:** recommendations 1–4, plus migration atomicity. Backend race and authorization tests; no production enablement.
2. **Core workflow:** recommendations 5–8. Browser review at 1920×1080, 1440×900, 1024×768, 768×1024, 390×844; verify product create/edit, search/filter, stock movements, history, and keyboard flow.
3. **Visual system:** recommendations 9–10. Screenshot comparison, contrast/zoom check, widget regression tests where they cover actual behavior.
4. **Optional capability:** recommendations 11–12 only after secure auth, real Cloudinary staging, and explicit scope approval.

Before any implementation, capture screenshots and record observed overflow/spacing in a local browser. Keep changes incremental and preserve the existing architecture. A release build should be generated and tested from the exact source revision intended for deployment; current tracked artifacts are not a verified release candidate.
