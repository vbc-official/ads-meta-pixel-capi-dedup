import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
