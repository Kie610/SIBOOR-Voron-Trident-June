# 公式ドキュメント抜粋（原文アーカイブ）

リンク切れ・ページ改訂に備えて、参照した一次情報の要点を原文（英語）のまま残します。
取得日: **2026-07-30**

---

## 1. BTT CB2 Wiki — Flashing the System

出典: https://bttwiki.com/CB2.html

### Write System to MicroSD Card

> 1. Download the balenaEtcher software from balena.io/etcher, install, and run it.
> 2. Insert the MicroSD card via a card reader.
> 3. Select your downloaded image.
> 4. Select the MicroSD card and click "Flash" (WRITE the image will format the MicroSD card.
>    Be careful not to select the wrong storage device, otherwise the data will be formatted).
> 5. Wait for the process to complete.

### Writing System onto eMMC — Using RKDevTool (Windows)

> 1. Download and unzip RKDevTool.zip from the GitHub repo bigtreetech/CB2 to your computer.
> 2. **DO NOT** insert a MicroSD card. Turn the DIP switch 4 (USBOTG) and 3 (RPIBOOT) to the ON
>    position to enter BOOT mode. Then, connect the Type-C cable to the computer.
> 3. Install the driver: In "Device Manager", if you see "Unknown Device", it indicates that the
>    computer is missing drivers. Open the DriverAssistant tool in the downloaded RKDevTool folder,
>    click "①Uninstall Driver", then click "② Install Driver" to ensure that the latest version of
>    the driver is installed. After the installation is complete, hold down the "Recovery" button,
>    replug the Type-C cable. "Device Manager" should now recognize a "Rockusb Device", indicating
>    that the driver installation is successful.
> 4. Open the "RKDevTool" software: ... The software will recognize a "LOADER" or "MASKROOM" device.
>    Select the system to be written (**the OS image must be unzipped as a .img file beforehand;
>    RKDevTool does not support directly writing compressed .xz files**). Check "Write by Address".
>    Click "Run" to start writting the system. "Download image OK" indicates that the system has
>    been successfully burned.
> 5. After writing is complete, toggle the USB OTG switch to the OFF position to boot normally.
>    **Note: Files on the eMMC cannot be accessed by the computer like those on a MicroSD card,
>    so you cannot modify the system.cfg configuration file to set up the WiFi network.**
>    Instead, use an Ethernet cable or USB-to-UART connection to configure the terminal.

### Writing System onto eMMC Using a MicroSD Card

> First, write the system onto the MicroSD card. Then, insert the MicroSD card into the
> motherboard's card slot and wait for the system to boot. Connect to the system terminal via
> Ethernet cable, WiFi, or USB to UART, and log in to the system.
>
> Execute the command `sudo nand-sata-install`. In the interface that pops up, select
> **2 Boot From eMMC - system on eMMC** and then select OK. Select "Yes" to start erasing and
> writing the system onto the eMMC. Choose the filesystem "1 ext4" and then select "OK".
> Wait for the writing process to complete. Upon completion, you will be prompted whether to
> power off. Select "Power off" to shut down the system.
> After the system has powered down, disconnect the power supply, remove the MicroSD card,
> and then reconnect power. The system should now boot from the eMMC.

### Erasing eMMC

> When using a MicroSD card as the system card instead, it's best to erase the data on the eMMC
> to prevent the motherboard from booting from it by mistake.
>
> **Using RKDevTool (Windows) to Erase eMMC**: ... The software will recognize a LOADER device.
> If it recognizes MASKROOM, it indicates there is no data in the eMMC, hence no erase operation
> is necessary. Click Advanced Function. Click EraseAll to begin erasing data from the eMMC.
> "Erasing sectors success" indicates the erasure is complete.
>
> **Erasing eMMC After Booting from MicroSD Card**: Run the command `sudo mkfs /dev/mmcblk1`
> and then enter `y` to confirm.

### SW1 Button Explanation

> Pressing and holding down SW1 will short-circuit the eMMC signal line to GND,
> prohibiting communication between SoC and eMMC.

### Setting Up WiFi / Configuring Overlays / Configuring the Display

