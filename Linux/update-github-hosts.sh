#!/usr/bin/env bash

set -u

HOSTS_FILE="/etc/hosts"
URL="https://raw.hellogithub.com/hosts"
DL_TMP="$(mktemp /tmp/github-hosts-dl.XXXXXX)"
BASE_TMP="$(mktemp /tmp/github-hosts-base.XXXXXX)"
NEW_TMP="$(mktemp /tmp/github-hosts-new.XXXXXX)"
BACKUP_FILE="/etc/hosts.bak.$(date +%Y%m%d-%H%M%S)"

cleanup() {
    rm -f "$DL_TMP" "$BASE_TMP" "$NEW_TMP"
}
trap cleanup EXIT

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "✘ 请使用 sudo 运行此脚本！"
    exit 1
fi

echo "⏳ 正在拉取最新的 GitHub520 hosts 数据..."

if ! curl -fsSL --connect-timeout 10 --max-time 30 "$URL" -o "$DL_TMP"; then
    echo "✘ 下载 hosts 失败，请检查网络连接。"
    exit 1
fi

# 简单校验，避免拿到空文件或错误页面
if ! grep -q "# GitHub520 Host Start" "$DL_TMP"; then
    echo "✘ 下载内容不完整，未包含 GitHub520 标记，已取消修改。"
    exit 1
fi

cp -a "$HOSTS_FILE" "$BACKUP_FILE"
echo "ℹ 已备份原 hosts 到：$BACKUP_FILE"

# 删除旧 GitHub520 Start~End 区块，保留其他自定义内容
awk '
    /# GitHub520 Host Start/ { skip=1; next }
    /# GitHub520 Host End/   { skip=0; next }
    !skip { print }
' "$HOSTS_FILE" > "$BASE_TMP"

{
    cat "$BASE_TMP"
    echo ""
    cat "$DL_TMP"
} > "$NEW_TMP"

# 用重定向写回，保留 /etc/hosts 的 inode
cat "$NEW_TMP" > "$HOSTS_FILE"

echo "✔ hosts 更新成功！"

# 按系统实际组件刷新 DNS 缓存，不强行重启 NetworkManager
if command -v resolvectl >/dev/null 2>&1; then
    resolvectl flush-caches >/dev/null 2>&1 || true
elif command -v nscd >/dev/null 2>&1; then
    nscd -i hosts >/dev/null 2>&1 || true
fi

echo "✔ 全部完成！你可以刷新浏览器或重新打开终端访问 GitHub 了。"