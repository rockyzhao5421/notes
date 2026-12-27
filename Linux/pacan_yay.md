# Arch / Manjaro 包管理入门教程：Pacman、Yay、AUR 与仓库机制

## 1. 先建立整体概念

Arch Linux 和 Manjaro 都使用 **Pacman** 作为底层包管理器。  
日常安装软件时，主要会接触四个概念：

| 概念 | 作用 |
|---|---|
| `pacman` | 官方包管理器，负责查询、下载、安装、卸载、升级系统包 |
| 仓库（Repository） | 存放编译好的软件包（`.pkg.tar.zst`）的服务器目录 |
| `AUR` | 用户提交的软件构建脚本库，存放 `PKGBUILD`，不是二进制仓库 |
| `yay` / `paru` | AUR 助手，帮助搜索 AUR、下载脚本、调用 `makepkg` 编译，再交给 `pacman` 安装 |

整体流程可以理解为：

```text
用户输入命令
    │
    ▼
pacman / yay
    │
    ├── 官方仓库（core / extra / multilib）
    ├── 第三方仓库（如 archlinuxcn）
    └── AUR（仅存 PKGBUILD，需要本地或助手编译）
```

---

## 2. 仓库是什么

仓库是软件包的集合。Pacman 会从仓库下载已经编译好的二进制包。

### 2.1 官方仓库

Arch 官方常用仓库：

- **`core`**：系统最核心的基础组件，如 `bash`、`systemd`、`glibc`、`pacman`、Linux 内核。
- **`extra`**：绝大多数普通软件，如 `firefox`、`vim`、`git`、`mesa`、`vlc`。
- **`multilib`**：32 位兼容库，如 `lib32-*`，用于 Steam、Wine 等 32 位程序。

### 2.2 第三方仓库

第三方仓库由社区维护，不由 Arch 官方团队负责。常见例子：

- **`archlinuxcn`**：中文社区仓库，包含中文字体、输入法相关包以及部分常用中文软件。

第三方仓库同样可以由 `pacman` 管理，但需要正确配置仓库地址和密钥环。

### 2.3 Manjaro 与 Arch 的仓库关系

Manjaro 和 Arch 虽然都使用 `core`、`extra`、`multilib` 这些名称，但它们是**两套独立维护的仓库**，不能混用。

Manjaro 的更新流程大致为：

```text
Arch 上游
   ↓
Manjaro unstable
   ↓
Manjaro testing
   ↓
Manjaro stable
```

Manjaro 稳定仓库中的包经过额外测试，版本通常比 Arch 稍慢。  
如果把 Manjaro 的仓库地址指向 Arch 镜像，可能造成依赖和库版本不匹配，导致系统损坏。

另外，早期 Manjaro 存在 `community` 仓库，现在 Arch 上游已将其合并进 `extra`，Manjaro 中的 `community` 通常是历史遗留项，可在 `pacman.conf` 中删除或注释。

---

## 3. `pacman.conf` 如何决定下载来源

Pacman 本身不存储软件包。它从哪里下载，完全由 `/etc/pacman.conf` 中启用的仓库及其顺序决定。

### 3.1 仓库配置示例

```ini
[core]
SigLevel = PackageRequired
Include = /etc/pacman.d/mirrorlist

[extra]
SigLevel = PackageRequired
Include = /etc/pacman.d/mirrorlist

[multilib]
SigLevel = PackageRequired
Include = /etc/pacman.d/mirrorlist

[archlinuxcn]
Server = https://mirrors.sjtug.sjtu.edu.cn/archlinuxcn/$arch
```

### 3.2 `Include` 与 `mirrorlist`

`Include = /etc/pacman.d/mirrorlist` 的作用是把该文件内容原样插入当前仓库段。

`mirrorlist` 文件通常包含多行镜像地址：

```ini
Server = https://mirror-a.example/manjaro/$repo/os/$arch
Server = https://mirror-b.example/manjaro/$repo/os/$arch
```

展开后等价于：

