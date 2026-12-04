# PHASE 7 KẾ HOẠCH — QUẢN LÝ ẢNH SẢN PHẨM (1 ảnh / sản phẩm)

> **Quyết định mới 2026-11-29:** PostgreSQL `BYTEA` là nơi lưu ảnh chính; Cloudinary chỉ còn tùy chọn tương thích. Xem [POSTGRESQL_IMAGE_STORAGE.md](POSTGRESQL_IMAGE_STORAGE.md) cho kiến trúc, API, seed và triển khai hiện hành. Các mục Cloudinary bên dưới là lịch sử thiết kế cũ, không còn là điều kiện để chạy dự án.

> Trạng thái: **ĐANG TRIỂN KHAI**. Pha 7.1 + 7.2 HOÀN THÀNH (2026-11-18); Pha 7.3 (Flutter UI) + 7.4 (deploy/docs) chưa bắt đầu.
> Phạm vi: 1 ảnh mỗi sản phẩm; lưu trữ **Cloudinary**, metadata trong **PostgreSQL**;
> giữ nguyên 100% tính năng sản phẩm / tồn kho / dashboard hiện có.
> Ngoài phạm vi: đăng nhập, Google OAuth, gallery nhiều ảnh, AI, thương mại điện tử.
>
> **Cập nhật thiết kế (được duyệt 2026-11-18):** mọi thao tác đổi ảnh (upload/replace/xoá)
> yêu cầu header `X-Admin-Key` khớp biến môi trường backend `IMAGE_ADMIN_KEY` (so sánh
> timing-safe; secret chỉ nằm ở env backend, không bao giờ nằm trong Flutter Web hoặc log).
> Kill switch `IMAGE_UPLOAD_ENABLED` mặc định **false** (tắt ở cả production). Migration
> production phải có `ALLOW_PROD_MIGRATE=true` (duyệt + backup + rollback plan).

---

## 1. Hiện trạng repository (kết quả kiểm tra thực tế)

| Thành phần | Hiện trạng |
|---|---|
| Bảng `products` | `001_init.sql`: 12 cột hiện có (id, sku, name, category_id, description, unit_price, quantity, reorder_level, is_active, created_at, updated_at + ràng buộc). **Chưa có cột ảnh.** Trigger `set_updated_at` tự cập nhật `updated_at` mọi UPDATE |
| API product | `GET /products` (q, categoryId, page, limit, sort, order — Zod `.strict()`), `GET /products/:id`, `POST /products`, `PUT /products/:id`, `DELETE /products/:id` (xoá mềm). Middleware `rejectProductStockFields` chặn `quantity`/`isActive` |
| Validation | `product.schema.js` — Zod strict; bổ sung trường mới bắt buộc phải sửa schema (làm cẩn thận để không phá hợp đồng) |
| Response JSON product | 13 trường hiện có; `imageUrl` **chưa tồn tại** → thêm là thay đổi cộng thêm (additive) |
| Flutter | `Product.fromJson` 13 trường; `product_table.dart` 7 cột (cột "Sản phẩm" có chỗ cho thumbnail đầu hàng); `product_detail_screen.dart` có thẻ info + thẻ tồn kho (chèn ảnh lớn được); `product_form_dialog.dart` form có validate; `product_card.dart` cho mobile |
| Kiểm thử liên quan | `products.test.js` không khẳng định cứng tập key; `smoke-test.mjs` không assert imageUrl; `verify-db.js` chỉ kiểm **tên bảng** (information_schema.tables, không kiểm cột) → thêm cột **không phá** verify; `models_test.dart` fixture không có `imageUrl` → trường tuỳ chọn là an toàn |
| Production CSP | `imgSrc: ['self', 'data:', 'blob:']` — **cần thêm `https://res.cloudinary.com`** khi frontend hiển thị ảnh Cloudinary (thay đổi hẹp, cùng nguyên tắc với bản sửa CanvasKit) |
| Triển khai | 1 Docker Web Service, biến môi trường qua Render; thêm env mới không cần đổi Dockerfile |

## 2. Thiết kế database (migration `002_product_images.sql`)

Thêm **2 cột nullable** vào `products` — không bảng mới (1 ảnh/sản phẩm):

