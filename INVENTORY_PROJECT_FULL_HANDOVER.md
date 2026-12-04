**INVENTORY MANAGEMENT SYSTEM — TÀI LIỆU BÀN GIAO TOÀN BỘ**  
**Ngày tổng hợp:** 29/11/2026  
   
 **Mục đích:** Tiếp tục đồ án bằng ChatGPT, Codex, OpenCode hoặc AI khác mà không phải kể lại lịch sử.  
   
 **Ngôn ngữ:** Tiếng Việt.  
Đây là tài liệu bàn giao toàn bộ đồ án Điện toán đám mây Inventory Management System mà tôi đã thực hiện cùng ChatGPT, OpenCode và Codex.  
Hãy đọc kỹ toàn bộ tài liệu để nắm được lịch sử phát triển, kiến trúc, công nghệ, các chức năng đã hoàn thành, kết quả kiểm thử, các quyết định đã thống nhất và những công việc còn lại.  
Không tự suy diễn những phần chưa được xác nhận. Không yêu cầu tôi làm lại những phần đã hoàn thành nếu không có lý do kỹ thuật.  
Hãy tiếp tục hỗ trợ tôi từ trạng thái cuối cùng trong tài liệu, hướng dẫn từng bước bằng tiếng Việt và giữ nguyên các quy tắc bảo vệ database production, Git branch và thông tin bảo mật.  
Trước tiên, hãy tóm tắt trạng thái dự án hiện tại và xác định bước tiếp theo cần thực hiện.  
   
