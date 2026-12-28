# E130 蓝牙使用笔记

## 硬件与固件信息

- 机型：Lenovo ThinkPad E130
- 蓝牙芯片：Broadcom BCM43142A0（Wi-Fi + 蓝牙二合一）
- USB ID：`04ca:2007`
- 内核识别名：`Lite-On Technology Corp. Broadcom BCM43142A0 Bluetooth Device`
- 所需固件：`/lib/firmware/brcm/BCM43142A0-04ca-2007.hcd`
- 控制器地址：`20:68:9D:D1:8C:8B`
- 主机名：`e130-arch`
- 软件：`bluez 5.88-1`、`bluez-utils 5.88-1`
- 服务：`bluetooth.service` 已 enabled + active

## 已完成的配置

1. 安装蓝牙工具：
   ```bash
   sudo pacman -S bluez bluez-utils usbutils
   ```

2. 启用服务：
   ```bash
   sudo systemctl enable --now bluetooth
   ```

3. 固件补丁：

   BCM43142A0 默认缺少 `.hcd` 补丁固件，曾用临时目录运行社区修复脚本：

   ```bash
   cd /tmp
   git clone https://github.com/birajrai/bcm43142a0-bluetooth-fix.git
   cd bcm43142a0-bluetooth-fix
   ./install.sh
   ```

   固件安装到 `/lib/firmware/brcm/BCM43142A0-04ca-2007.hcd` 后，重新加载驱动：

   ```bash
   sudo modprobe -r btusb btbcm
   sudo modprobe btusb
   ```

   验证：

   ```bash
   bluetoothctl list
   sudo dmesg | grep -i "bluetooth\|patch"
   ```

   成功标志：
   - `dmesg` 出现 `BCM43142A0 'brcm/BCM43142A0-04ca-2007.hcd' Patch`
   - `build 0279`
   - `bluetoothctl list` 显示 `Controller 20:68:9D:D1:8C:8B e130-arch [default]`

4. 临时目录已可删除：
   ```bash
   rm -rf /tmp/bcm43142a0-bluetooth-fix
   ```

## 连接蓝牙鼠标步骤

### 1. 鼠标进入配对模式

长按鼠标底部/顶部的蓝牙按钮 3–5 秒，直到指示灯快闪。

### 2. 进入 bluetoothctl 并扫描

```bash
bluetoothctl
```

依次输入：

```text
power on
agent on
default-agent
scan on
```

等待几秒，找到鼠标名称和 MAC 地址（如 `XX:XX:XX:XX:XX:XX`）。

### 3. 配对、信任、连接

把 `XX:XX:XX:XX:XX:XX` 换成鼠标地址：

```text
scan off
pair XX:XX:XX:XX:XX:XX
trust XX:XX:XX:XX:XX:XX
connect XX:XX:XX:XX:XX:XX
```

看到 `Connection successful` 即连接成功。

### 4. 退出

```text
quit
```

## 常见问题与处理

### 配对时要求输入 PIN

尝试输入：

```text
0000
```

部分 ThinkPad 蓝牙鼠标需要。

### 连上后不久自动断开

编辑：

```bash
sudo vim /etc/bluetooth/input.conf
```

加入或确认：

```ini
IdleTimeout=0
```

然后重启服务：

```bash
sudo systemctl restart bluetooth
```

### 罗技 BLE 鼠标配对后不动

在 `bluetoothctl` 中对鼠标执行：

```text
unblock
```

然后：

```text
power off
power on
```

重新连接。

### 以后日常使用

配对并 trust 后，下次打开鼠标电源通常会**自动连回** `e130-arch`，不需要再手动 `bluetoothctl`。

如果没自动连上，可手动：

```bash
bluetoothctl connect XX:XX:XX:XX:XX:XX
```

## 常用检查命令

```bash
bluetoothctl list
bluetoothctl devices
bluetoothctl info XX:XX:XX:XX:XX:XX
systemctl status bluetooth --no-pager
sudo dmesg | grep -i "bluetooth\|patch"
rfkill list bluetooth
```

## 备注

- 固件放在 `/lib/firmware/brcm/`，重启后保留。
- 内核升级后 `btusb` 会自动重新加载该固件，一般不需要重跑修复脚本。
- 若蓝牙控制器再次消失，先查 `sudo dmesg | grep -i bluetooth` 是否提示固件缺失。
- 连接蓝牙音频设备（耳机/音箱）时，A2DP 端点已由 bluez 注册；若连上没声音，再查 PulseAudio/PipeWire 音频路由。
# systemd 服务启用/禁用命令笔记

## 禁用开机自启

```bash
sudo systemctl disable bluetooth
```

- 移除 systemd 的开机自启符号链接。
- 不删除软件、固件或配置文件。
- 不会停止当前正在运行的服务。

如需同时停止当前运行的服务：

```bash
sudo systemctl disable --now bluetooth
```

## 启用开机自启

```bash
sudo systemctl enable bluetooth
```

- 重新建立 systemd 开机自启符号链接。
- 下次开机自动启动服务。

如需同时立即启动：

```bash
sudo systemctl enable --now bluetooth
```

## 手动停止/启动（不影响开机自启状态）

```bash
sudo systemctl stop bluetooth
sudo systemctl start bluetooth
```

## 查看状态

```bash
systemctl is-enabled bluetooth
systemctl is-active bluetooth
systemctl status bluetooth --no-pager
```

## 备注

- `disable` 只取消开机自启，不删 `/usr/lib/systemd/system/bluetooth.service`。
- 蓝牙固件 `/lib/firmware/brcm/BCM43142A0-04ca-2007.hcd` 不受 enable/disable 影响。
- 以后想重新用蓝牙，执行 `sudo systemctl enable --now bluetooth` 即可恢复。
