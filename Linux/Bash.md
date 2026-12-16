# Bash 到底是什么？

可以这么理解，但更准确地说：**Bash 是一个“命令解释器”，同时它自己也是一门脚本编程语言。**

它做的事情，大致就是：**读你输入的一行行文字，判断这是命令、语法还是脚本逻辑，然后去调用系统执行。**

---

## 1. 先把几个东西分清楚

你平时打开的那个黑框窗口，其实是三层的：

```text
xfce4-terminal（终端窗口）
        ↓
     Bash（Shell，解释器）
        ↓
   Linux 内核（真正管硬件/进程/文件）
```

- **终端窗口**：只是个显示器 + 键盘输入框，负责把字显示出来。你换成 `xterm`、`alacritty`，里面跑的还是 Bash。
- **Bash**：真正的“翻译官”。它本身也是程序，路径通常是 `/bin/bash`。
- **内核**：真正执行读写硬盘、创建进程、分配内存的地方。

Bash 不直接碰硬件，它只是把命令整理好，交给内核或别的程序去干。

---

## 2. Bash 能“理解”什么？

它主要理解三类东西：

### ① 内建命令和 Shell 语法

这些不靠外部程序，Bash 自己处理。比如：

```bash
cd /home/rocky
export NVM_DIR="$HOME/.nvm"
source ~/.bashrc
echo hello
```

还有管道、重定向、逻辑控制：

```bash
cat /var/log/pacman.log | grep conky
sudo pacman -Syu && reboot
ls > file.txt 2>&1
```

`|`、`>`、`&&`、`$()`、变量展开，都是 Bash 自己先解析的。

### ② 外部命令

比如你敲：

```bash
pacman -Syu
vim ~/.bashrc
node -v
```

Bash 会去 `$PATH` 里找对应的可执行文件：

- `pacman` → `/usr/bin/pacman`
- `vim` → `/usr/bin/vim`
- `node` → `/home/rocky/.config/nvm/versions/node/v26.15.0/bin/node`

然后启动这个程序，把参数传给它。

所以 `node`、`pacman` 本身不是 Bash 的一部分，只是被 Bash 调用的外部程序。

### ③ Bash 脚本

Bash 还可以读一个 `.sh` 文件，里面写：

```bash
#!/bin/bash
if [ -d ~/.nvm ]; then
    echo "exists"
fi
```

这就是 Shell 脚本。Bash 按行解释，支持变量、`if`、`for`、函数、循环、条件判断。它算是轻量级编程语言，擅长文件操作、调用命令、自动化流程，但不适合写复杂业务逻辑。

---

## 3. 你最近遇到的 Bash 行为

### `source ~/.bashrc`

`source` 是 Bash 内建命令。它让 Bash 在当前会话里读一遍 `~/.bashrc`，并执行里面的内容。

所以：

```bash
source /usr/share/nvm/init-nvm.sh
```

并不是“安装 NVM”，而是**当前这个 Bash 会话执行这个脚本**，从而设置 `NVM_DIR`、加载 `nvm` 函数。

### `export NVM_DIR=...`

`export` 会把变量放进环境变量，传给 Bash 以后启动的子进程。

所以 Node、npm 等程序也能看到这些变量。

### `$PATH`

Bash 找外部命令时，按 `PATH` 里列出的目录一个一个找。

NVM 切换 Node 版本，本质就是修改当前会话的 `PATH`，让 `node` 指向对应版本目录。

### 别名、函数、历史记录

Bash 还管：

- 命令历史：按方向键上翻
- `alias ll='ls -la'`
- Shell 函数
- 作业控制：`&` 后台、`jobs`、`fg`
- 通配符：`*.txt`
- Tab 补全

这些都是 Bash 提供的交互功能。

---

## 4. Bash 的名字

Bash 全称是 **Bourne Again SHell**，是对早期 Unix 的 `sh`（Bourne shell）的增强重写版，由 GNU 项目维护，后来成了大多数 Linux 发行版的默认 Shell。

其他 Shell 还有：

- `sh`：POSIX 基础 Shell
- `zsh`：功能强，很多开发者用
- `fish`：交互体验友好
- `dash`：轻量、启动快，Ubuntu 的 `/bin/sh` 常指向它

Bash 本身兼容大部分 POSIX `sh` 语法，但多了很多扩展。

---

## 5. 怎么查看当前用的是哪个 Shell？

### 最直接：`echo $0`

```bash
echo $0
```

通常会输出：

- `-bash` 或 `/bin/bash`：说明当前在 Bash
- `-zsh`：当前在 Zsh
- `fish`：当前在 Fish
- `sh`：当前在 sh

前面的 `-` 表示这是一个登录/交互式 Shell，不影响判断。

### 看当前进程的绝对路径：`readlink /proc/$$/exe`

```bash
readlink /proc/$$/exe
```

`$$` 是当前 Shell 的进程号，`/proc/$$/exe` 指向真正运行的程序。输出类似：

```text
/usr/bin/bash
```

这个最准，能直接看到实际二进制文件。

### 用 `ps` 看当前 Shell 进程

```bash
ps -p $$
```

输出里 `CMD` 或 `COMMAND` 那一列就是当前 Shell，例如：

```text
  PID TTY          TIME CMD
 1234 pts/0    00:00:00 bash
```

---

### ⚠️ 注意：`echo $SHELL` 不一定代表“当前 Shell”

```bash
echo $SHELL
```

它显示的是你**默认登录 Shell**，通常来自 `/etc/passwd`，比如：

```text
/bin/bash
```

但如果你在 Bash 里手动敲了 `zsh` 切换进去，`$SHELL` 可能还是 `/bin/bash`，而当前实际是 Zsh。

所以：

- **看当前正在用的**：`echo $0` 或 `readlink /proc/$$/exe`
- **看账号默认 Shell**：`echo $SHELL`

---

## 一句话总结

**Bash = 你敲命令时站在你和内核之间的那个解释器。它读你的命令/脚本，解析语法、处理变量和管道，然后调用外部程序或自己执行内建操作；同时它给每个终端会话维护 `PATH`、环境变量、当前目录、命令历史等“工作环境”。**

你之前做的 `.bashrc`、`source`、`export`、`nvm`、`PATH` 问题，本质上都是在和 Bash 的会话环境打交道。