> After the system image has been written, the MicroSD card will have a FAT32 partition
> recognized by the computer. In this partition, there is a `system.cfg` file. Open it and
> replace `Your SSID` with your actual WiFi name and `Your Password` with the actual password.
>
> Open the `armbianEnv.txt` file in the BOOT partition and set the values for overlays.
> The configuration file supports only one line of overlays at a time; if multiple overlays are
> enabled, only the last line will take effect. If you need multiple overlays, place the contents
> of multiple configurations on the same line separated by a space. For example:
> `overlays=dsi mcp2515 i2c1`
>
> The default overlay is set to "hdmi," meaning the system uses an HDMI screen by default.
> This can be changed to match the actual screen being used, such as:
> `hdmi`: HDMI screen / `dsi`: DSI screen / `tft_35`: SPI Screen
> ... Only one screen type can be used at a time.
>
> To configure KlipperScreen, open the `system.cfg` file in the BOOT partition.
> Set the screen type with the parameter `ks_src`, and the rotation angle with `ks_angle`.

### Precautions

> **Boot from eMMC**: When booting from eMMC, do not insert a MicroSD card.
> When booting from a MicroSD card, it is necessary to erase the data in the eMMC.
>
> About 10 seconds after powering on, the system enters the kernel phase. At this time,
> the blue light stays on, and the green light flashes continuously, indicating that the
> system is running normally.
>
> The PCIe M.2 interface does not support hot-plugging; the solid-state drive must be
> connected in advance for the device to be recognized.

### Login

> CB2 image **minimal**: `root` / `root` （only the administrator account; after the first boot,
> the system will guide the user to create their own ordinary account in the terminal）
> CB2 image **with Klipper**: `biqu` / `biqu`, root account `root` / `root`

---

## 2. BTT CB1 readme — `system.cfg` の各項目

出典: https://github.com/bigtreetech/CB1/blob/master/readme.md

> After the OS writes to the SD card, there is a FAT32 partition named `BOOT`,
> open `system.cfg` file with `Notepad` or `VSCode`.
>
> ```
> hostname="BIGTREETECH-CB1"
> ```
> Uncomment to set the hostname of the device.
>
> ```
> ks_src="HDMI-1"
> ks_angle="normal"
> ```
> Uncomment to set the parameters for KlipperScreen display rotation, `ks_src` is the screen type,
> `ks_angle` is the rotation angle (if the screen is `TFT35`, you need to set
> `param_tft35_spi_rotate` in `armbianEnv.txt` additionally)
>
> ```
> WIFI_SSID="Your SSID"
> WIFI_PASSWD="Your Password"
> ```
> Uncomment to set the WiFi parameters. ... The space character can be parsed normally without
> additional escape character. For example: `WIFI_SSID="CB1 Tester"`

---

## 3. SIBOOR — Initial Startup（Dec/05）

出典: https://docs.siboor.com/siboor-trident-june/the-build/initial-startup-dec-05

### Check Wiring（通電前）

> Before powering on, perform a final check of all connections:
> 110/220V wiring section / 5V/24V wiring section / Ensure all jumpers are inserted in the
> correct positions / Verify all drivers are inserted into the appropriate driver slots and
> properly seated
>
> Even with professional expertise, please do not skip the inspection steps, as this could lead
> to the following issues, potentially causing irreversible damage:
> - **110/220V Short Circuit**: The circuit breaker for the power supply area will trip immediately.
> - **24V Short Circuit**: The printer will fail to start, and the 24V power supply will enter
>   automatic protection mode.
> - **Mainboard 5V Short Circuit**: The mainboard MCU will be damaged.
> - **Hotend Toolboard 5V Short Circuit**: The MCU, 5V power supply module, and Cartographer
>   will be damaged.
>
> **2024/8/16**: The voltage jumper caps for Z0/Z1/Z2 have been adjusted to VIN of the mainboard.
> This modification is intended to prevent damage to the three TMC2209 drivers on the Z-axis when
> users upgrade the XY axis to 48V.

### Upload the CFG file

> Due to the absence of the correct CFG configuration file, the system will encounter an error.
> Please download the appropriate `Printer.cfg` configuration file, upload it, and then rename
> the uploaded file to `printer.cfg`.

改訂履歴:

