# PHASE 7 HANDOVER — Session Handover & Progress Tracking

> **Cập nhật 2026-11-29:** Người dùng chốt PostgreSQL lưu ảnh `BYTEA`, không yêu cầu Cloudinary. Xem [POSTGRESQL_IMAGE_STORAGE.md](POSTGRESQL_IMAGE_STORAGE.md). Đã tạo 12 ảnh minh họa, seed theo SKU vào database dev, giữ nguyên mọi sản phẩm. Các mô tả Cloudinary cũ bên dưới là lịch sử, không phải cấu hình chính.

> Ngày tạo: 2026-11-18. Dành cho phiên OpenCode tiếp theo — đủ thông tin để tiếp tục
> mà không cần lịch sử chat. **Quy tắc: không chế ra việc đã hoàn thành; mọi trạng thái
> dưới đây là fact đã xác minh trừ khi ghi rõ [ĐỀ XUẤT].**
> Tài liệu thiết kế chi tiết: `PHASE7_PRODUCT_IMAGES_PLAN.md` (cùng thư mục `docs/`).

---

## 1. Tổng quan dự án

### 1.1 Mục đích & công nghệ
- **Đề bài gốc (đã đạt):** ứng dụng NodeJS + PostgreSQL + Render với 3 chức năng chính — Thêm sản phẩm, Tìm kiếm sản phẩm, Cập nhật sản phẩm — kèm hướng dẫn triển khai Render từng bước.
- **Stack:** Flutter Web (Material 3, provider/ChangeNotifier, go_router, http, intl `vi_VN`) ↔ Node.js 20+/Express 5 (Zod validation, route → controller → service → repository) ↔ PostgreSQL trên Render. Triển khai: **1 Docker Web Service** trên Render (`node:20-alpine` + `npm ci --omit=dev` + copy `frontend/build/web` vào `/app/public`; Express phục vụ API `/api/*` và SPA fallback cho mọi route khác).
- **Production URL:** https://inventory-management-cloud.onrender.com (đã xác nhận chạy: UI, health/PostgreSQL, CSP Console, Docker build — PASS do người dùng kiểm chứng).
- **GitHub:** https://github.com/Truong-Cong-Tien-Dat/inventory-management-cloud

### 1.2 Cấu trúc repository (file quan trọng)

```
backend/src/            app.js (helmet/CSP + static + SPA fallback), config/ (env, cors,
                        database), routes/, controllers/, services/, repositories/,
                        middleware/ (validate, reject-stock-fields, error-handler, not-found)
backend/src/validators/ product.schema.js, category.schema.js, inventory.schema.js, common.schema.js
backend/tests/          vitest suite (7 file, 37 test, gồm security-headers.test.js, concurrency.test.js)
backend/scripts/        migrate.js, seed.js, verify-db.js, smoke-test.mjs, db-operations-test.js
database/               migrations/001_init.sql, schema.sql, seed.sql (12 sản phẩm, 5 danh mục)
frontend/lib/           core/ (config/app_config.dart, network/api_client+api_exception, router,
                        theme, utils), models/ (12), services/ (5), providers/, screens/ (dashboard,
                        products list/detail/form-dialog, inventory, categories, shell), widgets/ (16)
frontend/test/          27 test (models, formatters, validators, api_client, widgets, responsive_shell)
frontend/tool/          api_smoke_test.dart (7), crud_smoke_test.dart (2) — cần backend :3000
Dockerfile, .dockerignore, README.md, docs/ (API.md, TEST_PLAN.md, DEPLOY_RENDER.md,
                        PHASE7_PRODUCT_IMAGES_PLAN.md, PHASE7_HANDOVER.md — file này)
```

### 1.3 Trạng thái Git (đã xác minh 2026-11-18)

| Hạng mục | Giá trị |
|---|---|
| Nhánh | `master` |
| HEAD local & remote | `929e1d7` — `docs: add local setup and deployment README` (đồng bộ với `origin/master`) |
| Commit trước đó | `6fb2f48` (plan CSP), `e160ae3` (CSP fix), `742bad8` (Phase 6 prep) |
| Working tree | Sạch trừ 1 file mới chưa track: `?? docs/PHASE7_PRODUCT_IMAGES_PLAN.md` (kế hoạch Phase 7, CHƯA commit — đợi duyệt) |
| Remote | `origin` → `https://github.com/Truong-Cong-Tien-Dat/inventory-management-cloud.git` (push thường, KHÔNG force) |

## 2. Hiện trạng triển khai

### 2.1 Các phase đã hoàn thành
- **Phase 1** — thiết kế kiến trúc/schema/API. **Phase 2** — Render PostgreSQL (migration + seed, verify 15/15). **Phase 3** — Express API (Zod, tập trung lỗi, 32 test). **Phase 4** — Flutter Web hoàn chỉnh (analyze 0, 24 test, build release, 7/7 API smoke). **Phase 5** — tích hợp e2e (browser automation không khả dụng → checklist manual; phát hiện & sửa bug overflow sidebar; CORS + deep-link verified ở mức HTTP). **Phase 6** — deploy Render (Dockerfile, static/SPA serving, CSP fix cho CanvasKit, README, push GitHub; người dùng đã deploy và xác nhận PASS).

