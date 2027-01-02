# 如何用 Polybar 自定义 Linux 桌面（原文翻译）
原文：*How I Configure Polybar to Customize My Linux Desktop*（It's FOSS）

> 本文分享我用 Polybar 定制 Linux 桌面的方法，适合作为入门教程，帮你理解 Polybar 的配置思路。
>
> GNOME、KDE、Xfce 这些主流桌面环境自带面板，用来启动程序、切换工作区、查看系统状态。Linux 的一大魅力就是自由定制，如果你想要更灵活、更好看的状态栏，可选方案很多，**Polybar** 是其中非常优秀的一个。它速度快、高度可定制，颜值不错，配置门槛也友好。
>
> 如果你在用 X11 环境，例如 i3 窗口管理器，甚至 Xfce，Polybar 可以大幅提升桌面观感，把重要信息放在随手可见的位置，更好利用屏幕空间。
>
> 本文不能替代官方 Polybar Wiki，定制的时候建议对照 Wiki 一起看，它更适合新手作为入门辅助材料。

## 安装 Polybar
> 提示：下面大部分修改都是用户级配置。如果你怕折腾坏主系统，可以准备虚拟机或者备用机器测试。

Polybar 比较流行，主流发行版官方源基本都有：
- Debian / Ubuntu：
  ```bash
  sudo apt install polybar
  ```
- Arch Linux：
  ```bash
  sudo pacman -S polybar
  ```
- Fedora：
  ```bash
  sudo dnf install polybar
  ```

装好之后，直接运行下面命令，可以先用默认配置启动：
```bash
polybar
```
之后把它加到自启列表，登录时自动加载状态栏。

## 初始配置准备
如果你不想用默认配置，打算从零手写：

先创建配置目录：
```bash
mkdir -p ~/.config/polybar
```
再新建配置文件：
```bash
touch ~/.config/polybar/config.ini
```

现在配置文件是空的，接下来开始写配置。

### 配置文件结构
Polybar 配置结构清晰，大致分为四块：
1. **colors（颜色）**：定义全局颜色，供整条状态栏调用
2. **bar（状态栏本体）**：定义这一条状态栏的整体属性
3. **modules（模块）**：各个独立的状态栏组件
4. **scripts（外部脚本）**：不属于配置文件内部，是扩展功能的 shell / 其他脚本

## 定义颜色
不建议到处硬写十六进制色值，后期统一改配色会很麻烦。在配置开头统一定义颜色变量，方便批量修改。

示例：
```ini
[colors]
background = #282A2E
window-background = #DE282A2E
background-alt = #373B41
border-color = #0027A1B9
foreground = #C5C8C6
primary = #88c0d0
secondary = #8ABEB7
alert = #A54242
disabled = #707880
aurora-blue = #27A1B9
aurora-orange = #FF9535
aurora-yellow = #FFFDBB
aurora-green = #53E8D4
aurora-violet = #8921C2
nord-background = #4c566a
```

引用颜色变量写法：
```ini
key = ${colors.变量名}
```
例如给模块设置前景色：
```ini
foreground = ${colors.foreground}
```

好处：以后想换整套配色，只需要替换 `[colors]` 区块，不用逐个修改所有模块。

## 设置状态栏（Bar）
简单理解：`bar` 区块就是你看到的那条面板，承载所有模块。Polybar 支持同时定义多条状态栏，这也是它名字“Poly（多）bar”的由来，每条可以独立配置模块。

格式：
```ini
[bar/状态栏名称]
选项 = 值

[bar/第二条状态栏名称]
选项 = 值
```
比如你同时做顶部栏和底部栏：
```ini
[bar/mytopbar]
options = values

[bar/mybottombar]
options = values
```
只启动顶部栏：
```bash
polybar mytopbar
```

### 状态栏详细配置示例
```ini
[bar/mytopbar]
monitor = HDMI-1
width = 100%
height = 20pt
radius = 5
fixed-center = true
background = ${colors.window-background}
foreground = ${colors.foreground}
line-size = 3pt
border-size = 2.5pt
border-color = ${colors.border-color}
padding-left = 0
padding-right = 0
module-margin = 1
separator = "|"
separator-foreground = ${colors.disabled}
font-0 = "JetBrains Mono:size=10;3"
font-1 = monospace;2
font-2 = "FiraCode Nerd Font:size=11;2"
font-3 = "Symbols Nerd Font:size=20;4"
modules-left = mymenu ewmh
modules-center = date temperature pacupdate
modules-right = pulseaudio memory cpu eth magic-click sessionLogout
enable-ipc = true
```

重点参数说明：
- `monitor`：指定在哪一块显示器上显示，用 `xrandr` 查看显示器名称；多屏可以分别定义多条 bar。
- `separator`：模块之间的分隔符，可以是文字、Nerd Font 图标（前提字体已安装）。
- `font-n`：回退字体列表，顺序靠前的优先加载；Nerd Font 一般放在这里，用来显示图标。
- `modules-left / modules-center / modules-right`：控制模块放在状态栏左、中、右位置，填写模块名字。
- `enable-ipc`：开启进程间通信，脚本、外部程序可以实时给 Polybar 发指令，例如重载、更新模块。

其余参数大多见名知意，更多选项参考官方 Wiki。

## 模块（Modules）
前面 `modules-left` 这类里面写的名字，就是调用模块。模块必须单独定义，告诉 Polybar 该显示什么内容。

通用模块模板：
```ini
[module/模块名称]
type = 模块类型
选项1 = 值1
选项2 = 值2
```
模块类型可以在 Polybar Wiki 查到，例如 CPU 模块 `type = internal/cpu`。

