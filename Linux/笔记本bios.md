# ThinkPad E130 BIOS 设置与启动维护笔记

## 一、机器基础信息（BIOS Main 页记录）

- **机型**：Lenovo ThinkPad E130
- **Machine Type Model**：3358AN5
- **System-unit serial number**：LRG5K7M
- **System board serial number**：12PX733516M
- **BIOS 版本**：H4ET91WW (2.51)
- **BIOS 日期**：2013-01-11
- **EC / Embedded Controller 版本**：H4HT51WW (2.01)
- **CPU**：Intel(R) Core(TM) i3-3217U CPU @ 1.80GHz
- **内存识别**：4096MB
- **内置有线 MAC**：08 9E 01 6B E8 B0
- **系统盘**：WDC WD5000LPT-08G33T1（ATA HDD0）
- **UEFI Secure Boot**：Off

## 二、当前硬件状态前提

- **主电池**：已报废并**物理拆除**
  - 拆除前开机常出现：
    - 滴滴两声
    - `This system does not support batteries that are not genuine Lenovo...`
    - `Press the ESC key to continue.`
  - 拆除后：电池认证警告和滴滴声消失，启动流程恢复正常。
- **CMOS 电池**：可能老化，但目前插电状态下 BIOS 设置和日期时间能保持。
- **供电方式**：无主电池，仅靠电源适配器供电。
  - 尽量防止突然断电，否则 CMOS 设置可能丢失或日期回退。

## 三、启动相关设置（Startup）

### Boot Priority Order

```text
1. ATA HDD0 WDC WD5000LPT-08G33T1
2. USB HDD
```

**说明**：
- 保持内置硬盘为第一启动项。
- 不建议把 `USB HDD` 长期调到第一位；否则插普通 U 盘时可能先探测/尝试从 U 盘启动。
- 需要 U 盘救援时：插上 U 盘，开机按 **Fn + F12** 手动选 `USB HDD: Kingston DataTraveler G3`。

### Excluded from boot priority order

```text
USB CD
USB FDD
ATA HDD1
PCI LAN Realtek PXE B09 D00
```

### 其他 Startup 项

- **Network Boot**：`[PCI LAN: Realtek]`（保持默认，不影响常规硬盘启动）
- **UEFI/Legacy Boot**：`[Legacy Only]`
- **CSM Support**：`[Yes]`
- **Boot Mode**：`[Quick]`
- **Option Key Display**：`[Enabled]`
- **Boot device List F12 Option**：`[Enabled]`
- **Boot Order Lock**：`[Disabled]`

**关键点**：
- 系统是 **Legacy + GRUB**，必须保持 `Legacy Only` / `CSM Yes`。
- `Boot Order Lock` 必须保持 `Disabled`；之前设成 Enabled 时会导致启动顺序锁定、修改不生效或启动异常。

## 四、Config 页面当前设置

### USB

- **USB UEFI BIOS Support**：`[Enabled]`
- **Always On USB**：`[Enabled]`
- **Always On USB Charge in Off Mode**：`[Disabled]`
- **USB 3.0 Mode**：`[Auto]`

### Network

- **Wake On LAN**：`[AC Only]`
- **Ethernet LAN Option ROM**：`[Enabled]`
- **Wireless LAN and WiMAX Radios**：`[On]`

### Keyboard/Mouse

- **Fn and Ctrl Key swap**：`[Disabled]`
- **Change to "F1-F12 keys"**：`[Default]`
- **Fn Key Lock**：`[Disabled]`

**说明**：
- 曾尝试改成 Legacy，之后 F10 等按键行为变化，已改回 `[Default]`。
- 保持 Default 时，进 BIOS / Boot Menu 需要按：
  - 进 BIOS：**Fn + F1**
  - 启动菜单：**Fn + F12**

### Power

- **Intel(R) SpeedStep technology**：`[Enabled]`
- **CPU Power Management**：`[Enabled]`
- **Power On with AC Attach**：`[Disabled]`
- **Intel(R) Rapid Start Technology**：`[Enabled]`
- **Entry after**：`[3 hours]`

### Beep and Alarm

- **Password Beep**：`[Disabled]`
- **Keyboard Beep**：`[Enabled]`

### Serial ATA (SATA)

- **SATA Controller Mode Option**：`[AHCI]`

**关键点**：必须保持 `AHCI`，与 Arch Linux 安装一致。

### CPU

- **Core Multi-Processing**：`[Enabled]`
- **Intel(R) Hyper-Threading Technology**：`[Enabled]`

## 五、Date/Time

- 当前日期时间正确（插电运行时系统会同步 RTC）。
- 如果以后断电后时间回到 2013 年或 BIOS 设置丢失，说明 CMOS 备用电池也耗尽，需要更换带线 CMOS 电池。

## 六、操作按键备忘

- **进 BIOS**：开机出现 ThinkPad Logo 前按 **Fn + F1**
- **进 Boot Menu**：开机按 **Fn + F12**
- **保存退出**：**F10** → 选 `Yes`
  - 若 F10 无反应：切到 `Restart` 页 → `Exit Saving Changes` → `Yes`
- **恢复默认设置**：**F9**
  - 慎用；恢复默认后需重新检查 `Legacy Only`、`Boot Order Lock Disabled`、启动顺序和 `AHCI`。

## 七、故障处理备忘

### 1. 开机滴滴两声 + 黑亮屏 / 电池警告
- 先确认报废主电池是否已拆除。
- 该提示为联想非原装/报废电池认证警告，按 `Esc` 可继续，但拆掉电池后已解决。

### 2. 开机黑亮屏、无 ThinkPad Logo
- 可能原因：POST 状态异常、EC 残余电荷、外接设备干扰、硬盘/USB 探测问题。
- 处理顺序：
  1. 拔掉所有 USB 设备。
  2. 断开电源，长按电源键 30 秒释放残余电量，可重复 2–3 次。
  3. 插电源开机，等待 1–2 分钟，不要连续狂按按键。
  4. 轻按 **Fn + F1** 或 **Fn + F12** 尝试进 BIOS / Boot Menu。

### 3. 需要 U 盘进 Live 救援
- 插入 Kingston DataTraveler G3 U 盘。
- 开机按 **Fn + F12**。
- 选择 `USB HDD: Kingston DataTraveler G3` 回车。
- 不需要把 U 盘设为永久第一启动项。

### 4. 外接显示器导致鼠标“消失”
- 不是系统卡死，而是 Xorg 生成了幽灵扩展区域。
- 处理：
  ```bash
  xrandr --output HDMI-1 --off
  ```
- 当前正常状态：只有 `LVDS-1`，分辨率 `1366x768`，`VGA-1` / `HDMI-1` / `DP-1` 均为 `disconnected`。

## 八、当前 BIOS 最终状态一句话总结

**Legacy Only + CSM Yes + AHCI + Secure Boot Off + Boot Order Lock Disabled + 硬盘第一/U盘第二 + F1-F12 保持 Default（Fn+F1/Fn+F12）+ 主电池已拆 + 仅交流电使用。**