> **2024/12/05**: Fixed the pin assignment error for [controller_fan] and [driver_fan].
> Changed from `PF8` to `PF6`.
> **2024/11/26**: Removed the LED macros and content related to heat soak from the
> [gcode_macro PRINT_START].
> **2024/10/29 (important)**: Update the Cartographer Probe configuration to the latest version,
> with Survey Touch set as the default mode. If you encounter the error:
> **"Unknown pin chip name 'probe'"**, please refer to Cartographer to Survey Touch Mode.
> **2024/9/21**: Removed the SAVE_CONFIG section at the end. In the previous configuration,
> due to formatting issues, the newly saved calibration data could not be properly applied.
> Even after calibrating the cartographer model, the Z-axis could not home correctly.
> Additionally, the extruder motor direction has been reversed.
> **2024/9/13**: ... the cycle time for all fan configurations has been updated to 0.00003
> **2024/8/24**: Added code lines to redefine the M106 command so that FAN0/FAN2/FAN3 can be
> properly controlled within the slicing software.

### Enter the UUID

> After restarting, if the system still prompts an error about being unable to read the UUID,
> it's because each CAN device in a Trident June kit has a unique UUID. Therefore, you need to
> obtain the correct UUID and enter it in the appropriate place in the `printer.cfg` file.
>
> In the Trident June kit, there are a total of three CAN devices: the MANTA M8P board,
> the EBB 2209 RP2040 CAN hotend toolboard, and the Cartographer V3 inductive leveling sensor.
>
> Disconnect the cable connector indicated by the red circle in the image below; at this point,
> only the mainboard will have CAN communication.
>
> Double-click to enter `Printer.cfg`, click the `DEVICES` button in the upper right corner,
> and then click `Refresh`. At this point, you will obtain the UUID of the mainboard.
> Find the configuration line for `[mcu]`, and paste the copied UUID into the corresponding field.
> After completing the entry, click `SAVE & RESTART` in the upper right corner.
>
> ```
> [mcu]
> canbus_uuid: 41cbab4642d7
> ```
>
> Since the UUIDs for the two remaining CAN devices have not been entered, there will still be an
> error after restarting. At this point, connect the MANTA M8P board and the EBB 2209 RP2040 CAN
> hotend toolboard with their respective cables.
>
> Re-enter `printer.cfg` and use the device function in the upper right corner to refresh the UUID.
> Since the correctly connected CAN `DEVICES` will not be read again, the UUID at this point comes
> from the EBB 2209 RP2040 CAN hotend toolboard.
>
> **Note: If the UUID of the MANTA M8P board has not disappeared, you can ignore it and only use
> the second UUID that appears after refreshing.**
>
> ```
> [mcu EBBCan]
> canbus_uuid: 2733cea0ce24
> ```
>
> After the restart is complete, connect the EBB 2209 RP2040 CAN hotend toolboard and
> Cartographer V3 inductive leveling sensor with their respective cables. ...
> the UUID at this point comes from the Cartographer V3.
>
> ```
> [scanner]
> canbus_uuid: da9011b7aec6
> ```

---

## 4. SIBOOR — Cartographer to Survey Touch mode（Nov/26）

出典: https://docs.siboor.com/siboor-trident-june/faq-oct-17/cartographer-to-survey-touch-mode-nov-26

> **Classic Mode**: It uses the traditional scanning method as the Z-axis endstop, determining the
> nozzle's position by reading frequency changes. However, the frequency is affected by both the
> bed distance and the coil temperature, requiring temperature compensation.
> **Survey Touch Mode**: It doesn't focus on absolute frequency values but detects when the rate
> of frequency change occurs, indicating that the nozzle has touched the bed. This method doesn't
> require temperature compensation.
>
> - Update the Cartographer software in the system to the latest version to support Survey Touch Mode.
> - Flash the Cartographer V3 probe with firmware version 5.0.0 or above.
> - The latest version should be: **CARTOGRAPHER 5.0.0**. The lower half shows the version of the
>   Cartographer software: **v1.0.0-59-xxxxxxxx**. To ensure compatibility with Survey Touch Mode,
>   look for a number that is **50 or higher**.
>
> ```bash
> cd ./cartographer-klipper
> git pull
> ./install.sh
> ```
>
> ```bash
> bash <(wget -qO - firmware.cartographer3d.com/firmware.sh)
> ```
> Type "yes" and press Enter, then wait for the katapult toolkit to download.
> Enter `6` to select the option to flash the firmware via CANBUS.
> Enter `1` to select "with Survey Touch."
> Enter `1` to select the `Survey_Cartographer_CAN_1000000_8kib_offset.bin` file for flashing.
> ... In certain situations, you will be prompted to enter a password. Please enter 'biqu'.
> To ensure proper operation, type "r" and press Enter to restart the system.