### 2.2 Tính năng đang chạy
- Thêm/tìm kiếm (tên, SKU, lọc danh mục, sort, phân trang)/sửa/xoá mềm sản phẩm; chi tiết sản phẩm + lịch sử giao dịch; nhập/xuất kho atomic (khoá dòng, chặn quá bán kể cả concurrent, chặn sửa `quantity`/`isActive`); dashboard (5 stat card + giao dịch gần đây); danh mục (list + tạo); UI tiếng Việt responsive (sidebar ≥1024 / rail 600–1023 / drawer <600); định dạng VND + ngày `vi_VN`; chip trạng thái API; refresh toàn cục.

### 2.3 Schema & migrations hiện có
- `001_init.sql`: bảng `categories`, `products` (12 cột, unique SKU thường + UPPER(sku), FK category RESTRICT), `inventory_transactions` (IN/OUT, quantity > 0); index trgm cho name/sku; trigger `set_updated_at` (clock_timestamp) trên `products`. **Chưa có cột ảnh.**
- `schema_migrations` do `backend/scripts/migrate.js` tự quản (idempotent, advisory lock). Seed idempotent `ON CONFLICT DO NOTHING`; từ chối seed production nếu không set `ALLOW_PROD_SEED=true`.

### 2.4 REST API hiện có (đều đã triển khai & test)
- `GET /api/health` · `GET /api/products` (q, categoryId, page, limit, sort∈{createdAt,updatedAt,name,sku,unitPrice,quantity}, order) · `GET /api/products/:id` · `POST /api/products` · `PUT /api/products/:id` (đầy đủ metadata) · `DELETE /api/products/:id` (xoá mềm) · `GET /api/categories` · `POST /api/categories` · `POST /api/inventory/transactions` · `GET /api/inventory/transactions` (lọc) · `GET /api/dashboard/summary`.
- Envelope: thành công `{ data, meta? }`, lỗi `{ error: { code, message, details? } }`.

### 2.5 Flutter screens & state
- Screens: Dashboard `/`, Products `/products` (list + dialog form), Product detail `/products/:id`, Inventory `/inventory` (picker + form + lịch sử), Categories `/categories`, 404; AppShell responsive.
- Providers (ChangeNotifier): dashboard, product list, product detail, inventory, category, health + `GlobalRefreshController`/mixin.
- Cấu hình API: `AppConfig.apiBaseUrl` — dev mặc định `http://localhost:3000`; release không `--dart-define` → same-origin (`Uri.base.origin`).

### 2.6 Test tự động — kết quả xác minh gần nhất (2026-11-18)
| Bộ | Lệnh | Kết quả đã xác minh |
|---|---|---|
| Backend vitest | `cd backend && npm test` | **37/37** (32 gốc + 5 CSP regression) |
| DB structural | `npm run db:verify` | **15/15** |
| Backend smoke e2e | `API_BASE_URL=http://localhost:3000 npm run smoke` | 10/10 (tự dọn record) |
| `flutter analyze` | `cd frontend && flutter analyze` | **0 issue** |
| `flutter test` | `cd frontend && flutter test` | **27/27** |
| API smoke (đọc) | `flutter test tool/api_smoke_test.dart` | 7/7 (cần backend chạy) |
| CRUD smoke | `flutter test tool/crud_smoke_test.dart` | 2/2 (cần backend; tự soft-delete) |

## 3. Yêu cầu Phase 7

1. **1 ảnh mỗi sản phẩm** (không gallery nhiều ảnh).
2. **Thumbnail** trong danh sách sản phẩm (bảng desktop + card mobile).
3. **Ảnh lớn** ở trang chi tiết sản phẩm.
4. Chọn file + **preview** trước khi upload.
5. **Upload / thay thế / xoá** ảnh sản phẩm.
6. **Placeholder** cho sản phẩm chưa có ảnh (kể cả khi ảnh lỗi mạng).
7. **Cloudinary** lưu file ảnh; **PostgreSQL** lưu metadata (URL + public_id).
8. Giữ nguyên 100% tính năng sản phẩm/tồn kho/dashboard và hợp đồng API hiện có.
9. Ngoài phạm vi: đăng nhập, Google OAuth, gallery, AI, e-commerce.

## 4. Thiết kế kỹ thuật Phase 7 (chi tiết đầy đủ trong `PHASE7_PRODUCT_IMAGES_PLAN.md`)

### 4.1 File cần sửa/khoan tạo [ĐỀ XUẤT]

