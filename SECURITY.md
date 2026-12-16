# Security Policy

## 支持的版本

仅 `master` 分支的最新代码接受安全修复。

| 版本 | 支持 |
| ---- | ---- |
| master | ✅ |
| 旧版本 | ❌ |

## 报告漏洞

如果你发现安全问题（例如 Cookie 被错误地写入日志、权限设置不当、脚本存在命令注入风险，或仓库中意外提交了凭据），请**不要**公开提 Issue，而是私下联系维护者：

- 邮箱：zseagate@qq.com
- 请说明受影响的文件/脚本、复现步骤和影响范围

我们会在 72 小时内确认收到，并在修复后于发布说明中致谢（如举报人愿意）。

## 敏感数据说明

- 本仓库只包含脚本与配置模板，**不包含任何账号、Cookie、Token 或密钥**
- `yt-cookies` 生成的 `~/.config/yt-dlp/youtube-cookies.txt` 等同于 YouTube 登录凭据：
  - 文件权限强制为 `600`
  - `.gitignore` 已排除 `cookies*.txt`、`youtube-cookies.txt`、`.env`、`*.log` 等
  - **切勿**将该文件提交、分享或粘贴到 Issue 中

## 范围之外

- YouTube 官方的限流、风控或账号封禁
- 因使用本脚本违反 YouTube 服务条款而产生的后果
- 第三方浏览器（Firefox/Chrome/Edge）自身的 Cookie 存储安全问题
