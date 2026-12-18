---
name: ads-meta-pixel-capi-dedup
description: >-
  Kích hoạt khi: Số đơn hàng ghi nhận trên Meta Ads Manager bị thiếu 20%-40% so với thực tế trên Website/CRM do trình duyệt Safari/iOS chặn cookie. Hướng dẫn thiết lập song song Meta Pixel (Browser) và Conversions API (Server-side) kèm cơ chế khử trùng lặp (Deduplication) bằng event_id và tối ưu Event Match Quality (EMQ >= 6.0) trong bối cảnh chặn cookie iOS. Đầu ra: Tài liệu sơ đồ luồng sự kiện Browser Pixel + Server CAPI kèm cơ chế truyền event_id.
---

# Cấu hình Meta Pixel + Conversions API khử trùng event_id (EMQ >= 6.0)

> **Nhóm chuyên môn:** Quảng cáo Trả phí Đa kênh (Paid Ads & Growth) | **Repository:** `vbc-official/ads-meta-pixel-capi-dedup`

## 1. Khi nào kích hoạt
- Số đơn hàng ghi nhận trên Meta Ads Manager bị thiếu 20%-40% so với thực tế trên Website/CRM do trình duyệt Safari/iOS chặn cookie.
- Tài khoản báo lỗi trùng lặp sự kiện (Duplicate Events) khiến số Purchase hoặc Lead bị đếm gấp đôi (Pixel + Server không khớp event_id).
- Chỉ số Event Match Quality (EMQ) của sự kiện Purchase/Lead dưới 6.0 làm giảm hiệu quả tối ưu của thuật toán Meta.

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Tài liệu kỹ thuật Meta Conversions API (CAPI) & Event Deduplication (khớp event_name và event_id trong cửa sổ 48 giờ).
- Chuẩn băm dữ liệu người dùng (SHA-256 Hashing) cho Customer Information Parameters (em, ph, fn, ln, external_id, fbp, fbc).
- Luật Bảo vệ dữ liệu cá nhân 91/2025/QH15 & Nghị định 356/2025/NĐ-CP về việc thu thập và truyền tải dữ liệu hành vi có sự đồng ý của người dùng.

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Nền tảng Website / Landing Page** | Shopify, WordPress/WooCommerce, Haravan, Sapo, Ladipage hoặc Web tự code (Next.js/React/PHP). |
| **Hạ tầng Tracking hiện có** | Google Tag Manager (Web + Server Container), Stape.io, hoặc tích hợp trực tiếp qua API/Webhook. |
| **Danh sách sự kiện cần theo dõi** | PageView, ViewContent, AddToCart, InitiateCheckout, Lead, Purchase (kèm currency và value). |
| **Trạng thái Events Manager hiện tại** | Pixel ID, điểm EMQ hiện tại của từng sự kiện và cảnh báo lỗi trong tab Diagnostics. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Kiểm tra hiện trạng Pixel và Verify Domain trong Business Manager
  - Xác minh tên miền (Domain Verification) qua bản ghi DNS TXT trong Meta Business Settings.
  - Kiểm tra Meta Events Manager (tab Overview & Diagnostics) để phát hiện sự kiện bị thiếu tham số giá trị (value/currency) hoặc thiếu fbp/fbc.

### Bước 2: Triển khai phát sinh event_id duy nhất dùng chung cho Browser và Server
  - Tạo mã event_id duy nhất (UUID v4 hoặc chuỗi kết hợp timestamp + random/order_id) ngay tại thời điểm hành động xảy ra trên trình duyệt hoặc GTM.
  - Truyền cùng một event_id và event_name này vào cả thẻ Meta Pixel (trình duyệt) lẫn payload gửi lên Server-side GTM / CAPI Endpoint.

### Bước 3: Tối ưu tham số khách hàng (Customer Information) để đạt EMQ >= 6.0
  - Bắt buộc truyền fbp (_fbp cookie), fbc (_fbc cookie hoặc tạo từ fbclid trên URL), client_ip_address và client_user_agent cho mọi sự kiện.
  - Với sự kiện Lead và Purchase, thu thập và chuẩn hóa trước khi băm SHA-256: email (em - chữ thường, bỏ khoảng trắng), số điện thoại (ph - kèm mã quốc gia 84, bỏ số 0 đầu), họ tên (fn, ln), external_id.

### Bước 4: Kiểm thử khử trùng lặp bằng Test Events Tool
  - Mở tab Test Events trong Events Manager, thực hiện 1 luồng đặt hàng/điền form thử nghiệm từ trình duyệt.
  - Xác nhận cả 2 dòng Browser và Server đều xuất hiện cùng event_id và cột Status hiển thị 'Deduplicated' (1 sự kiện được giữ, 1 sự kiện được khử trùng).

### Bước 5: Thiết lập giám sát EMQ và đối soát định kỳ
  - Kiểm tra điểm EMQ sau 48-72 giờ thu thập dữ liệu, đảm bảo Purchase/Lead đạt >= 6.0/10 (lý tưởng >= 7.5).
  - Đối soát tổng số Purchase trên Events Manager với tổng đơn hàng từ kênh Meta trong CRM hàng tuần.

## 5. Công thức & Quy tắc kiểm soát
- Điều kiện Deduplication thành công: (Browser event_name == Server event_name) AND (Browser event_id == Server event_id) trong vòng 48 giờ.
- Chuẩn định dạng SĐT Việt Nam trước khi hash SHA-256: '0912345678' -> '84912345678' (chỉ giữ chữ số, có mã vùng, không dấu '+').
- Ngưỡng EMQ (Event Match Quality) mục tiêu: ViewContent/AddToCart >= 5.0; Lead/Purchase >= 6.0 (khuyến nghị 7.5-9.0).

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Bật cả Pixel và CAPI nhưng mỗi bên tự sinh event_id khác nhau, làm số chuyển đổi báo cáo bị nhân đôi (200%).
- [!] Gửi email/SĐT chưa chuẩn hóa (còn dấu cách, chữ hoa, hoặc chưa hash SHA-256 khi gọi API trực tiếp) khiến Meta từ chối khớp.
- [!] Quên truyền tham số fbc (lấy từ fbclid trên URL khi khách bấm quảng cáo) làm giảm mạnh tỷ lệ quy đổi chính xác.

### Checklist đầu ra bắt buộc
- [ ] Tài liệu sơ đồ luồng sự kiện Browser Pixel + Server CAPI kèm cơ chế truyền event_id.
- [ ] Bảng ánh xạ tham số (Parameter Mapping) cho từng sự kiện chuẩn (PageView, ViewContent, AddToCart, Lead, Purchase).
- [ ] Ảnh/Báo cáo kết quả Test Events xác nhận trạng thái Deduplicated cho mọi sự kiện.
- [ ] Checklist kiểm tra điểm EMQ >= 6.0 và không còn lỗi đỏ trong Diagnostics.