| File | Thay đổi |
|---|---|
| `database/migrations/002_product_images.sql` | **Mới**: `ALTER TABLE products ADD COLUMN IF NOT EXISTS image_public_id VARCHAR(255) NULL, image_url TEXT NULL;` |
| `backend/src/repositories/product.repository.js` | Thêm 2 cột vào `PRODUCT_SELECT`, INSERT/UPDATE khi cần; method `setImage`, `clearImage` (trả row mới) |
| `backend/src/services/product.service.js` + `image.service.js` (mới) | Điều phối upload/replace/remove theo trình tự nhất quán (mục 4.6) |
| `backend/src/controllers/product.controller.js` + `image.controller.js` (mới) | Handler `uploadImage`, `removeImage` |
| `backend/src/routes/product.routes.js` | Thêm `PUT /products/:id/image` (multer memory single('image')) và `DELETE /products/:id/image`; rate limit middleware |
| `backend/src/validators/image.schema.js` (mới) | Zod cho multipart metadata; size/type check tách riêng (magic bytes) |
| `backend/src/middleware/` (mới: `image-upload.js`) | multer limits + allowlist MIME + magic bytes (cấm SVG) + rate limiter |
| `backend/src/app.js` | CSP `imgSrc` += `https://res.cloudinary.com`; **không đổi gì khác** |
| `backend/tests/security-headers.test.js` | Cập nhật assert CSP (imgSrc có cloudinary, vẫn không wildcard) |
| `backend/tests/image-upload.test.js` (mới) | Unit test với **Cloudinary SDK mock** (offline) |
| `backend/package.json` | Thêm deps runtime: `multer`, `cloudinary` (+ lib magic bytes nếu dùng, vd `file-type`) — cập nhật package-lock |
| `frontend/lib/models/product.dart` | `imageUrl` (String?, optional trong fromJson) |
| `frontend/lib/services/product_service.dart` | `uploadImage(id, bytes, filename)`, `removeImage(id)` (multipart qua `http.MultipartRequest`) |
| `frontend/lib/providers/product_detail_provider.dart` (+ list provider) | state ảnh, refresh sau thao tác |
| `frontend/lib/widgets/product_image.dart` (mới) | placeholder + `errorBuilder` fallback + thumbnail/large |
| `frontend/lib/widgets/product_table.dart`, `product_card.dart` | thumbnail **trong** cột "Sản phẩm" (leading) — không thêm cột |
| `frontend/lib/screens/products/product_detail_screen.dart` | ảnh lớn + nút Thay ảnh/Xoá ảnh (confirm dialog) |
| `frontend/lib/screens/products/product_form_dialog.dart` | chọn file + preview; upload sau khi tạo/sửa thành công |
| `frontend/lib/core/network/api_exception.dart` | map lỗi mới tiếng Việt: `IMAGE_REQUIRED`, `IMAGE_TOO_LARGE`, `IMAGE_TYPE_NOT_ALLOWED`, `IMAGE_PROCESSING_FAILED`, `IMAGE_NOT_FOUND`, 429 |
| `frontend/test/` | widget test placeholder/lỗi ảnh; fixture mới có imageUrl |
| `docs/API.md`, `docs/DEPLOY_RENDER.md`, `README.md` | cập nhật endpoint + env name + tính năng |

### 4.2 Migration DB [ĐỀ XUẤT — chưa chạy, kể cả production]
2 cột nullable (xem SQL trong plan doc §2). Idempotent, không đụng bảng/ràng buộc/seed. Chạy production chỉ khi: người dùng duyệt + dùng External Database URL + chạy `db:verify` sau.

### 4.3 Endpoint REST [ĐỀ XUẤT]
`PUT /api/products/:id/image` (multipart field `image`), `DELETE /api/products/:id/image`; `GET` trả thêm `imageUrl` (additive). POST/PUT JSON hiện có **không đổi**; UI upload ảnh ngay sau tạo/sửa thành công.

### 4.4 Cloudinary [ĐỀ XUẤT]
Backend trung gian (signed upload qua SDK server-side); folder `inventory/products/`; hiển thị transform `f_auto,q_auto,w_400` (thumbnail) / `w_1200` (chi tiết) trên cùng public_id; secret **chỉ** trong env backend.

### 4.5 Validation & giới hạn [ĐỀ XUẤT]
≤ 5 MB (`IMAGE_MAX_BYTES`), MIME allowlist JPEG/PNG/WebP + **kiểm magic bytes**, **cấm SVG**, ≤ 4000×4000 px (kiểm metadata Cloudinary sau upload, quá → xoá asset + 502/415), sản phẩm phải tồn tại & active, rate limit per-IP, kill switch env.

### 4.6 Nhất quán & rollback [ĐỀ XUẤT]
DB là nguồn chân lý: upload lỗi sau khi đã lên Cloudinary → xoá asset vừa tạo; thay ảnh → upload mới → UPDATE DB → **sau commit** xoá asset cũ (lỗi xoá cũ → log mồ côi, không chặn); xoá ảnh → UPDATE DB trước, cloud sau. Không bao giờ xoá cloud trước DB (tránh broken URL).

### 4.7 Tương thích ngược [ĐỀ XUẤT, cơ sở là fact]
Các cột/test hiện tại đều additive-safe (đã kiểm: tests không assert tập key; verify-db chỉ kiểm bảng; fixtures Flutter không có imageUrl). Thay ảnh bump `updated_at` → sort `updatedAt` dịch (hành vi đúng, ghi docs).

## 5. Theo dõi tiến độ — bảng task

