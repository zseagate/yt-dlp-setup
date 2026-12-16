# yt-dlp-setup

一键配置 yt-dlp 的个人脚本集：**免引号下载、自动导出浏览器 Cookie、自动刷新、自动更新**。

适用于需要在命令行稳定下载 YouTube（含年龄限制/需登录视频）的场景。

## 特性

- **免引号下载**：复制视频链接后直接敲 `yt`，自动读剪贴板、自动刷新 Cookie，无需粘贴或加引号。
- **自动 Cookie**：从 Firefox / Chrome / Edge 自动导出 YouTube 登录 Cookie；自动识别无效/未登录来源。
- **专用会话**：`yt-login` 创建独立 Firefox 配置，登录一次后 Cookie 不再被浏览器轮换，长期稳定。
- **自动刷新**：systemd 用户定时器每 30 分钟刷新 Cookie。
- **自动更新**：每 6 小时自动 `pipx upgrade yt-dlp`。
- **默认 MP4**：优先 H.264(avc1) 1080p + AAC，合并输出兼容性最好的 `.mp4`。
- **幂等安装**：`install.sh` 可重复执行，自动备份原配置。

## 环境要求

- Linux（使用 GNOME Keyring / systemd 用户服务；已在 Linux Mint 验证）
- `pipx`、`ffmpeg`
- `xclip`（X11）或 `wl-paste`（Wayland），用于剪贴板功能
- 一个登录了 YouTube 的 Firefox（推荐）或其它浏览器

安装依赖（Debian/Ubuntu/Mint）：

```bash
sudo apt install pipx ffmpeg xclip
```

## 安装

```bash
git clone https://github.com/zseagate/yt-dlp-setup.git ~/projects/yt-dlp-setup
cd ~/projects/yt-dlp-setup
./install.sh
```

安装脚本会：

1. 安装/升级 `pipx` 与 `yt-dlp`，并注入 `secretstorage`
2. 把 `yt`、`yt-cookies`、`yt-update`、`yt-login` 装到 `~/.local/bin`
3. 写入 `~/.config/yt-dlp/config`
4. 安装并启用 systemd 用户定时器
5. 首次导出 Cookie；若没有有效 Cookie 且有图形环境，则**自动打开专用 Firefox 登录流程**

## 首次使用（已自动化）

`install.sh` 在检测不到有效 Cookie 时会自动打开专用 Firefox（配置 `ytdlp.default-release`），你只需：

1. 在弹窗里登录 YouTube，看到右上角头像后**关闭窗口**；
2. 脚本检测到窗口关闭后**自动导出 Cookie**。

之后复制任意 YouTube 链接，直接：

```bash
yt
```

即可下载到当前目录。

> 若安装时未自动登录（无图形环境等），可随时手动触发，同样只需登录后关闭窗口即自动导出：
> ```bash
> yt-login      # 登录 YouTube，关闭窗口后自动导出 Cookie
> ```

## 会话失效时（同一条命令搞定）

再遇到 `Sign in to confirm you're not a bot` 时：

```bash
yt-login      # 重新登录，关闭窗口后自动重新导出 Cookie
```

也可以：

```bash
yt <URL>              # 直接给链接（含 & 时仍需引号，这是 shell 语法限制）
yt -f best <URL>      # 传 yt-dlp 参数
yt -f "bv*[ext=mp4]+ba[ext=m4a]" <URL>   # 下载 4K（AV1/VP9 的 mp4）
```

## 目录结构

```
yt-dlp-setup/
├── install.sh              # 一键安装
├── bin/
│   ├── yt                  # 剪贴板下载入口
│   ├── yt-cookies          # 浏览器 Cookie 导出
│   ├── yt-update           # yt-dlp 自动更新
│   └── yt-login            # 专用 Firefox 登录
├── config/
│   └── config.template     # yt-dlp 配置模板
└── systemd/
    ├── yt-cookies.service / .timer
    └── yt-update.service / .timer
```

## 工作原理

- `yt-cookies` 扫描各浏览器所有配置，把 Cookie 数据库连同 `-wal/-shm` 做一致快照；
  校验关键登录 Cookie 可打印性（Chromium 解密失败会得到乱码，自动判无效）；
  优先使用名为 `ytdlp` 的专用配置，否则按“最近使用时间”选有效会话；
  默认剔除会被轮换的 `__Secure-*PSIDTS`，避免整份 Cookie 被判失效。
- `yt-dlp` 通过 `~/.config/yt-dlp/config` 自动带上导出的 Cookie 文件。
- systemd 用户定时器负责定期刷新 Cookie 与更新 yt-dlp。

## 常见问题

**报 `Sign in to confirm you're not a bot`**
1. 运行 `yt-login` 重新登录 YouTube，看到头像后关闭窗口（脚本自动重新导出 Cookie）；
2. 确认 `yt-cookies --show` 选中的来源是 `ytdlp` 专用会话。

**Chrome / Edge 的 Cookie 用不了**
Chromium 系 Cookie 依赖系统钥匙串中的 `Safe Storage` 密钥。若钥匙串被重建/密钥丢失，
导出会得到乱码，脚本会自动判无效。此时请使用 Firefox 方案（`yt-login`）。

**Cookie 很快失效**
浏览器打开着 YouTube 标签会持续轮换 Cookie。请使用 `yt-login` 创建的专用配置，
登录后不要再打开它。

**下载得到 webm**
确认 `~/.config/yt-dlp/config` 包含 `-f ...avc1...` 与 `--merge-output-format mp4`；
极少数仅有 VP9/AV1 的视频无法得到 H.264。

## 卸载

```bash
systemctl --user disable --now yt-cookies.timer yt-update.timer
rm -f ~/.config/systemd/user/yt-{cookies,update}.{service,timer}
rm -f ~/.local/bin/{yt,yt-cookies,yt-update,yt-login}
pipx uninstall yt-dlp
# 可选：删除配置与 Cookie
rm -rf ~/.config/yt-dlp
```

## 安全说明

- 导出的 `youtube-cookies.txt` 等同于 YouTube 登录凭据，权限为 `600`，**切勿提交或分享**；
  `.gitignore` 已排除所有 Cookie 文件。
- 本仓库只包含脚本，不含任何账号或 Cookie 数据。