---

## 5. SIBOOR — CB2 Timer too close

出典: https://docs.siboor.com/siboor-trident-june/faq-oct-17/new-cb2-timer-too-close

> Adjusting the `TRSYNC_TIMEOUT` parameter in Klipper can alleviate this issue.
> The default value is **0.025 seconds**. Increasing it to **0.05 seconds** allows for more time
> margin to accommodate higher system delays.
>
> ```bash
> cd ~/klipper
> nano klippy/mcu.py
> ```
> Look for `TRSYNC_TIMEOUT = 0.025` and change it to `TRSYNC_TIMEOUT = 0.05`.
>
> ```bash
> sudo service klipper restart
> ```

---

## 6. BTT Manta M8P V2.0 Wiki — Firmware

出典: https://bttwiki.com/M8P-V2_0.html

> A BOOT button is provided for DFU firmware updates.
> The MCU firmware can be upgraded through an SD card or through the "make flash" command in
> Klipper to update the MCU firmware via DFU.
>
> **Update Firmware**: rename `klipper.bin` to "firmware.bin", copy it to the root directory of
> the SD card, insert the SD card into the MANTA M8P SD card slot, press the reset button or
> power on again, and the firmware will be automatically updated. After the update is complete,
> the "firmware.bin" in the SD card will be renamed to "FIRMWARE.CUR".
>
> If you can find the MCU's Klipper device ID using `ls /dev/serial/by-id/`, you can directly enter
> `make flash FLASH_DEVICE=/dev/serial/by-id/usb-Klipper_stm32h712xx_...-if00`
> ... After the burning is completed, there will be a `dfu-util: Error during download get_status`
> error message, **which can be ignored**.
>
> **eMMC flashing (CM4)**: Toggle switches 4 (USBOTG) and 3 (RPIBOOT) to ON to enter BOOT mode.
> ... to avoid problems caused by insufficient computer USB power supply, it is recommended to use
> an external 24V power supply for the motherboard ...
> After the writing is completed, power off and toggle switches 4 (USBOTG) and 3 (RPIBOOT) back to OFF.
>
> **Precautions**: Power off before connecting/disconnecting anything except USB, HDMI and Ethernet.
> Includes enabling eMMC flashing.

---

## 7. Dr. Klipper — CB2 + Manta M8P (Bridge) + SB2209（非公式・実践手順）

出典: https://drklipper.de/doku.php?id=klipper_faq%3Aklipper_0_auf_100%3Abtt_cb2_manta_m8p_bridge_sb2209
（原文はドイツ語。コマンド部分のみ抜粋）

### Manta M8P V2.0 — Katapult (USB / DFU)

```
Micro-controller Architecture (STMicroelectronics STM32)
Processor model (STM32H723)
Build Katapult deployment application (Do not build)
Clock Reference (25 MHz crystal)
Communication interface (USB (on PA11/PA12))
Application start offset (128KiB offset)
[*] Support bootloader entry on rapid double click of reset button
[*] Enable Status LED
(!PC3)  Status LED GPIO Pin
```

> Wichtig: Hier wird als Communication interface **USB** ausgewählt, **nicht CAN**!
> Sonst ist später kein Update möglich!
> （重要: Katapult の通信インターフェースは USB を選ぶこと。CAN にすると後で更新できなくなる）

```bash
dfu-util -R -a 0 -s 0x08000000:mass-erase:force -D ~/katapult/out/katapult.bin
# MASS_ERASE でエラーが出る場合
dfu-util -R -a 0 -s 0x08000000:force -D ~/katapult/out/katapult.bin
```