```ini
[core]
Server = https://mirror-a.example/manjaro/core/os/x86_64
Server = https://mirror-b.example/manjaro/core/os/x86_64
```

其中：

- `$repo` 会替换成当前仓库名，如 `core`、`extra`
- `$arch` 会替换成系统架构，如 `x86_64`

Pacman 会按镜像顺序尝试下载，前一个失败后尝试下一个。

### 3.3 直接写 `Server`

如果仓库没有使用 `Include`，而是直接写：

```ini
[archlinuxcn]
Server = https://mirrors.sjtug.sjtu.edu.cn/archlinuxcn/$arch
```

那么 Pacman 只使用这个地址，不会读取 `/etc/pacman.d/mirrorlist`。

可以为同一个仓库配置多个 `Server` 作为备用。

### 3.4 仓库顺序与优先级

`pacman.conf` 中靠前的仓库优先级更高。  
如果多个仓库存在同名包，默认使用靠前仓库的版本。

也可以强制指定仓库安装：

```bash
sudo pacman -S archlinuxcn/ttf-lxgw-wenkai
```

### 3.5 本地同步数据库

`pacman -S`、`pacman -Ss` 查询的是本地同步数据库：

```text
/var/lib/pacman/sync/core.db
/var/lib/pacman/sync/extra.db
/var/lib/pacman/sync/multilib.db
```

这些数据库是在运行 `pacman -Sy` 或 `pacman -Syu` 时更新的。  
新增仓库后，需要先刷新数据库：

```bash
sudo pacman -Sy
```

完整安装流程如下：

```text
执行 pacman -S 包名
        │
        ▼
读取 /etc/pacman.conf 中启用的仓库及顺序
        │
        ▼
查询 /var/lib/pacman/sync/*.db
        │
        ▼
确定包所在仓库、版本和依赖
        │
        ▼
按仓库 Server / mirrorlist 顺序下载
        │
        ▼
校验签名并安装
```

---

## 4. `SigLevel`：软件包签名验证

`SigLevel` 用于控制 Pacman 验证软件包和数据库签名的严格程度。

常见取值：

| 配置 | 含义 |
|---|---|
| `Required` | 软件包和数据库都强制要求有效签名 |
| `PackageRequired` | 强制要求软件包签名，数据库签名可选 |
| `Optional` | 签名不是强制要求，校验失败也可继续 |
| `TrustedOnly` | 只信任本地密钥环中标记为可信的密钥 |

### 4.1 官方仓库

官方仓库通常使用：

```ini
SigLevel = PackageRequired
```

它的作用：

- 强制验证每个软件包的签名
- 不强制要求数据库文件签名
- 签名必须来自本地密钥环中可信的密钥

Arch 使用 `archlinux-keyring` 维护官方密钥，Manjaro 还有 `manjaro-keyring`。

### 4.2 第三方仓库

第三方仓库有独立密钥体系。以 `archlinuxcn` 为例，使用前应安装并导入密钥环：

```bash
sudo pacman -Sy archlinuxcn-keyring
sudo pacman-key --populate archlinuxcn
```

对于第三方仓库，通常更推荐：

- 不在仓库段中硬写 `SigLevel`
- 让仓库继承全局配置
- 或者使用相对宽松但合理的 `Required DatabaseOptional`

如果在 `[archlinuxcn]` 下强行指定 `PackageRequired`，一般不会立刻导致系统损坏，但必须保证 `archlinuxcn-keyring` 已正确导入；否则会因签名未知而无法安装，更新密钥环时也可能遇到信任链问题。

---

## 5. AUR 是什么

AUR 全称 **Arch User Repository**。

它和普通仓库有本质区别：

- 普通仓库：存放编译好的二进制包
- AUR：存放用户提交的 `PKGBUILD` 等构建脚本

`PKGBUILD` 描述：

- 源码下载地址
- 校验值
- 编译方式
- 安装文件布局
- 依赖关系

AUR 包可能从以下来源获取源码：

- GitHub Release 压缩包
- 项目官网源码 tarball
- Git 仓库
- 官方 deb/rpm 二进制重新打包
- AUR 自带补丁文件

