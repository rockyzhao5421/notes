# Gruvbox Dark Hard 终端 & Bash 配色配置总结
> 环境：Arch Linux + bash + Alacritty，目标：整体跟随 gruvbox-dark-hard 风格，配套 ls 颜色 + 自定义彩色 PS1 提示符

## 最终 ~/.bashrc 相关片段
```bash
# ~/.bashrc 追加片段，Gruvbox Dark Hard
# ls 颜色，使用 vivid 生成 gruvbox-dark-hard 配色
export LS_COLORS="$(vivid generate gruvbox-dark-hard)"
alias ls='ls --color=auto'
alias ll='ls -l'
alias la='ls -A'
alias lla='ls -lA'

# 彩色提示符 PS1（RGB 真彩色）
# \u 用户名：#689d6a（gruvbox 灰绿）
# @ 符号：#a89984（保留原有灰色）
# \h 主机名：#b8bb26（gruvbox 亮绿）
# \w 路径：#83a598
# \$ 提示符符号：#fabd2f
PS1='\[\e[38;2;104;157;106m\]\u\[\e[38;2;168;153;132m\]@\[\e[38;2;184;187;38m\]\h\[\e[0m\] \[\e[38;2;131;165;152m\]\w\[\e[0m\] \[\e[38;2;250;189;47m\]\$ \[\e[0m\]'

# grep 自动着色
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
```

## 配色说明
| 部分 | 色值 | 说明 |
| ---- | ---- | ---- |
| 用户名 `\u` | `#689d6a` | gruvbox aqua / 灰绿 |
| `@` 符号 | `#a89984` | 柔和灰色，保持不变 |
| 主机名 `\h` | `#b8bb26` | gruvbox 亮绿色 |
| 当前路径 `\w` | `#83a598` | 蓝色 |
| 提示符 `\$` | `#fabd2f` | 黄色 |

## Alacritty 配置（gruvbox-dark-hard）
路径一般：`~/.config/alacritty/alacritty.toml`
```toml
[colors.primary]
background = "#1d2021"
foreground = "#ebdbb2"

[colors.cursor]
text = "#1d2021"
cursor = "#fbf1c7"

[colors.normal]
black = "#282828"
red = "#cc241d"
green = "#98971a"
yellow = "#d79921"
blue = "#458588"
magenta = "#b16286"
cyan = "#689d6a"
white = "#a89984"

[colors.bright]
black = "#928374"
red = "#fb4934"
green = "#b8bb26"
yellow = "#fabd2f"
blue = "#83a598"
magenta = "#d3869b"
cyan = "#8ec07c"
white = "#fbf1c7"
```

## 配套 ls 颜色
- 使用 `vivid` 工具直接生成 `gruvbox-dark-hard` 的 LS_COLORS，不需要手动写一长串颜色规则
- 测试 ls 颜色效果：`ls --color=auto`；校验各类文件颜色可以自建测试目录，或者看 `icons`、`fonts` 目录

## 操作流程回顾
1. 测试 ls 颜色效果，确认 `vivid` 输出的 gruvbox 配色正常
2. 对比 gruvbox 自带各色：`#689d6a`、`#b8bb26`、红色系等
3. 需求：用户名灰绿，@ 保持灰色，主机名亮绿，其余路径、提示符颜色沿用旧方案
4. 修改原有 RGB 版本 PS1，不要多条 PS1 共存（后面的会覆盖前面）
5. 保存后执行 `source ~/.bashrc` 重载生效
6. Alacritty 加载 gruvbox-dark-hard 基础调色板，保证 ANSI 颜色统一

## 补充要点
- `LS_COLORS` 和 shell 的 PS1 是两套独立颜色体系，互不控制
- 256 色号和真彩色 RGB 可以按需选用；终端支持真彩色时优先 RGB，和 gruvbox 标准色更准
- 测试颜色可以直接在终端临时赋值 PS1，满意再写入 `.bashrc`
- Alacritty 本身的颜色只影响 ANSI 基础色，PS1 里写死的 RGB 不受它覆盖

## 生效命令
```bash
source ~/.bashrc
```