### 1. 工作区 Workspaces
用 `internal/xworkspaces` 模块展示工作区，适合 i3、Xfce 等支持 EWMH 的窗口管理器。

示例：
```ini
[module/ewmh]
type = internal/xworkspaces
icon-0 = 1;
icon-1 = 2;󰚢
icon-2 = 3;
icon-3 = 4;
icon-4 = 5;
icon-5 = 6;
icon-6 = 7;
icon-7 = 8;
icon-8 = 9;
icon-9 = 10;
format = <label-state>
format-font = 2
#group-by-monitor = false
#pin-workspaces = false
label-active = %icon%
label-active-background = ${colors.background-alt}
label-active-foreground = #00000000
label-active-padding = 2
label-occupied = %icon%
label-occupied-padding = 1
label-urgent = %icon%
label-urgent-background = ${colors.primary}
label-urgent-padding = 1
label-empty = %icon%
label-empty-foreground = ${colors.disabled}
label-empty-padding = 1
```

- `icon-N`：N 对应工作区编号，设置图标。Xfce 这类桌面，工作区数量由桌面本身控制，要提前在系统设置建好对应数量虚拟桌面。
- `format = <label-state>`：按工作区状态（激活、占用、空、紧急）渲染。
- `%icon%`：会自动替换成上面定义的图标。
- 图标使用 Nerd Font 时，颜色跟随前景色设置。

### 2. 时间日期
状态栏几乎必备，模块类型 `internal/date`。

```ini
[module/date]
type = internal/date
interval = 1.0
time = %I:%M %p
date = %d-%m-%Y
date-alt = "%{F#FF9535}%Y-%m-%d %I:%M:%S %p%{F-}"
label = %date% %time%
label-font = 5
label-foreground = ${colors.aurora-yellow}
format = 󱑂 <label>
format-prefix-font = 2
```

- `interval`：刷新间隔，单位秒。
- `time`、`date`：遵循 `strftime` 格式。
- `date-alt`：点击模块时切换显示的备用格式，带 `alt` 的配置一般都绑定点击动作。
- `%{F#RRGGBB} ... %{F-}`：Polybar 内联颜色标记，中间文字使用指定颜色，`%{F-}` 恢复原有颜色。
- `format`：用来在前面追加图标、文字。

### 3. 音量模块
支持鼠标滚轮调节音量，模块 `internal/pulseaudio`。

```ini
[module/pulseaudio]
type = internal/pulseaudio
format-volume-prefix-foreground = ${colors.primary}
format-volume = <label-volume> <ramp-volume>
label-volume = %percentage%%
use-ui-max = false
click-right = pavucontrol
label-muted = " Mute"
label-muted-foreground = ${colors.disabled}
format-muted = <label-muted>
format-muted-prefix = 󰝟
format-muted-prefix-font = 2
format-muted-padding = 1
; 音量阶梯图标
ramp-volume-0 = 󰝟
ramp-volume-1 = ▁
ramp-volume-2 = ▂
ramp-volume-3 = ▃
ramp-volume-4 = ▄
ramp-volume-5 = ▅
ramp-volume-6 = ▆
ramp-volume-7 = ▇
ramp-volume-8 = █
ramp-volume-font = 2
```

- `<ramp-volume>`：阶梯式可视化，按音量等级切换不同图标。CPU、内存模块也有类似 `ramp` 系列。
- `click-left / click-middle / click-right`：鼠标点击绑定命令，很多模块都支持。示例右键打开 `pavucontrol` 音量管理器。

### 4. 托盘 Tray
很多软件依赖系统托盘（Discord、Spotify、截图工具等）最小化到托盘。

```ini
[module/tray]
type = internal/tray
format-margin = 8px
tray-spacing = 8px
```

注意：**一个 X 会话只能有一个托盘提供者**。如果你的桌面本身自带托盘，再开启 Polybar 托盘容易冲突。

## 脚本与自定义模块
本文不深入讲解 bash / Python 脚本，但自定义模块是扩展 Polybar 能力非常重要的方式。

示例：Arch 检查更新模块（`custom/script`）
```ini
[module/pacupdate]
type = custom/script
exec = /home/$USER/.config/polybar/pacupdates.sh
interval = 1000
label = %output%
format-font = 3
click-left = notify-send "Updates:" "$(checkupdates)"
```

- `exec`：执行一条命令或者外部脚本路径。
- `interval`：多久执行一次。
- `%output%`：把脚本输出放到标签上。

通用自定义脚本模板：
```ini
[module/MODULE_NAME]
type = custom/script
exec = 命令或脚本路径
interval = 刷新秒数
label = %output%
format = <label>
format-prefix = "图标或文字 "
format-prefix-font = 字体索引
click-left = 左键执行命令
click-right = 右键执行命令
click-middle = 中键执行命令
```

还有 `custom/text`，适合静态文字、点击按钮：
```ini
[module/mymenu]
type = custom/text
format = <label>
format-padding = 2
label = "%{F#1A1B26} Menu%{F-}"
click-left = /home/sreenathv/.config/polybar/rofi.sh
format-background = ${colors.aurora-blue}
```

定义完模块，记得加到 `modules-left / center / right`，否则不会显示。

## 补充：polybar-themes 仓库
adi1090x 的 polybar 主题仓库，大量现成样式可以参考：
https://github.com/adi1090x/polybar-themes

## 收尾
除了上面这些，还有大量官方模块可以使用。作者在 GitHub 上放了一份带脚本的完整可用配置，可以参考学习。

希望这份教程对你的 Polybar 定制有帮助。有疑问欢迎在原文评论区留言。

