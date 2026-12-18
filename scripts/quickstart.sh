#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="129"
SKILL_SLUG="ads-meta-pixel-capi-dedup"
REPO_URL="https://github.com/vbc-official/ads-meta-pixel-capi-dedup.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Nền tảng Website / Landing Page" "Shopify, WordPress/WooCommerce, Haravan, Sapo, Ladipage hoặc Web tự code (Next.js/React/PHP)."
  printf '  - %s: %s\n' "Hạ tầng Tracking hiện có" "Google Tag Manager (Web + Server Container), Stape.io, hoặc tích hợp trực tiếp qua API/Webhook."
  printf '  - %s: %s\n' "Danh sách sự kiện cần theo dõi" "PageView, ViewContent, AddToCart, InitiateCheckout, Lead, Purchase (kèm currency và value)."
  printf '  - %s: %s\n' "Trạng thái Events Manager hiện tại" "Pixel ID, điểm EMQ hiện tại của từng sự kiện và cảnh báo lỗi trong tab Diagnostics."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Tài liệu sơ đồ luồng sự kiện Browser Pixel + Server CAPI kèm cơ chế truyền event_id."
  printf '%s\n' "2. [ ] Bảng ánh xạ tham số (Parameter Mapping) cho từng sự kiện chuẩn (PageView, ViewContent, AddToCart, Lead, Purchase)."
  printf '%s\n' "3. [ ] Ảnh/Báo cáo kết quả Test Events xác nhận trạng thái Deduplicated cho mọi sự kiện."
  printf '%s\n' "4. [ ] Checklist kiểm tra điểm EMQ >= 6.0 và không còn lỗi đỏ trong Diagnostics."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Kiểm tra hiện trạng Pixel và Verify Domain trong Business Manager"
  printf '   - %s\n' "Xác minh tên miền (Domain Verification) qua bản ghi DNS TXT trong Meta Business Settings."
  printf '   - %s\n' "Kiểm tra Meta Events Manager (tab Overview & Diagnostics) để phát hiện sự kiện bị thiếu tham số giá trị (value/currency) hoặc thiếu fbp/fbc."
  printf '%s\n' "2. Triển khai phát sinh event_id duy nhất dùng chung cho Browser và Server"
  printf '   - %s\n' "Tạo mã event_id duy nhất (UUID v4 hoặc chuỗi kết hợp timestamp + random/order_id) ngay tại thời điểm hành động xảy ra trên trình duyệt hoặc GTM."
  printf '   - %s\n' "Truyền cùng một event_id và event_name này vào cả thẻ Meta Pixel (trình duyệt) lẫn payload gửi lên Server-side GTM / CAPI Endpoint."
  printf '%s\n' "3. Tối ưu tham số khách hàng (Customer Information) để đạt EMQ >= 6.0"
  printf '   - %s\n' "Bắt buộc truyền fbp (_fbp cookie), fbc (_fbc cookie hoặc tạo từ fbclid trên URL), client_ip_address và client_user_agent cho mọi sự kiện."
  printf '   - %s\n' "Với sự kiện Lead và Purchase, thu thập và chuẩn hóa trước khi băm SHA-256: email (em - chữ thường, bỏ khoảng trắng), số điện thoại (ph - kèm mã quốc gia 84, bỏ số 0 đầu), họ tên (fn, ln), external_id."
  printf '%s\n' "4. Kiểm thử khử trùng lặp bằng Test Events Tool"
  printf '   - %s\n' "Mở tab Test Events trong Events Manager, thực hiện 1 luồng đặt hàng/điền form thử nghiệm từ trình duyệt."
  printf '   - %s\n' "Xác nhận cả 2 dòng Browser và Server đều xuất hiện cùng event_id và cột Status hiển thị 'Deduplicated' (1 sự kiện được giữ, 1 sự kiện được khử trùng)."
  printf '%s\n' "5. Thiết lập giám sát EMQ và đối soát định kỳ"
  printf '   - %s\n' "Kiểm tra điểm EMQ sau 48-72 giờ thu thập dữ liệu, đảm bảo Purchase/Lead đạt >= 6.0/10 (lý tưởng >= 7.5)."
  printf '   - %s\n' "Đối soát tổng số Purchase trên Events Manager với tổng đơn hàng từ kênh Meta trong CRM hàng tuần."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Điều kiện Deduplication thành công: (Browser event_name == Server event_name) AND (Browser event_id == Server event_id) trong vòng 48 giờ."
  printf '  * %s\n' "Chuẩn định dạng SĐT Việt Nam trước khi hash SHA-256: '0912345678' -> '84912345678' (chỉ giữ chữ số, có mã vùng, không dấu '+')."
  printf '  * %s\n' "Ngưỡng EMQ (Event Match Quality) mục tiêu: ViewContent/AddToCart >= 5.0; Lead/Purchase >= 6.0 (khuyến nghị 7.5-9.0)."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
