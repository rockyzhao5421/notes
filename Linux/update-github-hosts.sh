#!/bin/bash

# 1. 检查是否使用了 sudo 运行
if [ "$EUID" -ne 0 ]; then
  echo "❌ 请使用 sudo 运行此脚本！"
  exit 1
fi

echo "⏳ 正在拉取最新的 GitHub520 hosts 数据..."

# 2. 删除旧的 GitHub520 区块（如果是第一次执行，找不到标记会自动跳过）
sed -i "/# GitHub520 Host Start/Q" /etc/hosts

# 3. 下载并追加最新数据，如果失败则退出
if curl -fsSL https://raw.hellogithub.com/hosts >> /etc/hosts; then
    echo "✅ hosts 更新成功！"
else
    echo "❌ 下载 hosts 失败，请检查网络连接。"
    exit 1
fi

# 4. 重启网络服务使配置生效
echo "🔄 正在重启网络服务 (NetworkManager)..."
systemctl restart NetworkManager

echo "🎉 全部完成！你可以去浏览器刷新 GitHub 了。"    