*Phạm vi: đồ án Điện toán đám mây quản lý kho, không phải các đồ án khác. Tài liệu tổng hợp từ lịch sử trao đổi và báo cáo agent do người dùng cung cấp. ChatGPT chưa trực tiếp đọc reposit* *ory, chạy test hay truy cập Render. Các kết quả PASS dưới đây là kết quả được báo cáo, không phải kiểm chứng độc lập. Những kế hoạch chưa có báo cáo hoàn thành được đánh dấu là chưa xác nhận. Không chứa mật khẩu, API secret hay URL database có credentials.*  
**1. Tóm tắt để AI tiếp nhận nhanh**  
- Đồ án môn Điện toán đám mây, nhóm 4 người; đề tài Inventory Management System (quản lý kho hàng).  
- Ba chức năng bắt buộc: thêm sản phẩm, tìm kiếm sản phẩm, cập nhật sản phẩm. Dashboard, danh mục, nhập/xuất kho, lịch sử, xóa mềm là chức năng mở rộng.  
- Stack: Flutter Web, Node.js/Express, PostgreSQL, Docker, Render, GitHub.  
- Website từng được triển khai thành công trên Render. Không khẳng định website hiện còn hoạt động tại ngày tổng hợp vì chưa kiểm tra lại.  
- Đang nâng cấp trên nhánh feature/product-images, tách khỏi master.  
- Phase 7.1, 7.2, 7.3 được OpenCode báo hoàn thành; ban đầu thiết kế Cloudinary, kiểm thử Cloudinary bằng mock.  
- Sau đó Codex báo source có thêm chế độ IMAGE_STORAGE=database và bảng ảnh PostgreSQL. Chưa có kiểm chứng trực tiếp schema hay migration của phần này.  
- Người dùng đã hài lòng tương đối với UI/UX; không muốn redesign thêm một cách không cần thiết.  
- Quyết định mới nhất: **chọn PostgreSQL lưu cả nội dung ảnh, không bắt buộc Cloudinary**. Đã soạn prompt yêu cầu Codex hoàn thiện theo hướng này, chưa nhận báo cáo thực thi cuối cùng.  
- Mục tiêu tiếp theo: 12 sản phẩm mẫu có ảnh, upload/thay/xóa ảnh thật, reload vẫn có ảnh, clone GitHub tái tạo được dữ liệu demo, deploy Render an toàn.  
- Chưa xác nhận cơ chế upload có xác thực trên production; không được bật upload công khai chỉ để demo.  
**2. Repository và môi trường**  
| | |  
|-|-|  
| **Hạng mục** | **Thông tin từng được ghi nhận** |   
| GitHub | [https://github.com/Truong-Cong-Tien-Dat/inventory-management-cloud](https://github.com/Truong-Cong-Tien-Dat/inventory-management-cloud "https://github.com/Truong-Cong-Tien-Dat/inventory-management-cloud") |   
| Nhánh production | master |   
| Nhánh phát triển ảnh | feature/product-images |   
| Commit gốc nhánh feature | 929e1d7 theo báo cáo Phase 7.1 |   
| Commit từng deploy trước đó | 6fb2f48 theo lịch sử; không phải khẳng định commit production hiện tại |   
| Thư mục local | ~/Documents/ClouldDemo (kiểm tra lại chính tả/path thực tế) |   
| Website từng deploy | [https://inventory-management-cloud.onrender.com](https://inventory-management-cloud.onrender.com "https://inventory-management-cloud.onrender.com") |   
| Health endpoint | /api/health |   
| Backend local | cổng 3000 |   
| Flutter local từng dùng | cổng 8080 |   
| Công cụ | VS Code, OpenCode, Codex, Git, Docker |   
   
Môi trường từng được ghi nhận: Ubuntu 24.04, Node v24.20.0, npm 11.19.0, Flutter 3.47.2, Dart 3.13.2, Git 2.43.0, Docker 29.1.3. Người dùng cũng sử dụng Linux Mint. Đây là phiên bản lịch sử, không đảm bảo phiên bản hiện tại. Dockerfile production từng dùng node:20-alpine.  
**3. Quá trình xây dựng ban đầu (Phase 1–6)**  
**Phase 1 — Chuẩn bị**  
Chọn kiến trúc 3 tầng: Flutter Web giao tiếp REST API Express, Express truy cập PostgreSQL. Render dùng cho hosting và database. Chuẩn bị môi trường Node, Flutter, Git, Docker.  
**Phase 2 — Database**  
PostgreSQL trên Render từng được tạo ở Oregon, phiên bản 18.6 theo ghi nhận thời điểm đó. Ban đầu sử dụng External Database URL để phát triển local, sau đó production dùng Internal Database URL. Từng sửa lỗi cấu hình URL có ký tự @ thừa sau tên database. TLS là yêu cầu kết nối Render.  
Các bảng ban đầu:  
- categories: danh mục.  
- products: sản phẩm, số lượng tồn kho, hỗ trợ xóa mềm.  
- inventory_transactions: lịch sử nhập/xuất.  
- schema_migrations: theo dõi migration.  
Migration, constraints, indexes, trigger và dữ liệu seed được triển khai. Không tự suy ra tên mọi cột hoặc SQL chính xác; đọc 001_init.sql để xác nhận. Dữ liệu mẫu được tạo bằng seed, không có bằng chứng sử dụng dataset bên ngoài.  
**Phase 3 — Backend**  
Các endpoint đã được ghi nhận:  
| | | |  
|-|-|-|  
| **Method** | **Endpoint** | **Chức năng** |   
| GET | /api/health | Kiểm tra ứng dụng/database |   
| GET | /api/categories | Danh sách danh mục |   
| POST | /api/categories | Tạo danh mục, tên duy nhất không phân biệt hoa thường |   
| GET | /api/products | Tìm kiếm, lọc, sắp xếp, phân trang |   
| GET | /api/products/:id | Chi tiết sản phẩm |   
| POST | /api/products | Tạo sản phẩm, quantity ban đầu bằng 0 |   
| PUT | /api/products/:id | Cập nhật sản phẩm |   
| DELETE | /api/products/:id | Xóa mềm |   
| POST | /api/inventory/transactions | Nhập/xuất kho nguyên tử |   
| GET | /api/inventory/transactions | Lịch sử giao dịch |   
| GET | /api/dashboard/summary | Tổng quan dashboard |   
   
Nhập/xuất sử dụng transaction và row lock để tránh xuất quá tồn kho đồng thời. Các lỗi từng ghi nhận: PRODUCT_NOT_FOUND, INSUFFICIENT_STOCK, FIELD_NOT_EDITABLE. Không sửa quantity tùy tiện qua API cập nhật sản phẩm nếu trái contract hiện tại.  
**Phase 4 — Flutter Web**  
Packages ban đầu: provider, go_router, http, intl, flutter_localizations, flutter_web_plugins. Kiến trúc gồm core/network/theme, models, services, providers, screens, widgets. AppShell responsive: sidebar từ 1024px, NavigationRail và drawer mobile theo thiết kế ban đầu. UI tiếng Việt, định dạng VND vi_VN.  
Màn hình: Dashboard, danh sách sản phẩm, chi tiết sản phẩm, danh mục, nhập/xuất kho và lịch sử. Có form thêm/sửa, tìm kiếm, lọc, phân trang. Flutter analyze từng 0 issues; test ban đầu 24/24; release build thành công.  
**Phase 5 — Tích hợp và kiểm thử**  
Backend local :3000, Flutter :8080, từng kết nối database Render trước khi tách dev DB. Kết quả lịch sử:  
| | |  
|-|-|  
| **Nhóm test** | **Kết quả báo cáo** |   
| Backend Vitest | 32/32 ở giai đoạn đầu, sau đó baseline 37/37 |   
| DB verify | 15/15 |   
| Backend smoke E2E | 10/10 |   
| Flutter | 27/27 (24 cũ + 3 responsive) |   
| API contract smoke | 7/7 |   
| CRUD/error E2E | 9/9 |   
| api_smoke_test.dart | 7/7 |   
| crud_smoke_test.dart | 2/2 |   
   
TC-01 Dashboard và TC-02 danh sách sản phẩm được báo PASS. TC-02 gồm search, clear, filter, sort, pagination, empty state. Không suy ra kết quả từng TC khác khi không có log.  
**Phase 6 — Deployment**  
Chọn single Render Web Service: Express phục vụ cả API /api/* và Flutter Web build tĩnh, cùng origin để tránh CORS. PostgreSQL Render cùng vùng Oregon. Dockerfile Node 20 Alpine. Flutter build trước rồi đưa build/web vào repository là phương án đã chọn; tránh build Flutter nặng trong container Render Free. SPA fallback cần thiết để reload route không lỗi.  
Production từng báo Live, /api/health HTTP 200 và database up. Lỗi SSL/TLS required từng được khắc phục bằng DATABASE_SSL=require. Biến môi trường production: DATABASE_URL, DATABASE_SSL=require, NODE_ENV=production, PORT theo Render. Không đưa giá trị thật vào Git.  
README tiếng Việt từng được chuẩn bị. Các góp ý: sửa thư mục chạy lệnh, hướng dẫn tạo DB local, tránh test production, sửa dòng cây thư mục trùng. Chưa xác nhận tất cả góp ý đã được áp dụng. Render Free có rủi ro sleep, tài nguyên hạn chế, thời hạn database; phải kiểm tra dashboard thực tế trước deploy. Từng có ảnh chụp lộ mật khẩu database; đã khuyến nghị rotate, chưa xác nhận đã rotate.  
**4. Phase 7 — Nâng cấp ảnh sản phẩm: quyết định ban đầu**  
MVP một ảnh mỗi sản phẩm. Thumbnail danh sách 48–56px, ảnh lớn trang chi tiết, placeholder, chọn ảnh và preview khi thêm/sửa, thay/xóa ảnh. Giữ nguyên dữ liệu và chức năng cũ. Đăng nhập, Google Login, phân quyền được hoãn.  
Ban đầu chọn Cloudinary lưu file, PostgreSQL lưu URL/public ID; không lưu file lâu dài trên filesystem Render. API ảnh tách riêng để giữ contract JSON CRUD. Bảo mật: MIME allowlist, magic bytes, từ chối SVG, giới hạn 5 MB, rate limit, kill switch mặc định tắt, admin key chỉ server-side. Không nhúng key trong Flutter Web.  
OpenCode từng được yêu cầu tạo hai tài liệu docs/PHASE7_PRODUCT_IMAGES_PLAN.md và docs/PHASE7_HANDOVER.md. Đã chuyển session khi context cao; tài liệu là nguồn bàn giao chính trong repository.  
**5. Tách database development**  
Trước Phase 7.1, chọn PostgreSQL Docker local thay vì test trên Render. Báo cáo setup:  
| | |  
|-|-|  
| **Hạng mục** | **Giá trị** |   
| Container | inventory-p7-postgres |   
| Image | postgres:16-alpine |   
| Restart policy | unless-stopped |   
| Bind | 127.0.0.1:5433 → container 5432 |   
| DB | inventory_phase7_dev |   
| User | inventory_p7 |   
| Volume data | inventory_p7_pgdata |   
| Volume TLS | inventory_p7_tls |   
| Local TLS | DATABASE_SSL=no-verify cho cert tự ký, không dùng trên production |   
   
Password random 48 ký tự hex, không được cung cấp trong chat. Container minikube có trước đó được báo không bị đụng tới. Backup .env cũ ngoài repo: ~/.config/inventory-env-backup/env.pre-phase7.20261118-131459, mode 600, byte-identical theo báo cáo. Không đọc/in nội dung backup. Render URL được thay bằng local URL trong backend/.env.  
Setup đã báo: migrate 001 thành công, seed 5 categories + 12 products + 24 transactions, consistency pass, db:verify 15/15, npm test 37/37. PostgreSQL 16.16 được báo trong verify. TLS cert ban đầu nằm ephemeral layer, sau đó chuyển sang volume riêng. Không truy cập production trong setup.  
Kiểm tra khi tiếp nhận: docker ps -a, git status --short --branch, xác minh hostname/port/database từ config nhưng che credentials. Không chạy migration/test nếu chưa chắc target là dev DB.  
**6. Phase 7.1 — Database và read-only imageUrl**  
OpenCode báo hoàn thành trên feature/product-images, tạo từ master @ 929e1d7, giữ hai tài liệu planning chưa commit. Không stash/reset/clean, không commit/push/merge/deploy.  
| | |  
|-|-|  
| **File** | **Thay đổi báo cáo** |   
| database/migrations/002_product_images.sql | Thêm nullable image_public_id VARCHAR(255), image_url TEXT, comments, IF NOT EXISTS |   
| backend/src/repositories/product.repository.js | PRODUCT_SELECT thêm p.image_url, INSERT/UPDATE không đổi |   
| backend/src/utils/serializers.js | toProduct trả imageUrl: row.image_url ?? null |   
| backend/tests/products.test.js | Test null mặc định ở list/detail, có metadata thì trả URL, xóa metadata thì null |   
   
Migration dev: skip 001/apply 002; chạy lại applied=0 skipped=2. DB verify 15/15 trước và sau test. Backend 38/38 (37 cũ + 1 mới), smoke 10/10, health database up. Test ghi/xóa metadata trực tiếp qua pool vì lúc đó chưa có endpoint upload. Backend dừng sau smoke, dữ liệu test được dọn. Không áp dụng migration production.  
**7. Phase 7.2 — API ảnh và Cloudinary mock**  
OpenCode báo code đã triển khai và kiểm tra lại qua HTTP thật trên dev DB; Cloudinary SDK được mock, không dùng credentials thật.  
Các file được nhìn thấy trong báo cáo:  
- backend/src/routes/product.routes.js: PUT và DELETE /api/products/:id/image.  
- backend/src/controllers/image.controller.js: dependency injection qua req.app.locals (pool, config, cloudinary).  
- backend/src/services/image.service.js: magic bytes JPEG/PNG/WebP, giới hạn kích thước, upload → DB → xóa ảnh cũ, compensating delete, DB-first removal.  
- backend/src/middleware/image-guard.js: kill switch và admin-key guard.  
Các yêu cầu đã thống nhất: upload mới trước, cập nhật DB thành công rồi xóa cũ; nếu DB fail, thử dọn ảnh mới. Khi xóa, tránh DB trỏ tới ảnh không tồn tại. Nếu xóa cloud thất bại, ghi nhận orphan để dọn sau; không khẳng định đã có durable cleanup queue. Thiếu credentials hoặc kill switch off không làm app crash. Migration production guard đã được yêu cầu, cần đọc code xác nhận chi tiết.  
Kết quả báo cáo:  
- npm test: 62/62 (38 cũ + 24 mới, offline mock).  
- npm run db:verify: 15/15.  
- Smoke E2E: 10/10, dọn records.  
- Default config: health enabled:false, PUT image 503 IMAGE_UPLOAD_DISABLED, GET products 200.  
- Enabled + admin key, thiếu Cloudinary credentials: không key/sai key 403; đúng key 503 IMAGE_NOT_CONFIGURED; GET list/detail 200.  
- Coverage: thiếu file, oversized 413, disguised/SVG 415, ba format hợp lệ, dimension rejection, upload/replace/remove, Cloudinary fail 502 DB untouched, DB fail compensating delete, orphan-tolerant deletion, missing/inactive product 404, rate limit 429, health flag.  
- Test key tạm không in/log/persist theo báo cáo. Handover cập nhật. Production không bị truy cập.  
**8. Phase 7.3 — Flutter Web Product Image UI**  
Báo cáo OpenCode do người dùng cung cấp: hoàn thành, branch đúng, không production access, không commit/push/merge/deploy, không secret trong Flutter.  
**File mới frontend**  
| | |  
|-|-|  
| **File (tương đối frontend/)** | **Vai trò** |   
| lib/widgets/product_image.dart | Image, placeholder, broken URL fallback, Cloudinary transforms |   
| lib/widgets/product_image_field.dart | Pick/replace/remove/preview-only |   
| lib/core/utils/image_validation.dart | Magic bytes, SVG rejection, 5 MB |   
| lib/core/utils/product_image_url.dart | Cloudinary f_auto,q_auto,w_* URLs |   
| lib/models/picked_image.dart | File local đã validate |   
| lib/models/health_status.dart | Health capability |   
| lib/services/image_picker_service.dart | Wrapper image_picker + validation |   
| test/product_image_test.dart | Test ảnh |   
| test/image_validation_test.dart | Test validation |   
| test/product_image_field_test.dart | Test field |   
| test/product_form_image_test.dart | Test form |   
   
File frontend sửa: pubspec.yaml/.lock (image_picker, http_parser, resolved offline), models/product.dart (imageUrl/hasImage), core/network/api_client.dart (putMultipart không credentials), core/network/api_exception.dart (10 mã lỗi ảnh tiếng Việt), services/product_service.dart, services/health_service.dart, providers/health_provider.dart, screens/products/product_form_dialog.dart, product_list_screen.dart, product_detail_screen.dart, widgets/product_table.dart, widgets/product_card.dart; models_test, widgets_test, api_client_test.  
Backend src/app.js thêm [https://res.cloudinary.com vào img-src/connect-src CSP; tests/security-headers.test.js cập nhật regression. Docs phase 7 cập nhật. frontend/build/web/* tracked được refresh bởi release build, chưa commit theo báo cáo.](https://res.cloudinary.com "https://res.cloudinary.com")  
**UI báo cáo**  
- Desktop list: thumbnail 48×48 bo góc trong cột Sản phẩm cạnh tên/mô tả; placeholder xám. Search/filter/sort/pagination giữ nguyên.  
- Mobile card: 52×52 bên trái tên/danh mục; breakpoint giữ nguyên.  
- Detail: card Ảnh sản phẩm, ảnh 300×300 hoặc 220×220 màn hẹp, placeholder/broken-image icon + tooltip.  
- Form: preview 112×112, Chọn ảnh/Đổi ảnh, Bỏ ảnh đã chọn, Xóa ảnh, Hoàn tác xóa, lỗi inline.  
- Khi health imageUpload.enabled=false: badge Chỉ xem trước, thông báo khóa, disable remove, không gửi upload. Khi enabled dev: thông báo ảnh sẽ tải lên khi lưu.  
- UI tiếng Việt. Detail chỉ hiển thị, thao tác ảnh ở create/edit.  
**Test báo cáo**  
| | |  
|-|-|  
| **Kiểm tra** | **Kết quả** |   
| flutter analyze | 0 issues |   
| flutter test | 58/58 (27 cũ + 31 mới) |   
| flutter build web --release | Thành công, Wasm dry run OK |   
| backend npm test | 63/63 (62 cũ + 1 CSP) |   
| backend smoke | 10/10 |   
| Live health/CSP | enabled:false, CSP có Cloudinary |   
   
Test cover ảnh có/không, broken URL, selection/preview, disabled mutation, không gửi x-admin-key trong multipart. **Không có browser screenshot/visual verification ở session OpenCode này.** Cloudinary thật chưa được thử. Nếu chỉ bật flag production mà vẫn yêu cầu admin key, Flutter không có key sẽ nhận 403; flag không phải quyền xác thực.  
**9. Chuyển sang Codex và UI/UX**  
Đã hướng dẫn dùng Codex trong cùng thư mục local, không clone lại vì code OpenCode chưa commit/push. Dừng OpenCode trước khi Codex chỉnh file. Đọc README, docs phase 7, AGENTS.md nếu có, kiểm tra source thay vì tin mù quáng báo cáo.  
Đã soạn prompt audit toàn bộ code, security, concurrency, orphan assets, migration, state management, test và UI/UX. Đề xuất tài liệu docs/PHASE7_CODE_REVIEW.md, docs/UI_UX_AUDIT.md, docs/UI_UX_UPGRADE_PLAN.md. Chưa có báo cáo xác nhận ba file này đã được tạo.  
Các hướng UI/UX từng đề xuất: tận dụng chiều rộng bảng (trước đó có khoảng trắng lớn), dashboard KPI, low-stock, typography/màu/spacing, sidebar, table/card responsive, form, detail, loading/empty/error states, accessibility, keyboard, tiếng Việt. Viewport đề xuất 1920×1080, 1440×900, 1024×768, 768×1024, 390×844. Đây là hướng audit, không phải danh sách lỗi đã xác minh.  
Người dùng sau đó nói giao diện tạm ổn. Không có báo cáo chi tiết các file redesign hay test sau audit. Ưu tiên hiện tại là chức năng ảnh thật và dữ liệu demo, không tiếp tục redesign vô hạn.  
**10. Diễn biến mới nhất: PostgreSQL thay Cloudinary**  
Codex hỏi lựa chọn nơi lưu nội dung ảnh: Cloudinary + metadata PostgreSQL hoặc file ảnh trực tiếp trong PostgreSQL. Ban đầu ChatGPT khuyên Cloudinary, sau đó người dùng hỏi nguồn dữ liệu cũ và quyết định dùng PostgreSQL để giảm cấu hình.  
Ảnh chụp báo cáo Codex cho biết:  
- Branch vẫn feature/product-images.  
- 12 sản phẩm mẫu trong dev DB chưa có ảnh tại thời điểm báo cáo.  
- Luồng chọn, preview, upload sau tạo/sửa, thay/xóa đã có trong source.  
- backend/.env đang đặt IMAGE_STORAGE=database.  
- Chưa có ba giá trị Cloudinary, chưa kiểm thử Cloudinary thật.  
- Codex nhắc bảng ảnh PostgreSQL đã tạo trước đó và đề xuất giữ bảng để không mất dữ liệu khi đổi provider.  
- Codex đề xuất cơ chế local không admin key từ loopback trong development; production không dùng cách đó.  
- Lượt báo cáo đó không truy cập production, không sửa mã.  
**Không suy ra tên bảng, migration, cột BYTEA hay test PostgreSQL image storage đã hoàn thành.** Phải kiểm tra repository thực tế. Có thể đã có code bổ sung sau Phase 7.3 nhưng chưa có diff/test report đầy đủ trong chat.  
Quyết định cuối: IMAGE_STORAGE=database là hướng chính. Không cần tài khoản Cloudinary. Có thể giữ provider Cloudinary tùy chọn nếu không gây phụ thuộc bắt buộc. Không xóa bảng/cột/migration cũ tùy tiện.  
**11. Yêu cầu triển khai PostgreSQL image storage đã gửi/soạn cho Codex**  
Đây là kế hoạch được người dùng chọn, chưa phải báo cáo hoàn thành.  
**11.1 Schema và API**  
- Kiểm tra cơ chế database provider hiện có, tái sử dụng code.  
- Ưu tiên BYTEA trong bảng riêng liên kết product (ví dụ product_images nếu chưa có), một ảnh/sản phẩm, metadata MIME, size, timestamps. Tên bảng/cột chính xác do source quyết định.  
- Không lưu Base64 trong products; không trả binary trong list API.  
- Giữ imageUrl tương thích; URL endpoint riêng, ưu tiên same-origin hoặc dùng API base đúng khi local tách cổng.  
- GET/PUT/DELETE /api/products/:id/image phục vụ/ghi/xóa ảnh. GET trả MIME phù hợp, 404 nếu không có ảnh hoặc sản phẩm không hợp lệ.  
- Validate JPEG/PNG/WebP, magic bytes, SVG reject, 5 MB đầu vào, giới hạn pixel, tối ưu khoảng 100–300 KB nếu chất lượng cho phép. Kiểm tra decoder thực sự nếu cần, tránh chỉ tin MIME.  
- Transaction khi cần, cache headers và invalidation sau thay ảnh, không làm nặng list API. Kiểm tra CSP và lỗi tải ảnh.  
**11.2 Dữ liệu demo và GitHub**  
- Kiểm tra 12 SKU/tên thực tế, không bịa tên sản phẩm.  
- Chuẩn bị ảnh phù hợp có quyền phân phối lại hoặc tự tạo, ghi nguồn/giấy phép nếu cần.  
- Đưa file ảnh tối ưu vào database/seed-assets/products/ hoặc cấu trúc tương đương.  
- Seed ảnh riêng theo SKU, chạy lại idempotent, không tạo trùng sản phẩm, không ghi đè ảnh người dùng tự upload, không xóa dữ liệu hiện tại.  
- Clone GitHub + migration + seed phải tái tạo đủ ảnh mà không cần Cloudinary/API key. Clone code đơn thuần không tự mang theo dữ liệu DB đang chạy.  
- README và .env.example cập nhật hướng dẫn, không secrets, không absolute path cá nhân.  
**11.3 Flutter**  
Giữ UI hiện tại, thumbnail/detail, preview, upload thật khi lưu, replace/delete, progress, lỗi rõ ràng, reload vẫn có ảnh. Nếu tạo sản phẩm thành công nhưng ảnh fail, thông báo partial success và retry upload theo ID đã tạo, không tạo trùng sản phẩm. Không báo thành công chỉ vì preview hiện. Kiểm tra desktop/mobile.  
**11.4 Bảo mật**  
- Không nhúng admin key hoặc secret vào Flutter Web, localStorage, build artifacts.  
- Local demo có thể dùng cơ chế development-only nhưng phải bind local, kiểm tra môi trường và remote address thực sự; không tin header proxy tùy ý. Kiểm tra CORS/origin và nguy cơ request từ website khác tới localhost.  
- Production mặc định fail closed; không cho upload công khai không xác thực. Đề xuất cơ chế quản trị tối thiểu và chờ người dùng duyệt. Chưa yêu cầu đăng ký, Google Login hay phân quyền phức tạp.  
- Kiểm tra cả API CRUD cũ nếu đang public; không tuyên bố hệ thống production an toàn toàn diện chỉ vì endpoint ảnh có guard.  
**11.5 Test và tài liệu**  
Kiểm thử ảnh thật vào PostgreSQL, GET ảnh, replace/delete, create/edit, reload, restart backend, seed chạy nhiều lần, invalid/oversized, authorization, desktop/mobile, regression chức năng cũ. Chạy npm test, npm run db:verify, npm run smoke, flutter analyze, flutter test, flutter build web --release. Nếu browser có sẵn, chạy E2E thật và screenshot; nếu không, ghi chưa kiểm tra.  
Cập nhật README, docs/PHASE7_HANDOVER.md, docs/PHASE7_PRODUCT_IMAGES_PLAN.md; đề xuất tạo docs/POSTGRESQL_IMAGE_STORAGE.md mô tả schema/API/seed/local/Render/dung lượng/backup/security. Chưa xác nhận các tài liệu mới tồn tại.  
**12. Dung lượng và triển khai Render**  
Ước tính nếu ảnh trung bình 200 KB: 12 ảnh ≈ 2,4 MB; 100 ≈ 20 MB; 500 ≈ 100 MB; 1000 ≈ 200 MB. Chỉ là ước tính payload, chưa tính overhead, TOAST, indexes, dữ liệu nghiệp vụ, WAL, backup. Chưa đo dung lượng thật. Kiểm tra giới hạn plan Render thực tế trước deploy.  
Ảnh trong PostgreSQL tồn tại qua restart/redeploy backend nếu DB vẫn tồn tại. Không dùng filesystem ephemeral để lưu lâu dài. DB bị xóa/hết hạn thì ảnh cũng mất nếu không backup. Cần backup cả nội dung BYTEA và metadata; kiểm tra restore.  
Quy trình dự kiến (chưa thực hiện cho bản nâng cấp):  
1. Xác minh code/test dev, kiểm tra diff và secrets.  
2. Kiểm tra release build mới nhất, Dockerfile, SPA fallback, API URL và CSP.  
3. Xác minh Render service/database còn hoạt động, quota, region, TLS.  
4. Xin duyệt commit/push/merge; không tự động merge master vì có thể trigger deploy.  
5. Backup production và xác minh khả năng restore; lập thứ tự migration/deploy tương thích, xin duyệt riêng trước chạy migration/seed.  
6. Cấu hình IMAGE_STORAGE=database nếu source xác nhận hỗ trợ; production upload flag giữ off đến khi có xác thực phù hợp. DATABASE_SSL=require, NODE_ENV=production, DATABASE_URL thật chỉ trong Render env.  
7. Seed ảnh production theo SKU nếu được duyệt, không ghi đè dữ liệu thật.  
8. Deploy, kiểm tra health, CRUD, ảnh list/detail, reload, mobile, logs. Upload production chỉ test khi được cấp quyền hợp lệ.  
9. Chuẩn bị rollback app và DB tương thích; không tự drop cột/bảng khi rollback.  
**13. Hướng dẫn chạy local cho thành viên (khung, phải đối chiếu README)**  
git clone https://github.com/Truong-Cong-Tien-Dat/inventory-management-cloud.git  
 cd inventory-management-cloud  
 # Nếu feature đã được push nhưng chưa merge:  
 git checkout feature/product-images  
   
Hiện chưa xác nhận nhánh feature đã push. Thành viên clone không nhận được thay đổi chưa commit trên máy người dùng. Nếu đang tiếp nhận bằng Codex trên cùng máy, mở thư mục hiện tại thay vì clone lại.  
- Tạo PostgreSQL local/Docker riêng, không dùng production cho test. Cấu hình backend/.env theo .env.example, dùng credentials riêng. Không copy secret từ backup production.  
- Trong backend, kiểm tra package.json và README trước khi chạy npm ci, npm run db:migrate, npm run db:seed, npm run db:verify, npm test, npm run smoke. Tên lệnh seed ảnh mới chưa được xác nhận; không tự bịa.  
- Khởi động backend theo script thực tế trong package.json. Kiểm tra /api/health.  
- Trong frontend, flutter pub get, flutter analyze, flutter test, flutter build web --release. Lệnh chạy local và tham số API base phải đọc README/source; cổng từng dùng 8080.  
- Chạy seed ảnh sau seed sản phẩm nếu script đã được triển khai. Kiểm tra đủ 12 ảnh và reload.  
**14. Bảng trạng thái cuối cùng**  
| | |  
|-|-|  
| **Công việc** | **Trạng thái tại thời điểm tổng hợp** |   
| Chức năng quản lý kho cơ bản | Đã triển khai theo lịch sử |   
| Render bản cũ | Từng Live; hiện trạng chưa kiểm tra |   
| Dev DB Docker | Báo hoàn thành |   
| Phase 7.1 | Báo hoàn thành 38/38 backend |   
| Phase 7.2 | Báo hoàn thành 62/62 backend, Cloudinary mock |   
| Phase 7.3 | Báo hoàn thành 58/58 Flutter, 63/63 backend |   
| UI/UX sau Codex | Người dùng nói tạm ổn; không có diff/test chi tiết |   
| Database image provider | Codex báo có cấu hình/code; cần xác minh |   
| 12 ảnh mẫu | Chưa có tại báo cáo Codex gần nhất |   
| Upload PostgreSQL thật E2E | Chưa có báo cáo xác nhận |   
| Seed ảnh idempotent | Yêu cầu, chưa xác nhận hoàn thành |   
| Browser E2E sau đổi provider | Chưa xác nhận |   
| Production auth upload | Chưa hoàn thành/xác nhận |   
| Cloudinary thật | Chưa test, không còn bắt buộc theo quyết định mới |   
| Migration/seed production bản mới | Chưa được duyệt/xác nhận |   
| Commit/push/merge/deploy bản mới | Chưa có xác nhận; kiểm tra Git thực tế |   
   
**15. Prompt tiếp nhận dành cho AI mới**  
Sao chép phần sau vào Codex/OpenCode/ChatGPT mới cùng tài liệu này:  
*Tôi đang tiếp tục đồ án Inventory Management System dùng Flutter Web, Node.js/Express, PostgreSQL, Docker và Render. Đọc tài liệu bàn giao này, README.md, AGENTS.md nếu có, docs/PHASE7_HANDOVER.md và docs/PHASE7_PRODUCT_IMAGES_PLAN.md. * *Kiểm tra source thực tế, git status, branch feature/product-images, các migration, package scripts và cấu hình dev đã che secret. Không tin tuyệt đối các báo cáo lịch sử. Quyết định mới nhất là dùng PostgreSQL lưu nội dung ảnh, không bắt buộc Cloudinary. U* *I/UX đã tạm ổn, ưu tiên hoàn thiện chức năng. Kiểm tra IMAGE_STORAGE=database và bảng ảnh hiện có, xác định phần đã hoàn thành và còn thiếu. Mục tiêu: 12 sản phẩm mẫu có ảnh, seed theo SKU không ghi đè ảnh người dùng, clone GitHub tái tạo được demo, upload* */thay/xóa thật, reload/restart vẫn có ảnh. Giữ chức năng cũ và bảo mật. Chỉ dùng inventory_phase7_dev tại localhost:5433. Không đọc/in secrets, không reset/stash/clean, không truy cập production, không commit/push/merge/deploy nếu chưa được duyệt. Không nh* *úng admin key vào Flutter. Không bật upload production công khai. Báo cáo bằng tiếng Việt những gì xác minh được, những gì chưa kiểm tra, các bước còn lại và đề xuất tiếp theo. Nếu cần xác thực production hoặc migration phá hủy dữ liệu, dừng hỏi tôi trước.*  
**16. Quy tắc làm việc tiếp theo**  
Người dùng thích hướng dẫn từng bước, prompt có thể copy vào agent, báo cáo tiếng Việt, kiểm tra kết quả trước khi chuyển phase. Khi context gần đầy, cập nhật handover trong repo rồi chuyển session. Không để hai agent sửa cùng lúc. Không mở rộng tính năng ngoài yêu cầu khi chưa duyệt. Không gọi kế hoạch là kết quả đã hoàn thành. Mọi số test phải gắn với thời điểm và môi trường chạy; test mock không thay thế upload thật. Không tự động deploy.  
**Bước tiếp theo thực tế:** kiểm tra Codex đã thực thi prompt PostgreSQL hay chưa, lấy báo cáo/diff mới nhất. Nếu chưa, triển khai phần còn thiếu trên dev DB; nếu đã làm, audit và kiểm thử thật trước khi chuẩn bị GitHub/Render. Không cần đăng ký Cloudinary theo quyết định hiện tại.  
