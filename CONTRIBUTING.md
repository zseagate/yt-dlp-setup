# Contributing to yt-dlp-setup

感谢你考虑为这个项目做贡献！本仓库是一套一键配置 `yt-dlp` 的脚本集（免引号下载、自动 Cookie、自动刷新与更新）。

## 报告问题

- 先搜索现有 [Issues](https://github.com/zseagate/yt-dlp-setup/issues)
- 提 Issue 时请附上：
  - 发行版与版本（`lsb_release -a` 或 `/etc/os-release`）
  - `firefox --version`、`yt-dlp --version`、`python3 --version`
  - 复现步骤与相关日志（`~/.local/state/yt-dlp-update.log` 等）
  - 注意：**不要**粘贴 `youtube-cookies.txt` 内容或其他登录凭据

## 提交改动

1. Fork 仓库并建分支：`git checkout -b my-fix`
2. 保持脚本兼容 Linux + bash + Python 3.10+
3. 改动后本地验证：
   ```bash
   bash -n install.sh bin/yt bin/yt-cookies bin/yt-update bin/yt-login
   shellcheck install.sh bin/yt bin/yt-update bin/yt-login   # 可选
   python3 -m py_compile bin/yt-cookies
   ./install.sh   # 幂等安装，确认可重复执行
   ```
4. 提交 PR，说明改了什么、为什么改、如何验证

## 脚本约定

- 安装脚本 `install.sh` 必须保持**幂等**（可重复执行，原配置自动备份）
- 用户级文件一律放 `~/.local/bin`、`~/.config/yt-dlp`、`~/.config/systemd/user`
- 不要引入需要 root 才能运行的常驻服务
- Cookie 文件必须 `chmod 600` 并原子写入
- 日志输出写中文，风格与现有脚本一致

## 安全要求

- **绝不提交** `youtube-cookies.txt`、`.env`、任何 Cookie/Token/密钥
- 导出的 Cookie 等同于 YouTube 登录凭据，`.gitignore` 已排除相关文件
- 发现敏感信息泄露请按 [SECURITY.md](SECURITY.md) 私下报告
