#!/usr/bin/env bash
# install.sh — 一键安装/更新 yt-dlp 使用环境
#
# 功能：
#   1. 安装 pipx 与 yt-dlp（并注入 secretstorage，供 Chromium 系解密用）
#   2. 安装 yt / yt-cookies / yt-update / yt-login 到 ~/.local/bin
#   3. 写入 yt-dlp 配置（自动带 Cookie、优先 H.264 MP4）
#   4. 安装并启用 systemd 用户定时器（Cookie 每 30 分钟刷新、yt-dlp 每 6 小时更新）
#   5. 首次导出 Cookie
#
# 可重复执行（幂等）。
set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${HOME}/.local/bin"
CFG="${HOME}/.config/yt-dlp"
UNIT="${HOME}/.config/systemd/user"

info() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
fi

# ---------- 1. pipx ----------
if ! command -v pipx >/dev/null 2>&1; then
    info "未找到 pipx，尝试通过 apt 安装（需要 sudo）"
    $SUDO apt-get update && $SUDO apt-get install -y pipx || die "pipx 安装失败，请手动安装"
    pipx ensurepath >/dev/null 2>&1 || true
fi
command -v pipx >/dev/null 2>&1 || die "pipx 不可用"

# ---------- 2. yt-dlp ----------
if pipx list --short 2>/dev/null | awk '{print $1}' | grep -qx yt-dlp; then
    info "升级 yt-dlp"
    pipx upgrade yt-dlp || warn "yt-dlp 升级失败（可稍后运行 yt-update）"
else
    info "安装 yt-dlp"
    pipx install yt-dlp || die "yt-dlp 安装失败"
fi
# secretstorage 供 Chromium/Edge 的 keyring 解密；失败不影响 Firefox 明文方案
pipx inject yt-dlp secretstorage >/dev/null 2>&1 && info "已注入 secretstorage" || \
    warn "secretstorage 注入失败（仅影响 Chrome/Edge Cookie，Firefox 不受影响）"

# ---------- 3. 脚本 ----------
info "安装命令到 ${BIN}"
mkdir -p "$BIN"
for f in yt yt-cookies yt-update yt-login; do
    install -m 0755 "${REPO_DIR}/bin/${f}" "${BIN}/${f}"
done

# ---------- 4. yt-dlp 配置 ----------
info "写入 yt-dlp 配置"
mkdir -p "$CFG"
if [ -f "${CFG}/config" ] && ! grep -q 'managed by yt-dlp-setup' "${CFG}/config"; then
    bak="${CFG}/config.bak.$(date +%s)"
    cp "${CFG}/config" "$bak"
    warn "已备份原配置到 ${bak}"
fi
sed "s|@HOME@|${HOME}|g" "${REPO_DIR}/config/config.template" > "${CFG}/config"

# ---------- 5. systemd 用户单元 ----------
info "安装 systemd 用户定时器"
mkdir -p "$UNIT"
for u in yt-cookies.service yt-cookies.timer yt-update.service yt-update.timer; do
    install -m 0644 "${REPO_DIR}/systemd/${u}" "${UNIT}/${u}"
done
if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload || true
    systemctl --user enable --now yt-cookies.timer yt-update.timer 2>/dev/null || \
        warn "启用定时器失败（请在图形登录会话中手动执行 systemctl --user enable --now yt-cookies.timer yt-update.timer）"
fi

# ---------- 6. 首次导出（失败则自动进入专用 Firefox 登录流程） ----------
info "首次导出 YouTube Cookie"
if "${BIN}/yt-cookies"; then
    info "已找到有效 YouTube Cookie，无需登录。"
elif command -v firefox >/dev/null 2>&1 && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; }; then
    warn "未找到有效 Cookie，自动打开专用 Firefox 完成登录。"
    warn "在弹出的 Firefox 里登录 YouTube、看到头像后关闭窗口，脚本会自动导出 Cookie。"
    "${BIN}/yt-login" || \
        warn "自动登录未完成。可稍后手动运行 'yt-login' 再 'yt-cookies'"
else
    warn "首次导出失败，且未检测到图形环境/Firefox。"
    warn "请在有桌面的会话里安装 Firefox 后运行 'yt-login' 登录 YouTube，再 'yt-cookies'"
fi

# ---------- 依赖提示 ----------
command -v ffmpeg >/dev/null 2>&1 || warn "未检测到 ffmpeg，视频+音频合并会失败：sudo apt install ffmpeg"
if ! command -v xclip >/dev/null 2>&1 && ! command -v wl-paste >/dev/null 2>&1; then
    warn "未检测到 xclip/wl-paste，'yt' 从剪贴板取链接的功能不可用：sudo apt install xclip"
fi

cat <<EOF

──────────────────────────────────────────
✅ 安装完成

接下来（仅首次，若未自动登录）：
  1) yt-login          # 在专用 Firefox 里登录 YouTube，关闭窗口后自动导出 Cookie

日常下载（复制链接后直接敲）：
  yt                   # 自动读剪贴板 + 刷新 Cookie
  yt <URL>             # 也可直接给链接（含 & 时需引号）

维护：
  yt-cookies --show    # 查看当前 Cookie 来源
  yt-update            # 手动更新 yt-dlp（定时器每 6 小时自动跑）
──────────────────────────────────────────
EOF