```sql
BEGIN;

ALTER TABLE products
  ADD COLUMN IF NOT EXISTS image_public_id VARCHAR(255) NULL,  -- Cloudinary public_id (nội bộ)
  ADD COLUMN IF NOT EXISTS image_url TEXT NULL;                 -- URL công khai (secure_url)
COMMENT ON COLUMN products.image_public_id IS 'Cloudinary public_id, internal only; NULL = no image.';

COMMIT;
```

Lý do thiết kế:
- **Nullable** → mọi sản phẩm hiện có và mọi code cũ vẫn chạy (tương thích 100%).
- **Không** thay đổi ràng buộc/cột hiện có; không đụng bảng khác; seed giữ nguyên.
- `image_public_id` nằm trong DB để server tự xoá/replace asset Cloudinary; **không trả về** cho frontend (frontend chỉ cần `imageUrl`).
- Migration áp dụng cho production **chỉ sau khi người dùng duyệt** (`npm run db:migrate` trỏ External URL, một lần, idempotent `IF NOT EXISTS`).

## 3. Hợp đồng API đề xuất (additive — không phá hợp đồng cũ)

Nguyên tắc: **không đổi** 5 endpoint hiện có và schema Zod hiện có. Thêm 2 endpoint mới:

| Method & path | Body | Hành vi | Response |
|---|---|---|---|
| `PUT /api/products/:id/image` | `multipart/form-data`, field `image` (bắt buộc) | Upload **hoặc thay thế** ảnh; nếu đã có ảnh cũ → upload mới thành công + commit DB rồi mới xoá asset cũ | `200 { data: product }` (product mới nhất có `imageUrl`) |
| `DELETE /api/products/:id/image` | — | Xoá metadata trong DB trước, rồi xoá asset Cloudinary | `200 { data: product }` (`imageUrl: null`) |

- `GET /products` và `GET /products/:id`: thêm 1 trường `imageUrl: string|null` vào JSON (additive; các client cũ bỏ qua an toàn).
- `POST/PUT` sản phẩm: **không nhận file** — UI sẽ gọi `PUT .../image` ngay sau khi tạo/sửa thành công (giữ hợp đồng JSON cũ nguyên vẹn, tránh rủi ro multipart phá validation `.strict()`).
- Lỗi mới (map tiếng Việt trong `ApiException`): `IMAGE_REQUIRED`, `IMAGE_TOO_LARGE` (413), `IMAGE_TYPE_NOT_ALLOWED` (415), `IMAGE_PROCESSING_FAILED` (502), `IMAGE_NOT_FOUND` (404 khi xoá nhưng không có ảnh), cùng thông báo giới hạn tải (429).
- Sắp xếp: thay ảnh sẽ bump `updated_at` (trigger có sẵn) → sort `updatedAt` sẽ dịch dòng — hành vi hợp lý, ghi nhận trong docs.

## 4. Tích hợp Cloudinary & validation an toàn

### 4.1 Luồng upload (backend làm trung gian — frontend không đụng Cloudinary)

```
Flutter (multipart) → Express → validate → Cloudinary (signed upload, SDK server-side)
                   → UPDATE products (1 hàng, atomic) → nếu DB lỗi → xoá asset vừa upload (compensate)
```

- API secret **chỉ nằm ở backend** (`CLOUDINARY_API_SECRET` trong env Render); frontend chỉ nhận `secure_url` trả về.
- Upload vào folder cố định, ví dụ `inventory/products/`; Cloudinary tự sinh `public_id` duy nhất.
- URL hiển thị dùng transformation tiết kiệm băng thông: `.../upload/f_auto,q_auto,w_400/...` cho thumbnail, `w_1200` cho chi tiết (Cloudinary cho phép biến đổi trên cùng public_id — không cần lưu URL transform riêng).

### 4.2 Validation (server-side, bắt buộc mọi lớp)

| Lớp | Quy tắc |
|---|---|
| Kích thước | ≤ **5 MB** (`IMAGE_MAX_BYTES`, env cấu hình được); multer memory storage + limit — không ghi đĩa |
| MIME + nội dung | Chỉ `image/jpeg`, `image/png`, `image/webp`; **kiểm magic bytes** (số ký hiệu file thật, ví dụ `file-type` hoặc parse tay) — chặn file giả đuôi `.jpg`; **TUYỆT ĐỐI cấm SVG** (nguy cơ XSS) |
| Kích thước ảnh | ≤ 4000×4000 px (kiểm bằng metadata Cloudinary sau upload; quá hạn → xoá asset + trả lỗi) |
| Sản phẩm | Phải tồn tại và `is_active = TRUE` (404/409 như hợp đồng hiện tại) |
| Giới hạn tần suất | Rate limit per-IP cho endpoint ảnh (vd. 10 upload + 20 xóa/phút/IP) — middleware cộng thêm, không đụng API cũ |
| Kill switch | `IMAGE_UPLOAD_ENABLED=false` tắt toàn bộ endpoint ảnh mà không cần deploy lại |