常见 AUR 包类型：

1. **源码编译包**：下载源码，本地编译
2. **二进制重打包**：下载官方二进制后重新打包，包名常带 `-bin`
3. **补丁/配置包**：依赖已有软件，只提供补丁或附加文件

---

## 6. `yay` 如何安装 AUR 包

`yay` 和 `paru` 是 AUR 助手，不替代 `pacman`，而是补充 AUR 工作流。

以 `yay -S 包名` 为例：

```text
AUR 服务器（PKGBUILD）
        │
        │ yay 下载 PKGBUILD
        ▼
~/.cache/yay/包名/
        │
        │ yay 调用 makepkg
        ▼
makepkg 根据 source=() 下载源码
        │
        │ 校验 sha256sums
        │ 执行 build() / package()
        ▼
生成 .pkg.tar.zst
        │
        │ yay 调用 pacman -U
        ▼
安装到系统
```

查看某 AUR 包实际下载来源：

```bash
cat ~/.cache/yay/包名/PKGBUILD
```

重点关注：

```bash
source=()
build()
package()
install
```

---

## 7. 常用命令速查

### 搜索

```bash
pacman -Ss 关键词        # 搜索已启用的仓库
yay -Ss 关键词           # 搜索仓库 + AUR
```

### 安装

```bash
sudo pacman -S 包名      # 安装仓库中的包
yay -S 包名              # 安装仓库包或 AUR 包
```

### 系统更新

```bash
sudo pacman -Syu         # 刷新数据库并升级系统
yay -Syu                 # 同时处理仓库包和 AUR 包
```

### 卸载

```bash
sudo pacman -Rns 包名    # 卸载并清理无用依赖和配置
```

### 查询本地包

```bash
pacman -Qs 关键词
pacman -Qi 包名
pacman -Qo /文件路径
pacman -Qm               # 列出非官方仓库来源的包
pacman -Qn               # 列出官方仓库来源的包
```

### 清理孤儿依赖

```bash
pacman -Qdt
sudo pacman -Rns $(pacman -Qdtq)
```

---

## 8. 最佳实践与注意事项

1. **不要做部分更新**  
   不要只执行 `sudo pacman -Sy 包名`。应先完整更新系统：

   ```bash
   sudo pacman -Syu
   ```

2. **不要随意强制删除基础库**  
   避免对 `glibc`、`gcc-libs`、`systemd` 等核心包使用 `-Rdd`、`--nodeps`。

3. **AUR 包构建前检查 `PKGBUILD`**  
   尤其注意源码地址、构建命令和安装脚本。

4. **系统大版本更新后留意 AUR 包**  
   旧版 `electron`、`wine`、`lib32-*` 等可能因依赖版本变化阻塞升级。必要时先卸载，升级后再重装。

5. **第三方仓库需要独立密钥环**  
   使用 `archlinuxcn` 前安装并导入 `archlinuxcn-keyring`。

6. **仓库配置与镜像选择要匹配发行版**  
   Manjaro 使用 Manjaro 镜像，Arch 使用 Arch 镜像，不能混用官方仓库地址。

---

## 9. 总结

- `pacman`：底层包管理器，读取 `/etc/pacman.conf`，查询本地同步数据库，按镜像地址下载并安装。
- `core` / `extra` / `multilib`：官方仓库；Manjaro 与 Arch 同名但独立维护。
- `archlinuxcn`：第三方中文仓库，由 `pacman` 管理，需要独立密钥环。
- `AUR`：用户提交的 `PKGBUILD` 脚本库，不是二进制仓库。
- `yay`：AUR 助手，下载 `PKGBUILD`，调用 `makepkg` 下载源码并编译，最后交给 `pacman` 安装。
- `Include`：插入共享镜像列表；直接写 `Server`：固定使用指定服务器。
- `SigLevel = PackageRequired`：强制软件包签名验证，官方仓库常用；第三方仓库需先配置好密钥环。
- 日常掌握 `pacman` + `yay` 即可覆盖绝大多数软件安装与系统维护需求。