| ID | Mô tả | Trạng thái | File | Kiểm chứng | Việc còn lại |
|---|---|---|---|---|---|
| P7-00 | Phân tích repo + schema + API + UI + tương thích | **DONE** | `docs/PHASE7_PRODUCT_IMAGES_PLAN.md` | Fact: đã đọc migration, routes, schema Zod, repo, Flutter screens, tests | — |
| P7-01 | Chốt thiết kế + bảo vệ upload (mục 9 plan) | **DONE (2026-11-18)** — duyệt kèm 8 điều kiện: xác thực server-side `X-Admin-Key` (không secret trong Flutter), mutation tắt mặc định production, DB dev riêng, migration production cần duyệt + backup + rollback | plan doc | — | — |
| P7-DB | DB dev riêng bằng Docker (yêu cầu người dùng) | **DONE** | — | Container `inventory-p7-postgres` (`postgres:16-alpine`, 127.0.0.1:5433, volume `inventory_p7_pgdata` + TLS cert volume `inventory_p7_tls`, user `inventory_p7`, DB `inventory_phase7_dev`); `db:verify` 15/15 (TLS pass bằng self-signed cert); `.env` trỏ localhost:5433 (Render URL đã removal khỏi `.env`, backup mode 600 ở `~/.config/inventory-env-backup/`) | — |
| P7-02 | Migration file `002_product_images.sql` | **DONE (Pha 7.1)** | `database/migrations/002_product_images.sql` | Đã APPLY trên dev DB, idempotent (chạy lại `applied=0 skipped=2`) | Chưa chạy production (P7-09) |
| P7-03 | Backend: cột imageUrl vào SELECT/response | **DONE (Pha 7.1)** | product.repository.js, serializers.js, tests/products.test.js | `npm test` xanh; test mới assert `imageUrl` null → có giá trị → null | — |
| P7-04 | Backend: endpoint upload/replace/remove + Cloudinary + validation + rate limit | **DONE (Pha 7.2)** | image.service.js, image.controller.js, image-guard.js, image-upload.js, config/image.js, config/cloudinary.js, product.routes.js, app.js | vitest 61/61; smoke 10/10; live: kill switch mặc định → 503 | — |
| P7-05 | Backend tests (SDK mock + CSP update) | **DONE (24 test mới, offline mock Cloudinary)** | tests/image-upload.test.js | **62/62** (38 cũ + 24 mới), không cần credential/network Cloudinary | CSP imgSrc + cloudinary thuộc Pha 7.3 |
| P7-06 | Flutter: model/service/provider + ProductImage widget | NOT STARTED | product.dart, product_service.dart, providers, widgets | — | Sau P7-01 |
| P7-07 | Flutter UI: thumbnail list, ảnh lớn detail, form preview/upload/replace/remove | NOT STARTED | product_table.dart, product_card.dart, product_detail_screen.dart, product_form_dialog.dart | — | Sau P7-06; nhớ ẩn nút mutation khi `/api/health` `imageUpload.enabled=false` |
| P7-08 | Flutter tests (widget + fixture mới) | NOT STARTED | frontend/test/* | Mục tiêu: 27/27 + mới | Sau P7-07 |
| P7-09 | Chạy migration production | NOT STARTED — **BLOCKED chờ duyệt** | — | `db:verify` 15/15 sau chạy | Cần: duyệt + backup + rollback plan + set `ALLOW_PROD_MIGRATE=true` (guard mới trong migrate.js) |
| P7-10 | Env Render (tên biến, không giá trị): `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`, `IMAGE_MAX_BYTES`, `IMAGE_UPLOAD_ENABLED` + **mới**: `IMAGE_ADMIN_KEY`, `IMAGE_RATE_LIMIT_PER_MINUTE`, `IMAGE_MAX_PIXELS`, `IMAGE_CLOUDINARY_FOLDER`, `ALLOW_PROD_MIGRATE=false` | BLOCKED — người dùng tự cấu hình | Render dashboard | `/api/health` sau deploy (`imageUpload.enabled`) | Sau P7-09 |
| P7-11 | Deploy + kiểm chứng e2e URL công khai (upload/replace/remove/placeholder, record test `IMG-DEMO-*` tự dọn) | NOT STARTED | — | Không tuyên bố trước khi test thật | Lưu ý: mutation trên production cần `IMAGE_UPLOAD_ENABLED=true` + `X-Admin-Key` (curl/Postman — không qua browser) |
| P7-12 | Cập nhật docs (API.md, DEPLOY_RENDER.md, README, PHASE7_HANDOVER.md) + commit/push theo chỉ thị | PARTIAL (plan + handover + .env.example cập nhật ở Pha 7.2; API.md/DEPLOY_RENDER/README còn) | docs, README | — | Cuối cùng |

> **Phân biệt:** mục 1–4.7 ghi "fact" là đã xác minh; mọi từ "[ĐỀ XUẤT]" là thiết kế chưa code. Chưa có dòng code Phase 7 nào được viết.

## 6. Rủi ro & quyết định chưa chốt

- **Bảo mật upload công khai (không auth):** lạm dụng lưu trữ, file độc hại (SVG XSS), phá ảnh, rò secret → giảm thiểu bằng allowlist+magic bytes+cấm SVG, size cap, rate limit per-IP, kill switch, secret chỉ backend, CSP hẹp. Đã ghi nhận: đây là cơ chế **tạm thời** cho đồ án; auth ngoài phạm vi hiện tại.
- **Render Free:** service ngủ sau ~15 phút (request đầu chậm 30–60 s); RAM 512 MB — Docker chỉ copy bundle đã build nên không build Flutter trên Render; fs ephemeral → multer memory (không ghi đĩa); cần dọn asset mồ côi Cloudinary bằng tay/cron sau.
- **Cloudinary:** cần người dùng tạo tài khoản (free 25 credits/tháng) và tự điền 5 env ở P7-10; secret không bao giờ gửi qua chat/commit.
- **Migration production:** một lần, idempotent, nullable — nhưng vẫn chỉ chạy sau duyệt; backup không khả dụng qua API (chỉ có DB user) → cân nhắc snapshot trước.
- **Quyết định chờ người dùng (P7-01):** **ĐÃ GIẢI QUYẾT 2026-11-18** — duyệt kèm 8 điều kiện (xem plan doc mục 9): xác thực `X-Admin-Key` server-side cho mutation ảnh, mutation tắt mặc định production, DB dev riêng (Docker local), migration production cần duyệt + backup + rollback + `ALLOW_PROD_MIGRATE=true`, Cloudinary do người dùng tự cấu hình, triển khai từng pha.

## 7. Hướng dẫn phiên tiếp theo (checklist theo thứ tự)

1. **Đọc** `docs/PHASE7_PRODUCT_IMAGES_PLAN.md` + `docs/PHASE7_HANDOVER.md` (file này) + `IMPLEMENTATION_PLAN.md` (mục Phase hiện trạng).
2. `git status` — kỳ vọng: sạch trừ `?? docs/PHASE7_PRODUCT_IMAGES_PLAN.md` (+ PHASE7_HANDOVER.md nếu chưa commit). KHÔNG commit/push nếu người dùng chưa chỉ thị.
3. Lấy phê duyệt P7-01 từ người dùng (4 quyết định mục 6).
4. Bắt đầu **P7-02 → P7-03**: tạo migration file + cột `imageUrl` vào response; chạy `cd backend && npm test` (37/37 phải giữ nguyên) và `npm run db:verify` **trên DB dev/local hoặc qua pool test — không chạy migration vào DB production**.
5. **P7-04 → P7-05**: thêm deps, endpoint, validation, rate limit, tests mock; `npm test` phải xanh offline.
6. **P7-06 → P7-08**: Flutter model/service/UI/tests; `flutter analyze` (0 issue) + `flutter test` (27/27 + mới).
7. Dừng lại báo cáo từng pha; migration production (P7-09) chỉ chạy khi người dùng ra lệnh rõ ràng.
8. Khi người dùng yêu cầu deploy: hướng dẫn theo `docs/DEPLOY_RENDER.md` + P7-10/P7-11; kiểm chứng trên URL công khai trước khi tuyên bố thành công.

### Lệnh chạy & kiểm thử

```bash
# Backend dev/test
cd backend && npm install && npm start          # API :3000 (đọc DATABASE_URL từ backend/.env)
npm test                                         # 37/37 vitest (offline, NODE_ENV=test)
npm run db:verify                                # 15/15 structural
API_BASE_URL=http://localhost:3000 npm run smoke # e2e smoke (tự dọn)

# Frontend dev/test
cd frontend && flutter pub get
flutter analyze && flutter test                  # 0 issue, 27/27
flutter test tool/api_smoke_test.dart            # cần backend :3000
flutter test tool/crud_smoke_test.dart           # cần backend :3000
flutter build web --release --no-wasm-dry-run    # bundle same-origin

# Kiểm tra production (chỉ đọc)
curl https://inventory-management-cloud.onrender.com/api/health
```

### Lỗi/cảnh báo đang treo
- Không có lỗi build/test nào mở. Cảnh báo `--wasm-dry-run` đã tắt bằng `--no-wasm-dry-run`.
- Tiến trình node sót (PID ~40339, code CSP cũ) từng chiếm port 3101 trên máy dev — nếu gặp `EADDRINUSE 3101`, đổi port hoặc `sudo kill -9 <pid>`.

### Tên biến môi trường (CHỈ TÊN — không bao giờ ghi giá trị thật)
- Backend hiện có: `DATABASE_URL`, `DATABASE_SSL`, `NODE_ENV`, `PORT`, `FRONTEND_ORIGIN`, `RENDER_EXTERNAL_URL` (Render tự inject), `JSON_BODY_LIMIT`, `DB_POOL_MAX`, `REQUEST_LOGGING`, `ALLOW_PROD_SEED`, `MIGRATIONS_DIR`, `SEED_FILE`, `DOTENV_CONFIG_PATH`.
- Phase 7 đã thêm (code, chưa set trên Render): `IMAGE_UPLOAD_ENABLED` (default false — kill switch), `IMAGE_ADMIN_KEY` (server-side only), `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`, `IMAGE_MAX_BYTES` (default 5MB), `IMAGE_MAX_PIXELS` (default 4000), `IMAGE_RATE_LIMIT_PER_MINUTE` (default 10), `IMAGE_CLOUDINARY_FOLDER` (default `inventory/products`), `ALLOW_PROD_MIGRATE` (production migration guard).

### Git hiện trạng (cập nhật 2026-11-18 sau Pha 7.1 + 7.2)
- Nhánh làm việc hiện tại: **`feature/product-images`** (tạo từ `master` @ `929e1d7`).
- `master` vẫn @ `929e1d7` và vẫn đồng bộ `origin/master`; **chưa commit gì trên feature branch, chưa push** — chờ chỉ thị.
- Thay đổi chưa commit trên `feature/product-images`: migration 002, backend image feature (Pha 7.1 + 7.2), docs; danh sách đầy đủ xem `git status`.
- `.env` dev giờ trỏ `localhost:5433` (Docker); URL Render chỉ còn trong backup `~/.config/inventory-env-backup/` (mode 600, ngoài repo).

- File mới của Pha 7.2 cần biết khi resume: `src/config/image.js`, `src/config/cloudinary.js`, `src/middleware/image-guard.js`, `src/middleware/image-upload.js`, `src/services/image.service.js`, `src/controllers/image.controller.js`, `tests/image-upload.test.js` (24 test, mock Cloudinary DI qua `createApp({ pool, imageOptions: { config, cloudinary } })`), `scripts/cloudinary-cleanup.mjs` (orphan reconciliation).
- File sửa của Pha 7.2: `app.js` (DI wiring + image instances trên app.locals), `product.routes.js` (PUT/DELETE `:id/image`), `product.repository.js` (`setImage`/`clearImage`; SELECT có `image_public_id` — nội bộ, serializer không trả client), `utils/errors.js` (10 mã lỗi ảnh), `health.controller.js` (flag `imageUpload.enabled`), `scripts/migrate.js` (guard `ALLOW_PROD_MIGRATE`), `tests/helpers.js` (`createTestContext({ imageOptions })`), `package.json` (`multer ^2.5.0`, `cloudinary ^2.11.0`), `.env.example`, `tests/products.test.js` (test imageUrl).

### Kết quả kiểm thử mới nhất sau Pha 7.2 (2026-11-18)
| Bộ | Lệnh | Kết quả ||---|---|---|
| Backend vitest | `cd backend && npm test` | **62/62** (38 cũ + 24 ảnh mới, offline) |
| DB structural | `npm run db:verify` | **15/15** (dev DB Docker local, TLS self-signed) |
| Backend smoke e2e | `API_BASE_URL=http://localhost:3000 npm run smoke` | 10/10 |
| Migration guard | `NODE_ENV=production node scripts/migrate.js` (probe) | Skip khi thiếu `ALLOW_PROD_MIGRATE=true`, apply khi có |
| `flutter analyze` | `cd frontend && flutter analyze` | 0 issue (chưa đụng Flutter — sẽ chạy lại ở Pha 7.3) |
| `flutter test` | `cd frontend && flutter test` | 27/27 (chưa đụng Flutter — sẽ chạy lại ở Pha 7.3) |

### Đối chiếu yêu cầu bổ sung của người dùng (2026-11-18, sau Pha 7.2) — tất cả ĐÃ ĐÁP ỨNG

| # | Yêu cầu | Trạng thái (fact) |
|---|---|---|
| 1 | Replace: upload mới → UPDATE DB → xoá asset cũ chỉ sau khi DB thành công; DB lỗi → xoá asset mới | Đúng như vậy trong `image.service.js` `uploadImage`; test `replaces an existing image...` + `compensates by deleting the new asset...` |
| 2 | Xoá ảnh an toàn, không broken reference; xử lý Cloudinary-delete-failure; dọn dẹp sau | DB-first (metadata NULL trước khi xoá asset) → DB không bao giờ trỏ asset đã xoá; delete-failure → chỉ tạo orphan + log `[image] orphaned...`; cơ chế dọn chính thức: **`backend/scripts/cloudinary-cleanup.mjs`** (dry-run mặc định, `--delete` để xoá; đối soát folder Cloudinary vs DB; graceful khi thiếu env; chỉ in public_id). Chi tiết trong plan doc mục 6 |
| 3 | Thiếu Cloudinary env hoặc `IMAGE_UPLOAD_ENABLED=false` không được chặn khởi động app | `createApp` build client = null (chỉ warn); test `keeps all main product APIs working...` chứng minh app default (không env ảnh) phục vụ products/detail/dashboard/categories/health 200; mutation trả 503 an toàn |
| 4 | Authorization + giới hạn upload thực thi ở backend, không chỉ Flutter | Guard middleware chạy trên route backend trước service; Flutter chưa đụng (Pha 7.3 sẽ ẩn nút theo health flag — chỉ UX, không phải lớp bảo vệ) |
| 5 | Ghi nhận task + kết quả test vào handover | Chính bảng P7 ở trên + section này |

### Lần kiểm chứng cuối Pha 7.2 (2026-11-18) — HTTP thật + test, dev DB local

| Kịch bản | Kết quả thực tế |
|---|---|
| `npm test` (vitest, mock Cloudinary) | **62/62** (8 file) |
| `npm run db:verify` | **15/15** |
| `npm run smoke` (API thật :3000) | 10/10, record test tự dọn |
| Server mặc định (không env ảnh) | `/api/health` → `imageUpload:{enabled:false}`; `PUT /products/1/image` → **503 IMAGE_UPLOAD_DISABLED**; `GET /api/products` → 200 |
| Server bật `IMAGE_UPLOAD_ENABLED=true` + `IMAGE_ADMIN_KEY` (ephemeral), **không** có Cloudinary env | Không key → **403**; key sai → **403**; key đúng → **503 IMAGE_NOT_CONFIGURED** (fail-safe, không crash); `GET /api/products` + `GET /api/products/:id` → **200** |
| Giới hạn: không có credential thật nào được dùng; key test chỉ tồn tại trong process, không ghi vào `.env`/log/repo | PASS |

---

## Pha 7.3 — Flutter Web Product Image UI (2026-11-18) — HOÀN THÀNH (chưa commit)

### Trạng thái
- Nhánh: **`feature/product-images`**. Không commit, không push, không deploy.
- Chỉ dùng **dev DB Docker local** (`localhost:5433/inventory_phase7_dev`) qua backend local; không truy cập Render/production.
- Không có secret nào trong Flutter: không `X-Admin-Key`, không `IMAGE_ADMIN_KEY`, không localStorage/sessionStorage (đã grep toàn bộ `frontend/lib` + `frontend/test`, chỉ có comment/test khẳng định header vắng mặt).

### Hành vi UI đã triển khai
| Khu vực | Hành vi |
|---|---|
| Danh sách — bảng | Cột "Sản phẩm" có thumbnail 48×48 (`ProductImage`, transform Cloudinary `w_120`); giữ nguyên tìm kiếm/lọc/sắp xếp/phân trang và cuộn ngang. |
| Danh sách — card | Thumbnail 52×52 cạnh tên/danh mục; layout responsive cũ không đổi. |
| Chi tiết | Card "Ảnh sản phẩm" với ảnh lớn 300×300 (220×220 trên màn hẹp, transform `w_960`). |
| Thiếu ảnh | Placeholder xám + icon `image_outlined`, tooltip "Chưa có ảnh". |
| URL hỏng | `errorBuilder` → placeholder `broken_image_outlined`, tooltip "Không tải được ảnh"; có `loadingBuilder` khi đang tải. |
| Form thêm/sửa | Mục "Ảnh sản phẩm": chọn/đổi ảnh JPEG/PNG/WebP, xem trước bằng `Image.memory`, bỏ ảnh đã chọn, xóa ảnh hiện có (khi được phép), hoàn tác xóa. |
| Validate client | ≤ 5 MB; nhận diện bằng **magic bytes** (JPEG/PNG/WebP); SVG và định dạng khác bị từ chối trước khi gửi. Backend vẫn là lớp kiểm soát cuối. |
| Preview-only | Khi backend báo `imageUpload.enabled=false`: badge "Chỉ xem trước", ghi chú khóa bảo vệ, nút xóa bị disable; ảnh đã chọn **không** được gửi đi và snackbar nói rõ "chưa được tải lên". |
| Upload thật | Chỉ khi health flag bật (môi trường dev local). Form báo "Ảnh mới sẽ được tải lên khi bạn lưu sản phẩm."; kết quả tải ảnh được báo riêng với kết quả lưu sản phẩm. |

### Kiến trúc / file thay đổi
- Mới: `lib/core/utils/image_validation.dart` (magic bytes + 5 MB), `lib/core/utils/product_image_url.dart` (transform Cloudinary), `lib/models/health_status.dart`, `lib/models/picked_image.dart`, `lib/services/image_picker_service.dart`, `lib/widgets/product_image.dart`, `lib/widgets/product_image_field.dart`.
- Sửa: `models/product.dart` (`imageUrl`, `hasImage`), `core/network/api_client.dart` (`putMultipart`, không gắn credential), `core/network/api_exception.dart` (10 mã lỗi ảnh → tiếng Việt), `services/product_service.dart` (`uploadImage`/`removeImage`), `services/health_service.dart` + `providers/health_provider.dart` (đọc flag `imageUpload.enabled`, mặc định false), `screens/products/product_form_dialog.dart` (preview/upload/remove + `ProductFormResult`), `screens/products/product_list_screen.dart` + `product_detail_screen.dart` (snackbar theo kết quả, ảnh lớn), `widgets/product_table.dart` + `product_card.dart` (thumbnail), `pubspec.yaml` (+`image_picker`, `http_parser`; resolve offline từ pub cache).
- Backend (phục vụ hiển thị ảnh): `src/app.js` thêm `https://res.cloudinary.com` vào `img-src` và `connect-src` (CanvasKit fetch ảnh qua XHR); `tests/security-headers.test.js` thêm test chặn origin lạ.

### Kết quả kiểm thử (2026-11-18)
| Bộ | Lệnh | Kết quả |
|---|---|---|
| Flutter analyze | `cd frontend && flutter analyze` | **0 issue** |
| Flutter tests | `cd frontend && flutter test` | **58/58** (27 cũ + 31 mới) |
| Flutter web release | `flutter build web --release` | **✓ Built build/web** (Wasm dry run OK) |
| Backend vitest | `cd backend && npm test` | **63/63** (62 cũ + 1 CSP ảnh) |
| Backend smoke | `API_BASE_URL=http://localhost:3000 npm run smoke` | **10/10** (record test tự dọn) |

Test Flutter mới: `test/product_image_test.dart` (placeholder, URL trắng, transform thumbnail, URL hỏng có kiểm soát), `test/image_validation_test.dart` (JPEG/PNG/WebP, SVG bị chặn, >5 MB, đúng 5 MB), `test/product_image_field_test.dart` (badge preview-only, nút xóa disable, lỗi validate, trạng thái xóa/hoàn tác), `test/product_form_image_test.dart` (chọn ảnh + preview, chế độ preview-only, từ chối ảnh quá lớn/không hỗ trợ, nút xóa bật/tắt theo health flag, và 2 test end-to-end: **có** gửi multipart PUT khi flag bật / **không** gửi khi flag tắt), bổ sung `models_test.dart`, `widgets_test.dart`, `api_client_test.dart` (multipart không có `x-admin-key`).

### Hạn chế & việc tích hợp còn lại (Pha 7.4+)
1. **Chưa có xác thực/role** → UI upload thật chỉ hoạt động ở dev khi backend bật kill switch; production giữ `IMAGE_UPLOAD_ENABLED=false` (mutation trả 503/403 kể cả khi UI bị thao tác).
2. Cần cơ chế đăng nhập quản trị an toàn (session/token ngắn hạn + CSRF) **trước khi** bật mutation ở production; không đưa `X-Admin-Key` vào client.
3. Nếu production bật flag nhưng thiếu key, upload từ UI sẽ nhận 403 và hiển thị thông báo "Cần quyền quản trị" — đúng fail-safe nhưng chưa phải luồng quản trị hoàn chỉnh.
4. Chưa có kiểm thử hình ảnh trực quan (golden/screenshot) và chưa kiểm thử trên trình duyệt thật với Cloudinary thật (cần tài khoản Cloudinary + deploy được duyệt).
5. Release build regenerated `frontend/build/web/*` (đã tracked) — thay đổi sinh tự động, chưa commit.
6. Production vẫn chờ: migration P7-09 (`ALLOW_PROD_MIGRATE=true` + backup/rollback), env Render, deploy P7-11 — **chưa thực hiện**.
# Audit update — 2026-11-28

Phase 7.3.1 inspection and documentation completed on `feature/product-images`; all pre-existing uncommitted changes were preserved. See [technical review](PHASE7_CODE_REVIEW.md), [UI/UX audit](UI_UX_AUDIT.md), and [upgrade plan](UI_UX_UPGRADE_PLAN.md). Current verified local results: backend 63/63 tests, Flutter 58/58 tests, `flutter analyze` 0 issues, database verify 15/15 against `localhost:5433/inventory_phase7_dev`. No smoke rerun, new release build, actual browser screenshots, or real Cloudinary verification was completed. No production database or Render deployment was accessed.

Main next steps, pending explicit implementation approval: resolve the image capability versus authorization mismatch without placing a secret in Flutter Web; make concurrent image mutations and cleanup safe; harden migration bookkeeping; perform browser review at the five requested viewport sizes. Keep production image mutations disabled. The earlier Phase 7.3 status below remains historical implementation handover, not a claim that the new audit findings have been fixed.

# Local PostgreSQL image workflow — 2026-11-29

At the user's latest choice, image bytes can now be stored directly in PostgreSQL for the local demo. Migration `003_product_image_data.sql` creates `product_image_data`; existing Cloudinary metadata and files are preserved. Set `IMAGE_STORAGE=database` and `IMAGE_UPLOAD_ENABLED=true` in local `backend/.env` (the current local file has been configured). Only loopback requests can mutate images without an admin key in non-production; production stays protected by `IMAGE_ADMIN_KEY` and the default-off switch. No key is embedded in Flutter Web. The product form already chooses/previews images and uploads after product creation/update; the new storage path makes that flow persist. `GET /api/products/:id/image/file` serves stored bytes for active products. A version query on `imageUrl` refreshes replaced images.

Local verification after migration: backend **65/65** tests including DB image upload/read/replace/delete and loopback authorization; Flutter **60/60** tests including create-product-then-upload; `flutter analyze` **0 issues**. A release preview was built in `/tmp/inventory-preview-web-v2`, separate from tracked `frontend/build/web`, and served locally on port 8082. Cloudinary production integration and user authentication remain separate future work.

