#!/usr/bin/env python3
"""Python runner and input validator for ads-meta-pixel-capi-dedup."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "129",
  "slug": "ads-meta-pixel-capi-dedup",
  "title": "Cấu hình Meta Pixel + Conversions API khử trùng event_id (EMQ >= 6.0)",
  "description": "Hướng dẫn thiết lập song song Meta Pixel (Browser) và Conversions API (Server-side) kèm cơ chế khử trùng lặp (Deduplication) bằng event_id và tối ưu Event Match Quality (EMQ >= 6.0) trong bối cảnh chặn cookie iOS.",
  "category": "Quảng cáo Trả phí Đa kênh (Paid Ads & Growth)",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Nền tảng Website / Landing Page",
      "detail": "Shopify, WordPress/WooCommerce, Haravan, Sapo, Ladipage hoặc Web tự code (Next.js/React/PHP)."
    },
    {
      "field": "Hạ tầng Tracking hiện có",
      "detail": "Google Tag Manager (Web + Server Container), Stape.io, hoặc tích hợp trực tiếp qua API/Webhook."
    },
    {
      "field": "Danh sách sự kiện cần theo dõi",
      "detail": "PageView, ViewContent, AddToCart, InitiateCheckout, Lead, Purchase (kèm currency và value)."
    },
    {
      "field": "Trạng thái Events Manager hiện tại",
      "detail": "Pixel ID, điểm EMQ hiện tại của từng sự kiện và cảnh báo lỗi trong tab Diagnostics."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm tra hiện trạng Pixel và Verify Domain trong Business Manager",
      "actions": [
        "Xác minh tên miền (Domain Verification) qua bản ghi DNS TXT trong Meta Business Settings.",
        "Kiểm tra Meta Events Manager (tab Overview & Diagnostics) để phát hiện sự kiện bị thiếu tham số giá trị (value/currency) hoặc thiếu fbp/fbc."
      ]
    },
    {
      "stepTitle": "Triển khai phát sinh event_id duy nhất dùng chung cho Browser và Server",
      "actions": [
        "Tạo mã event_id duy nhất (UUID v4 hoặc chuỗi kết hợp timestamp + random/order_id) ngay tại thời điểm hành động xảy ra trên trình duyệt hoặc GTM.",
        "Truyền cùng một event_id và event_name này vào cả thẻ Meta Pixel (trình duyệt) lẫn payload gửi lên Server-side GTM / CAPI Endpoint."
      ]
    },
    {
      "stepTitle": "Tối ưu tham số khách hàng (Customer Information) để đạt EMQ >= 6.0",
      "actions": [
        "Bắt buộc truyền fbp (_fbp cookie), fbc (_fbc cookie hoặc tạo từ fbclid trên URL), client_ip_address và client_user_agent cho mọi sự kiện.",
        "Với sự kiện Lead và Purchase, thu thập và chuẩn hóa trước khi băm SHA-256: email (em - chữ thường, bỏ khoảng trắng), số điện thoại (ph - kèm mã quốc gia 84, bỏ số 0 đầu), họ tên (fn, ln), external_id."
      ]
    },
    {
      "stepTitle": "Kiểm thử khử trùng lặp bằng Test Events Tool",
      "actions": [
        "Mở tab Test Events trong Events Manager, thực hiện 1 luồng đặt hàng/điền form thử nghiệm từ trình duyệt.",
        "Xác nhận cả 2 dòng Browser và Server đều xuất hiện cùng event_id và cột Status hiển thị 'Deduplicated' (1 sự kiện được giữ, 1 sự kiện được khử trùng)."
      ]
    },
    {
      "stepTitle": "Thiết lập giám sát EMQ và đối soát định kỳ",
      "actions": [
        "Kiểm tra điểm EMQ sau 48-72 giờ thu thập dữ liệu, đảm bảo Purchase/Lead đạt >= 6.0/10 (lý tưởng >= 7.5).",
        "Đối soát tổng số Purchase trên Events Manager với tổng đơn hàng từ kênh Meta trong CRM hàng tuần."
      ]
    }
  ],
  "rules": [
    "Điều kiện Deduplication thành công: (Browser event_name == Server event_name) AND (Browser event_id == Server event_id) trong vòng 48 giờ.",
    "Chuẩn định dạng SĐT Việt Nam trước khi hash SHA-256: '0912345678' -> '84912345678' (chỉ giữ chữ số, có mã vùng, không dấu '+').",
    "Ngưỡng EMQ (Event Match Quality) mục tiêu: ViewContent/AddToCart >= 5.0; Lead/Purchase >= 6.0 (khuyến nghị 7.5-9.0)."
  ],
  "pitfalls": [
    "Bật cả Pixel và CAPI nhưng mỗi bên tự sinh event_id khác nhau, làm số chuyển đổi báo cáo bị nhân đôi (200%).",
    "Gửi email/SĐT chưa chuẩn hóa (còn dấu cách, chữ hoa, hoặc chưa hash SHA-256 khi gọi API trực tiếp) khiến Meta từ chối khớp.",
    "Quên truyền tham số fbc (lấy từ fbclid trên URL khi khách bấm quảng cáo) làm giảm mạnh tỷ lệ quy đổi chính xác."
  ],
  "checklist": [
    "Tài liệu sơ đồ luồng sự kiện Browser Pixel + Server CAPI kèm cơ chế truyền event_id.",
    "Bảng ánh xạ tham số (Parameter Mapping) cho từng sự kiện chuẩn (PageView, ViewContent, AddToCart, Lead, Purchase).",
    "Ảnh/Báo cáo kết quả Test Events xác nhận trạng thái Deduplicated cho mọi sự kiện.",
    "Checklist kiểm tra điểm EMQ >= 6.0 và không còn lỗi đỏ trong Diagnostics."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