## 5. Phân tích rủi ro bảo mật (upload công khai, KHÔNG có auth)

Ứng dụng hiện không có đăng nhập → endpoint upload sẽ **công khai tuyệt đối** nếu không phòng vệ. Rủi ro & biện pháp tạm thời (an toàn, trong phạm vi):

| # | Rủi ro | Biện pháp giảm thiểu (tạm thời, không auth) |
|---|---|---|
| 1 | **Lạm dụng lưu trữ / chi phí Cloudinary** (người lạ upload hàng loạt) | Size cap 5 MB + 1 ảnh/sản phẩm (upload mới phải thay thế, tổng asset ≤ số sản phẩm active) + **rate limit per-IP** + kill switch env |
| 2 | **Tải file độc hại** (SVG chứa script, polyglot, exe giả ảnh) | Allowlist MIME chặt + magic bytes + **cấm SVG**; Cloudinary chỉ trả ảnh qua domain riêng `res.cloudinary.com` (không thực thi script) |
| 3 | **Phá ảnh sản phẩm người khác** (replace tuỳ tiện) | Chấp nhận trong phạm vi đồ án (không auth); giảm thiểu bằng rate limit + ghi audit log `morgan` có sẵn; ghi rõ vào README rằng cơ chế này là tạm thời, auth là điều cần làm nếu ra ngoài phạm vi |
| 4 | **Rò rỉ secret Cloudinary** | Secret chỉ ở backend env; frontend chỉ nhận URL; `.env` không commit (đã có .gitignore); Docker image không chứa secret (env runtime) |
| 5 | **Bandwidth abuse qua URL biến đổi** | Chỉ dùng transform cố định (f_auto,q_auto,w_400/w_1200) từ URL đã lưu; không cho client tự sinh transform tuỳ ý trong UI |
| 6 | **CSP bị nới quá rộng** | Chỉ thêm `https://res.cloudinary.com` vào `imgSrc` (thay đổi hẹp + regression test CSP như Phase 6) |

## 6. Nhất quán dữ liệu: replace / xoá / upload lỗi

Nguyên tắc: **DB là nguồn chân lý; Cloudinary là lưu trữ có thể compensate.**

| Tình huống | Trình tự thao tác | Xử lý lỗi |
|---|---|---|
| **Upload lần đầu** | Validate → upload Cloudinary → `UPDATE products SET image_url, image_public_id` (1 UPDATE atomic) | Cloudinary lỗi → trả 502, DB không đổi. DB lỗi sau khi upload thành công → **xoá ngay asset vừa upload** (compensating delete), trả 500 — không để asset mồ côi |
| **Thay thế ảnh** | Upload **mới trước** → UPDATE DB (ghi public_id/url mới) → commit xong **mới xoá asset cũ** | Nếu DB lỗi: xoá asset mới, giữ nguyên ảnh cũ (record cũ vẫn đúng). Nếu xoá asset cũ lỗi (mạng): log cảnh báo — DB đã đúng, asset cũ thành mồ côi trong Cloudinary (dọn tay/cron sau; không chặn user) |
| **Xoá ảnh** | `UPDATE ... SET image_url=NULL, image_public_id=NULL` → xoá asset Cloudinary sau | Nếu Cloudinary lỗi: DB vẫn sạch (user thấy placeholder), log asset mồ côi để dọn |
| **Xoá mềm sản phẩm** | Không đụng ảnh — lịch sử được giữ theo thiết kế; ảnh vẫn tồn tại cho trang chi tiết (nếu còn truy cập được) | — |
| **Vì sao không xoá Cloudinary trước DB** | Nếu xoá cloud trước mà DB lỗi → record vẫn trỏ URL đã mất → **ảnh hỏng (broken)**. DB-first luôn an toàn theo hướng "thừa asset" thay vì "mất ảnh" | — |

