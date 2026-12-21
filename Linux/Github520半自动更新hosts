# Arch Linux 配置 GitHub520 半自动更新 hosts 教程

适用环境：Arch Linux（如 i3 窗口管理器），使用普通浏览器（如 qutebrowser），无需浏览器插件。
方案原理：通过本地脚本先清理旧的 GitHub520 区块，再拉取最新 hosts 并追加到 `/etc/hosts`，最后重启网络服务使其生效。

> 说明：第一次执行时 `/etc/hosts` 里没有 `# GitHub520 Host Start` 标记，`sed` 的删除动作会自动跳过，直接追加新内容；之后再执行会先删旧区块再追加，避免重复。

---

## 1. 确认系统的网络管理服务

先确认你的系统是否使用 `NetworkManager`：

```bash
systemctl status NetworkManager
```

- 如果看到 `Active: active (running)`，说明就是它，后续脚本不用改。
- 如果提示找不到该服务，查看当前运行的网络服务：

```bash
systemctl list-units --type=service --state=running | grep -i network
```

找到实际服务名后（例如 `systemd-networkd`、`dhcpcd` 等），把后面脚本里的 `systemctl restart NetworkManager` 替换成对应服务即可。

---

## 2. 创建更新脚本

创建目录并写入脚本：

```bash
mkdir -p ~/.local/bin
cat <<'EOF' > ~/.local/bin/update-github-hosts.sh
#!/bin/bash

# 1. 检查是否使用了 sudo 运行
if [ "$EUID" -ne 0 ]; then
  echo "[错误] 请使用 sudo 运行此脚本！"
  exit 1
fi

echo ">>> 正在拉取最新的 GitHub520 hosts 数据..."

# 2. 删除旧的 GitHub520 区块（第一次执行找不到标记会自动跳过）
sed -i "/# GitHub520 Host Start/Q" /etc/hosts

# 3. 下载并追加最新数据，失败则退出
if curl -fsSL https://raw.hellogithub.com/hosts >> /etc/hosts; then
    echo ">>> hosts 更新成功！"
else
    echo "[错误] 下载 hosts 失败，请检查网络连接。"
    exit 1
fi

# 4. 重启网络服务使配置生效
echo ">>> 正在重启网络服务 (NetworkManager)..."
systemctl restart NetworkManager

echo ">>> 全部完成！你可以去浏览器刷新 GitHub 了。"
EOF
```

> 如果你的网络服务不是 `NetworkManager`，请手动修改脚本最后几行的重启命令。

---

## 3. 赋予执行权限

```bash
chmod +x ~/.local/bin/update-github-hosts.sh
```

---

## 4. 配置命令别名（解决 sudo 找不到用户目录脚本的问题）

`sudo` 会重置 `PATH`，只认系统级目录，所以直接把 `~/.local/bin` 加进 PATH 对 `sudo` 无效。最稳妥的办法是在 shell 配置里加别名，把 `sudo` 和完整路径一起包进去。

先确认当前 shell：

```bash
echo $SHELL
```

- 如果是 `/bin/bash`，写入 `~/.bashrc`
- 如果是 `/bin/zsh`，写入 `~/.zshrc`

以 bash 为例：

```bash
echo "alias update-github-hosts='sudo ~/.local/bin/update-github-hosts.sh'" >> ~/.bashrc
source ~/.bashrc
```

如果使用 zsh：

```bash
echo "alias update-github-hosts='sudo ~/.local/bin/update-github-hosts.sh'" >> ~/.zshrc
source ~/.zshrc
```

---

## 5. 测试执行

在任意目录下直接执行：

```bash
update-github-hosts
```

输入密码后会依次完成：
1. 拉取最新 hosts
2. 清理旧区块并追加新内容
3. 重启网络服务（网络会短暂断开几秒）
4. 输出完成提示

之后在终端验证解析结果：

```bash
ping github.com -c 3
```

如果返回的 IP 不再是之前错误解析的地址，且浏览器刷新 GitHub 正常，说明配置成功。

---

## 6. 日常使用

以后只要发现 GitHub 加载变慢或无法访问，直接运行：

```bash
update-github-hosts
```

不需要手动编辑 `/etc/hosts`。

---

## 7. 备用源与维护提醒

当前脚本使用的源是：

```text
https://raw.hellogithub.com/hosts
```

该服务器预计于 2026-12-31 到期，若到期后服务停止，脚本会提示下载失败。届时只需编辑脚本，把 URL 换成任意可用备用源，例如：

- GitHub-IP-hosts：
  `https://cdn.jsdelivr.net/gh/ittuann/GitHub-IP-hosts@main/hosts`
- Fetch GitHub Hosts：
  `https://hosts.gitcdn.top/hosts.txt`

修改脚本命令示例：

```bash
nano ~/.local/bin/update-github-hosts.sh
```

把 `curl -fsSL https://raw.hellogithub.com/hosts` 中的地址替换掉即可，其余逻辑无需改动。

---

## 8. 检查与回退说明

查看当前 hosts 文件内容：

```bash
cat /etc/hosts
```

GitHub520 写入的内容会以类似标记开头：

```text
# GitHub520 Host Start
...
# GitHub520 Host End
```

原文件中的基础配置（如 `127.0.0.1 localhost`、`127.0.1.1 主机名` 等）不会被删除，脚本只会移除从 `# GitHub520 Host Start` 开始的旧区块并重新追加。