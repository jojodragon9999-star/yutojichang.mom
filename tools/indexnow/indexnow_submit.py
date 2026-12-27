#!/usr/bin/env python3
"""
悠兔 YOUTU IndexNow URL 提交工具（Python 可选跨平台版）
默认以预演模式（Dry-Run）运行，从 sitemap.xml 读取并去重 URL。
仅在显式传入 --submit 且核验正式域名与线上密钥文件通过后才执行真实提交。
注意：提交成功仅表示 IndexNow 接口已接收请求，不代表搜索引擎已完成收录。
"""
import argparse
import json
import sys
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

DEFAULT_KEY = "yt7e4c9a1b8f2d604e3a9c5b1f8d2a64"
DEFAULT_ENDPOINT = "https://api.indexnow.org/indexnow"
SM_NS = {"sm": "http://www.sitemaps.org/schemas/sitemap/0.9"}


def load_urls(sitemap_path: Path, site_origin: str) -> list[str]:
    tree = ET.parse(sitemap_path)
    root = tree.getroot()
    urls: list[str] = []
    seen: set[str] = set()
    clean_origin = site_origin.rstrip("/") if site_origin else ""

    for loc in root.findall(".//sm:url/sm:loc", SM_NS):
        text = (loc.text or "").strip()
        if not text:
            continue
        if clean_origin and text.startswith("SITE_ORIGIN"):
            text = clean_origin + text[len("SITE_ORIGIN"):]
        if text not in seen:
            seen.add(text)
            urls.append(text)
    return urls


def main() -> int:
    parser = argparse.ArgumentParser(description="悠兔 YOUTU IndexNow 提交工具（默认预演）")
    parser.add_argument("--site-origin", default="", help="正式站点根地址，例如 https://example.com")
    parser.add_argument("--key", default=DEFAULT_KEY, help="IndexNow 密钥")
    parser.add_argument(
        "--sitemap",
        default=str(Path(__file__).resolve().parents[2] / "sitemap.xml"),
        help="sitemap.xml 路径",
    )
    parser.add_argument("--endpoint", default=DEFAULT_ENDPOINT, help="IndexNow API 地址")
    parser.add_argument("--submit", action="store_true", help="显式执行真实提交（默认仅预演）")
    args = parser.parse_args()

    sitemap_path = Path(args.sitemap)
    if not sitemap_path.is_file():
        print(f"[错误] 未找到 sitemap.xml：{sitemap_path}", file=sys.stderr)
        return 1

    urls = load_urls(sitemap_path, args.site_origin)
    if not urls:
        print("[错误] sitemap.xml 中未找到有效 URL。", file=sys.stderr)
        return 1

    print(f"读取到去重后的 URL 数量：{len(urls)}")
    for u in urls:
        print(f"  - {u}")

    has_placeholder = any("SITE_ORIGIN" in u for u in urls)

    if not args.submit:
        print("\n[预演模式 DRY-RUN] 未向外部发起任何提交请求。")
        if has_placeholder:
            print("提示：URL 仍包含 SITE_ORIGIN 占位符，正式提交前请传入 --site-origin https://你的正式域名。")
        print("确认正式域名及线上密钥文件部署后，追加 --submit 参数即可执行真实提交。")
        return 0

    if has_placeholder:
        print("[错误] URL 仍含 SITE_ORIGIN 占位符，已阻止真实提交。", file=sys.stderr)
        return 1

    parsed = urllib.parse.urlparse(urls[0])
    if parsed.scheme != "https" or not parsed.netloc:
        print(f"[错误] 正式提交必须使用有效 https:// 域名，当前为：{urls[0]}", file=sys.stderr)
        return 1

    host = parsed.netloc
    key_location = f"https://{host}/{args.key}.txt"
    print(f"\n正在核验线上密钥文件：{key_location}")
    try:
        with urllib.request.urlopen(key_location, timeout=15) as resp:
            body = resp.read().decode("utf-8", errors="replace").strip()
            if resp.status != 200 or body != args.key:
                print("[错误] 线上密钥文件内容与预期不符。", file=sys.stderr)
                return 1
    except Exception as exc:
        print(f"[错误] 无法访问线上密钥验证文件：{exc}", file=sys.stderr)
        return 1

    payload = json.dumps(
        {
            "host": host,
            "key": args.key,
            "keyLocation": key_location,
            "urlList": urls,
        }
    ).encode("utf-8")

    req = urllib.request.Request(
        args.endpoint,
        data=payload,
        headers={"Content-Type": "application/json; charset=utf-8"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            print(f"IndexNow 接口返回 HTTP 状态码：{resp.status}")
            print("说明：接口返回成功仅代表 IndexNow 已接收通知，不代表搜索引擎已完成收录。")
            return 0
    except urllib.error.HTTPError as exc:
        print(f"[错误] IndexNow 接口返回异常：HTTP {exc.code}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