**Cơ chế dọn asset mồ côi (đã triển khai, 2026-11-18):** vì mọi thao tác đều DB-first, DB **không bao giờ** trỏ tới asset đã bị xoá — thất bại xoá Cloudinary chỉ tạo *asset mồ côi* (asset còn tồn tại, DB không tham chiếu; không bao giờ là broken reference). Công cụ đối soát: `backend/scripts/cloudinary-cleanup.mjs` — so sánh mọi `image_public_id` trong Cloudinary folder với DB, in danh sách mồ côi (dry-run mặc định), xoá chỉ khi truyền `--delete`. Chạy định kỳ/by-hand sau sự cố: `cd backend && node scripts/cloudinary-cleanup.mjs` (in lỗi an toàn khi thiếu Cloudinary env; chỉ in public_id, không bao giờ in secret). |

## 7. Rủi ro tương thích & biện pháp

| # | Rủi ro | Đánh giá | Biện pháp |
|---|---|---|---|
| 1 | Test backend khẳng định cứng shape JSON | **Thấp** — `products.test.js`/`smoke-test.mjs` không assert tập key | Chạy lại full suite sau từng phase; thêm assert `imageUrl` mới |
| 2 | `verify-db.js` 15/15 | **Thấp** — chỉ kiểm tên bảng, không kiểm cột | Chạy `db:verify` sau migration; nếu script có assert cột trong tương lai thì cập nhật |
| 3 | Zod `.strict()` chặn trường lạ | **Trung bình** nếu nhét file vào POST/PUT cũ | **Đã né**: thêm endpoint riêng cho ảnh, POST/PUT JSON không đổi |
| 4 | `models_test.dart` fixture thiếu imageUrl | **Thấp** — trường tuỳ chọn, null mặc định | Thêm case mới cho imageUrl; không sửa fixture cũ |
| 5 | CSP chặn ảnh Cloudinary | **Cao nếu quên** — màn hình trắng ảnh | Phase riêng cập nhật CSP + regression test (mục 4.2/#6) |
| 6 | Multipart parser mới (multer) — dependency mới | Trung bình (thêm dep + rebuild Render) | Thêm vào `dependencies` (không phải dev); build lại image |
| 7 | Bảng 7 cột mobile chật chỗ thêm ảnh | Trung bình (đã từng có overflow) | Đặt thumbnail **trong** cột "Sản phẩm" (leading), không thêm cột; widget test responsive chặn overflow |
| 8 | Trigger `updated_at` làm sort `updatedAt` dịch khi đổi ảnh | Thấp | Hành vi đúng nghĩa "có thay đổi"; ghi docs |
| 9 | Test upload cần Cloudinary thật (mạng, secret) | Trung bình | Unit test **mock SDK Cloudinary** (chạy offline trong `npm test`); test thật chỉ trong smoke gate bằng env (`CLOUDINARY_SMOKE=1`) |
| 10 | Migration trên production | Một lần, cần duyệt | Chỉ chạy sau duyệt: `DATABASE_URL=<External> npm run db:migrate` + `db:verify` + check `/api/health` |

## 8. Kế hoạch triển khai theo pha nhỏ (mỗi pha có test riêng)

### Pha 7.1 — Nền tảng DB + đọc ảnh (không upload)
- File `database/migrations/002_product_images.sql` (2 cột nullable).
- Repo/service: `imageUrl` vào PRODUCT_SELECT + response; mapper Flutter `Product.imageUrl` (tuỳ chọn).
- Test: vitest assert response có `imageUrl: null`; `db:verify` 15/15; `flutter analyze/test` xanh; fixture cũ giữ nguyên.
- **Chưa đụng UI.**

### Pha 7.2 — Endpoint ảnh + Cloudinary + bảo vệ — **HOÀN THÀNH (2026-11-18)**
- Dependency `multer` + SDK `cloudinary`; env: `CLOUDINARY_CLOUD_NAME/API_KEY/API_SECRET`, `IMAGE_MAX_BYTES`, `IMAGE_UPLOAD_ENABLED`.
- `PUT /api/products/:id/image`, `DELETE /api/products/:id/image` + validation (magic bytes, MIME, size) + rate limit per-IP.
- Trình tự nhất quán mục 6 (upload→DB→compensate; replace: DB-first-then-delete-old).
- Test: vitest với **SDK mock** (thành công/lỗi DB/compensate/XOÁ SVG bị chặn/quá size/429) — chạy offline.
- Smoke thật (tuỳ chọn, env-gated) dùng 1 sản phẩm test tự xoá.

**Kết quả triển khai Pha 7.2 (fact, đã kiểm chứng):**

| Thành phần | Chi tiết |
|---|---|
| File mới | `src/config/image.js` (loadImageConfig + isCloudinaryConfigured), `src/config/cloudinary.js` (createCloudinaryClient — trả null khi thiếu env), `src/middleware/image-guard.js` (kill switch → admin key → rate limit per-IP fixed-window), `src/middleware/image-upload.js` (multer memory storage, limits từ `IMAGE_MAX_BYTES`), `src/services/image.service.js` (magic bytes JPEG/PNG/WebP, dimension ≤ `IMAGE_MAX_PIXELS`, chuỗi nhất quán mục 6), `src/controllers/image.controller.js`, `tests/image-upload.test.js` (23 test) |
| File sửa | `app.js` (DI: `createApp({ pool, imageOptions })` — config/mock qua app.locals), `routes/product.routes.js` (2 endpoint mới), `repositories/product.repository.js` (`setImage`, `clearImage`; SELECT thêm `image_public_id` — nội bộ, serializer không trả về client), `utils/errors.js` (10 mã lỗi ảnh), `utils/serializers.js` (`imageUrl` — Pha 7.1), `controllers/health.controller.js` (capability flag additive `imageUpload.enabled`), `scripts/migrate.js` (production guard), `tests/helpers.js` (`createTestContext({ imageOptions })`), `package.json` (deps runtime `multer ^2`, `cloudinary ^2.11`; `npm audit --omit=dev` = 0 vuln), `.env.example` |
| Bảo vệ theo thứ tự | (1) kill switch tắt → **503 IMAGE_UPLOAD_DISABLED** (mặc định, kể cả production); (2) `X-Admin-Key` sai/thiếu → **403 IMAGE_UNAUTHORIZED** (timing-safe bằng sha256+`timingSafeEqual`; production thiếu key → fail-closed 403; dev/test không set key → cho phép để demo UI); (3) rate limit per-IP → **429 IMAGE_RATE_LIMITED** (mặc định 10/phút, cấu hình `IMAGE_RATE_LIMIT_PER_MINUTE`) |
| Chuỗi nhất quán | Upload lỗi Cloudinary → **502**, DB không đổi; DB lỗi sau khi upload → xoá asset mới (compensate) → 500; replace → upload mới → UPDATE DB → xoá asset cũ (xoá cũ lỗi → log mồ côi, không chặn); remove → DB-first → xoá asset; dimension quá 4000px → xoá asset + **415 IMAGE_DIMENSIONS_EXCEEDED** |
| Lỗi ảnh mới | `IMAGE_REQUIRED` 400, `IMAGE_TOO_LARGE` 413, `IMAGE_TYPE_NOT_ALLOWED` 415, `IMAGE_DIMENSIONS_EXCEEDED` 415, `IMAGE_PROCESSING_FAILED` 502, `IMAGE_NOT_FOUND` 404, `IMAGE_UPLOAD_DISABLED` 503, `IMAGE_NOT_CONFIGURED` 503, `IMAGE_UNAUTHORIZED` 403, `IMAGE_RATE_LIMITED` 429; sản phẩm thiếu/ inactive → `PRODUCT_NOT_FOUND` 404 |
| Migration guard | `scripts/migrate.js`: khi `NODE_ENV=production` còn migration pending mà thiếu `ALLOW_PROD_MIGRATE=true` → in `PENDING <file>` + skip (exit 0); deploy Render thường không thể tự đổi schema production |
| Kiểm chứng | vitest **61/61** (38 cũ + 23 mới, offline — Cloudinary mock, không cần credential); smoke **10/10**; live `/api/health` → `imageUpload:{enabled:false}`; PUT ảnh với kill switch mặc định → 503 thật qua HTTP; guard migration verified cả 2 nhánh (skip + apply) trên DB dev |

### Pha 7.3 — Flutter UI (ĐÃ TRIỂN KHAI 2026-11-18, chưa commit)
- `Product.imageUrl` + `hasImage`; `ProductImage` widget (placeholder `Icons.image_outlined`/nền xám, `errorBuilder` → `Icons.broken_image_outlined`, `loadingBuilder`) với transform Cloudinary `f_auto,q_auto,w_*`.
- Danh sách: thumbnail 48×48 trong cột "Sản phẩm" (bảng desktop) + 52×52 cạnh tên trên `ProductCard` mobile; giữ nguyên tìm kiếm/lọc/sắp xếp/phân trang.
- Chi tiết: card "Ảnh sản phẩm" 300×300 (transform `w_960`), placeholder khi thiếu ảnh.
- Form: `ProductImageField` — chọn/đổi ảnh JPEG/PNG/WebP, preview local (`Image.memory`), bỏ ảnh đã chọn, xóa ảnh hiện có + hoàn tác; validate magic bytes + ≤5 MB phía client.
- An toàn: không có `X-Admin-Key`/localStorage trong Flutter. Upload/remove chỉ chạy khi `GET /api/health` báo `imageUpload.enabled=true`; mặc định (production) là **preview-only**: badge "Chỉ xem trước", nút xóa disabled, ảnh không rời trình duyệt, snackbar nói rõ chưa tải lên. Khi flag bật, `ProductService.uploadImage/removeImage` gọi multipart PUT/DELETE; lỗi 403/429/5xx được map sang tiếng Việt và báo riêng với kết quả lưu sản phẩm.
- CSP: thêm `https://res.cloudinary.com` vào `imgSrc` + `connectSrc` (CanvasKit fetch ảnh qua XHR) + test `security-headers.test.js` (chỉ origin này được phép).
- Test: 31 test Flutter mới (placeholder/ảnh/URL hỏng, validate, preview-only, nút xóa bật/tắt, multipart không có admin header); backend **63/63**; `flutter analyze` 0; `flutter build web --release` OK.

### Pha 7.4 — Triển khai & tài liệu
- Env Render: 4 biến Cloudinary + kill switch (do **anh** cấu hình — không commit secret).
- **Duyệt trước** khi chạy migration production; sau đó deploy, kiểm chứng end-to-end trên URL công khai (upload → thumbnail → replace → xoá ảnh) với record test `IMG-DEMO-*` tự dọn.
- Cập nhật `docs/API.md`, `docs/DEPLOY_RENDER.md` (env mới), README (mục tính năng), handover `PHASE7_HANDOVER.md`.
- Checklist ảnh chụp báo cáo bổ sung (upload/replace/xoá/placeholder).

**Ước lượng: mỗi pha độc lập, có thể dừng/duyệt sau từng pha; không pha nào sửa hợp đồng API hiện có.**

## 9. Việc cần quyết định từ người dùng trước khi triển khai

> **ĐÃ GIẢI QUYẾT (2026-11-18):** người dùng duyệt thiết kế với 8 điều kiện — trong đó:
> (1) endpoint riêng PUT/DELETE như thiết kế; (2) giữ nguyên allowlist + magic bytes +
> cấm SVG + 5MB + rate limit + kill switch; (3) **thêm lớp xác thực server-side** cho
> mutation ảnh (`X-Admin-Key`), cấm nhúng secret/token trong Flutter Web; (4) mutation
> ảnh **tắt mặc định trên production** (`IMAGE_UPLOAD_ENABLED` default false), xem ảnh
> công khai vẫn bật; (5) DB dev riêng (chọn **PostgreSQL Docker local**:
> `inventory_phase7_dev` @ localhost:5433); (6) migration production cần duyệt + backup
> + rollback plan + `ALLOW_PROD_MIGRATE=true`; (7) Cloudinary do người dùng tự tạo/env,
> không gửi secret qua chat; (8) triển khai từng pha, không commit/push/deploy khi chưa
> được duyệt.

1. **Tài khoản Cloudinary** (free tier đủ: 25 credits/tháng) — anh cần tạo và cung cấp Cloud name + API key + secret qua env Render (không gửi qua chat nếu không cần).
2. Duyệt thiết kế: endpoint riêng `PUT/DELETE /api/products/:id/image` (không multipart trên POST/PUT cũ).
3. Duyệt cơ chế bảo vệ tạm thời mục 5 (không auth; rate limit + validation + kill switch).
4. Thời điểm chạy migration production (sau Pha 7.2, trước deploy).
