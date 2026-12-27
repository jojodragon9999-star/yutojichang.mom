# 悠兔 YOUTU · IndexNow 提交工具中文使用说明

本工具包用于将本站 `sitemap.xml` 中的页面 URL 批量通知给支持 IndexNow 协议的搜索引擎（如 Bing 等）。

## 一、文件清单

- 网站根目录验证文件：`yt7e4c9a1b8f2d604e3a9c5b1f8d2a64.txt`
- Windows 快捷入口：`tools/indexnow/indexnow_submit.bat`（自动调用 PowerShell，无需安装 Python）
- Windows PowerShell 主脚本：`tools/indexnow/indexnow_submit.ps1`
- 跨平台 Python 脚本：`tools/indexnow/indexnow_submit.py`

## 二、默认预演模式（安全检查）

直接双击或运行 `indexnow_submit.bat`，脚本会默认进入 **预演模式（DRY-RUN）**：
- 自动读取根目录 `sitemap.xml` 中的全部 `<loc>` 链接并去重；
- 列出待提交 URL，不发送任何外部请求。

```bat
tools\indexnow\indexnow_submit.bat
```

## 三、正式上线后的真实提交步骤

1. 先将全站 HTML、`sitemap.xml`、`robots.txt` 与 `assets/js/site-config.js` 中的 `SITE_ORIGIN` 统一替换为正式的 `https://` 域名（末尾不带斜杠）。
2. 将网站文件与根目录密钥验证文件 `yt7e4c9a1b8f2d604e3a9c5b1f8d2a64.txt` 部署上线。
3. 确认浏览器访问 `https://你的正式域名/yt7e4c9a1b8f2d604e3a9c5b1f8d2a64.txt` 返回 HTTP 200 且内容为 `yt7e4c9a1b8f2d604e3a9c5b1f8d2a64`。
4. 执行显式提交命令：

```bat
tools\indexnow\indexnow_submit.bat -SiteOrigin https://你的正式域名 -Submit
```

## 四、重要说明

- **提交成功 ≠ 收录成功**：IndexNow 返回 HTTP 200 或 202 仅代表搜索引擎端点已接收本次变更通知，实际抓取与索引结果请以 Bing Webmaster Tools 等站长后台为准。
- 脚本内置安全校验：若检测到 URL 仍包含 `SITE_ORIGIN` 占位符，或线上密钥文件无法访问，脚本将自动中止，不会发出无效提交。
