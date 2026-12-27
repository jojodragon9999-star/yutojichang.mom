<#
.SYNOPSIS
  悠兔 YOUTU IndexNow URL 提交工具（Windows PowerShell 默认版）
.DESCRIPTION
  默认以预演模式（Dry-Run）运行，从站点 sitemap.xml 读取并去重 URL。
  仅在传入 -Submit 参数、且核对正式域名与线上密钥验证文件可访问后，才向 IndexNow 发起真实提交。
  注意：IndexNow 接口返回 200/202 仅代表搜索引擎已接收提交请求，不代表页面已完成收录。
#>
param(
    [string]$SiteOrigin = "",
    [string]$Key = "yt7e4c9a1b8f2d604e3a9c5b1f8d2a64",
    [string]$SitemapPath = (Join-Path (Resolve-Path (Join-Path $PSScriptRoot "..\..")) "sitemap.xml"),
    [string]$Endpoint = "https://api.indexnow.org/indexnow",
    [switch]$Submit
)

$ErrorActionPreference = "Stop"

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " 悠兔 YOUTU IndexNow 提交工具 (PowerShell)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan

if (-not (Test-Path $SitemapPath)) {
    Write-Error "未找到 sitemap.xml：$SitemapPath"
    exit 1
}

[xml]$xml = Get-Content -Path $SitemapPath -Encoding UTF8
$ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
$ns.AddNamespace("sm", "http://www.sitemaps.org/schemas/sitemap/0.9")
$rawUrls = $xml.SelectNodes("//sm:url/sm:loc", $ns) | ForEach-Object { $_.InnerText.Trim() }

if (-not $rawUrls -or $rawUrls.Count -eq 0) {
    Write-Error "sitemap.xml 中未解析到任何 <loc> URL。"
    exit 1
}

# 替换 SITE_ORIGIN（若通过 -SiteOrigin 传入）
$resolvedUrls = New-Object System.Collections.Generic.List[string]
$seen = @{}
foreach ($u in $rawUrls) {
    $finalUrl = $u
    if ($SiteOrigin -and $finalUrl.StartsWith("SITE_ORIGIN")) {
        $cleanOrigin = $SiteOrigin.TrimEnd("/")
        $finalUrl = $finalUrl -replace "^SITE_ORIGIN", $cleanOrigin
    }
    if (-not $seen.ContainsKey($finalUrl)) {
        $seen[$finalUrl] = $true
        $resolvedUrls.Add($finalUrl)
    }
}

Write-Host ("读取到去重后的 URL 数量：{0}" -f $resolvedUrls.Count)
$resolvedUrls | ForEach-Object { Write-Host ("  - {0}" -f $_) }

$hasPlaceholder = $resolvedUrls | Where-Object { $_ -match "SITE_ORIGIN" }

if (-not $Submit) {
    Write-Host ""
    Write-Host "[预演模式 DRY-RUN] 当前未发送任何外部网络请求。" -ForegroundColor Yellow
    if ($hasPlaceholder) {
        Write-Host "提示：sitemap.xml 仍包含 SITE_ORIGIN 占位符。正式提交前请替换正式域名或传入 -SiteOrigin https://你的域名。" -ForegroundColor Yellow
    }
    Write-Host "确认正式域名及线上密钥文件部署完成后，可使用以下参数执行真实提交：" -ForegroundColor Green
    Write-Host "  powershell -ExecutionPolicy Bypass -File tools\indexnow\indexnow_submit.ps1 -SiteOrigin https://你的正式域名 -Submit"
    exit 0
}

if ($hasPlaceholder) {
    Write-Error "检测到 URL 仍包含 SITE_ORIGIN 占位符，已阻止真实提交。请先确认正式域名并通过 -SiteOrigin 传入或更新 sitemap.xml。"
    exit 1
}

$firstUri = [System.Uri]$resolvedUrls[0]
if ($firstUri.Scheme -ne "https") {
    Write-Error "正式提交要求使用 https:// 正式域名，当前协议为：$($firstUri.Scheme)"
    exit 1
}

$hostName = $firstUri.Host
$keyLocation = "https://$hostName/$Key.txt"

Write-Host ""
Write-Host "正在核验线上密钥文件：$keyLocation" -ForegroundColor Cyan
try {
    $verifyResp = Invoke-WebRequest -Uri $keyLocation -UseBasicParsing -TimeoutSec 15
    $remoteKey = ($verifyResp.Content -as [string]).Trim()
    if ($verifyResp.StatusCode -ne 200 -or $remoteKey -ne $Key) {
        Write-Error "线上密钥文件核验失败：HTTP $($verifyResp.StatusCode)，内容不匹配预期密钥。"
        exit 1
    }
    Write-Host "线上密钥文件核验通过。" -ForegroundColor Green
} catch {
    Write-Error "无法访问线上密钥验证文件 $keyLocation，请先部署站点后再提交。错误：$($_.Exception.Message)"
    exit 1
}

$payload = @{
    host        = $hostName
    key         = $Key
    keyLocation = $keyLocation
    urlList     = @($resolvedUrls)
} | ConvertTo-Json -Depth 4

Write-Host "正在向 $Endpoint 提交 $($resolvedUrls.Count) 条 URL..." -ForegroundColor Cyan
$resp = Invoke-WebRequest -Uri $Endpoint -Method Post -ContentType "application/json; charset=utf-8" -Body $payload -UseBasicParsing -TimeoutSec 20
Write-Host ("IndexNow 接口返回 HTTP 状态码：{0}" -f $resp.StatusCode) -ForegroundColor Green
Write-Host "说明：接口返回成功仅代表 IndexNow 已接收本次 URL 通知，不代表搜索引擎已完成抓取或收录。" -ForegroundColor Yellow
