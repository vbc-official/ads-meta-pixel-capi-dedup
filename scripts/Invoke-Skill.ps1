<#
.SYNOPSIS
PowerShell runner for standalone skill repository ads-meta-pixel-capi-dedup.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/ads-meta-pixel-capi-dedup'
)

$ErrorActionPreference = 'Stop'
$SkillId = '129'
$SkillSlug = 'ads-meta-pixel-capi-dedup'
$RepoUrl = 'https://github.com/vbc-official/ads-meta-pixel-capi-dedup.git'

$RequiredInputs = @(
    @{ Field = 'Nền tảng Website / Landing Page'; Detail = 'Shopify, WordPress/WooCommerce, Haravan, Sapo, Ladipage hoặc Web tự code (Next.js/React/PHP).' },
    @{ Field = 'Hạ tầng Tracking hiện có'; Detail = 'Google Tag Manager (Web + Server Container), Stape.io, hoặc tích hợp trực tiếp qua API/Webhook.' },
    @{ Field = 'Danh sách sự kiện cần theo dõi'; Detail = 'PageView, ViewContent, AddToCart, InitiateCheckout, Lead, Purchase (kèm currency và value).' },
    @{ Field = 'Trạng thái Events Manager hiện tại'; Detail = 'Pixel ID, điểm EMQ hiện tại của từng sự kiện và cảnh báo lỗi trong tab Diagnostics.' }
)
$Checklist = @(
    'Tài liệu sơ đồ luồng sự kiện Browser Pixel + Server CAPI kèm cơ chế truyền event_id.',
    'Bảng ánh xạ tham số (Parameter Mapping) cho từng sự kiện chuẩn (PageView, ViewContent, AddToCart, Lead, Purchase).',
    'Ảnh/Báo cáo kết quả Test Events xác nhận trạng thái Deduplicated cho mọi sự kiện.',
    'Checklist kiểm tra điểm EMQ >= 6.0 và không còn lỗi đỏ trong Diagnostics.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Cấu hình Meta Pixel + Conversions API khử trùng event_id (EMQ >= 6.0)'
            Category = 'Quảng cáo Trả phí Đa kênh (Paid Ads & Growth)'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