### Manta M8P V2.0 — Klipper (USB to CAN bridge)

```
[*] Enable extra low-level configuration options
Micro-controller Architecture (STMicroelectronics STM32)
Processor model (STM32H723)
Bootloader offset (128KiB bootloader)
Clock Reference (25 MHz crystal)
Communication interface (USB to CAN bus bridge (USB on PA11/PA12))
CAN bus interface (CAN bus (on PD0/PD1))
(1000000) CAN bus speed
```

```bash
make -j4 flash FLASH_DEVICE=/dev/ttyACM0
```

### SBC — can0 インターフェース

> Achtung: die Bitrate von 1000000 muss auch in der Board Firmware eingestellt werden!
> （注意: 1000000 のビットレートはボード側ファームでも設定されている必要がある）

```bash
sudo nano /etc/network/interfaces.d/can0
```

```
allow-hotplug can0
iface can0 can static
    bitrate 1000000
    up ifconfig $IFACE txqueuelen 1024
```

```bash
ip a
# can0: <NOARP,UP,LOWER_UP,ECHO> mtu 16 qdisc pfifo_fast state UP group default qlen 1024
# DOWN の場合:
sudo systemctl restart networking.service
sudo ip link set can0 up type can bitrate 1000000
```

### CAN Query

```bash
sudo systemctl stop klipper.service
~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0
# Found canbus_uuid=fa5ad324b369, Application: Klipper
# Total 1 uuids found
```

> Wird bei diesem Schritt kein Board gefunden, hilft oft ein Reset am Board
> （このステップでボードが見つからない場合、ボードのリセットが有効なことが多い）

### SB2209 (RP2040) — Katapult

```
Micro-controller Architecture (Raspberry Pi RP2040)
Flash chip (W25Q080 with CLKDIV 2)
Build Katapult deployment application (Do not build)
Communication interface (CAN bus)
(4) CAN RX gpio number
(5) CAN TX gpio number
(1000000) CAN bus speed
[*] Support bootloader entry on rapid double click of reset button
[*] Enable Status LED
(gpio26) Status LED GPIO Pin
```

```bash
make flash FLASH_DEVICE=2e8a:0003
```

### SB2209 — Klipper（CAN 経由）

```
[*] Enable extra low-level configuration options
Micro-controller Architecture (Raspberry Pi RP2040)
Bootloader offset (16KiB bootloader)
Communication interface (CAN bus)
(4) CAN RX gpio number
(5) CAN TX gpio number
(1000000) CAN bus speed
```

```bash
~/klippy-env/bin/python3 ~/katapult/scripts/flash_can.py -i can0 -f ~/klipper/out/klipper.bin -u <uuid>
```

### CAN 終端

> Am U2C Board den Jumper 120R setzen / Am EBB Board den Jumper 120R setzen
> Es müsste zwischen CAN H und CAN L ca. **60 Ω** ergeben.

### 接続テスト

```bash
~/klippy-env/bin/python ~/klipper/klippy/console.py -c can0 <uuid>
# ==================== connected ====================
```

---

## 8. Dr. Klipper — BTT Pi2 / CB2 イメージの既知問題

出典: https://drklipper.de/doku.php?id=klipper_faq:sbcs:btt_pi2_cb2_image_probleme

- **Raspberry Pi 用イメージは CB2 / Pi2 では動かない。** 必ず BTT 提供のイメージを使う
- Raspberry Pi Imager の「設定を書き込む」は**イメージと互換性がないので使えない**
- `minimal` イメージには `root` ユーザしかなく、**初回起動時にコンソールで一般ユーザを作らされる**
- 古いカーネル（4.19）と古い `arm-none-eabi-gcc` のため **Katapult が正常にビルドできない**
  → 回避策: `git checkout 3e23332` / 別マシンでビルドして `.bin` をコピー
- `/etc/apt/sources.list` の deb 行がコメントアウトされており `apt install` が失敗する
- **HDMI ohne Funktion**: MANTA M8P V2 上で HDMI を正しく設定してもどの出力にも映像が出ない、
  という報告あり（BTT 純正イメージ v1.0.5.1 / 2024-06-19 世代）
