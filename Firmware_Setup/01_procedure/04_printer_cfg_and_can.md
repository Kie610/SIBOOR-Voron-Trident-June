# 04. printer.cfg の適用と CAN UUID の取得

## 4-1. CAN の全体像（先に理解しておく）

```
  CB2 (Linux)
    │  USB (内部接続)
    ▼
  MANTA M8P V2.0  ← Klipper を "USB to CAN bus bridge" モードで書き込む
    │              ・PC から見ると USB シリアル
    │              ・同時に Linux 側に can0 (gs_usb) を生やす
    │              ・M8P 自身も CAN 上の 1 ノードとして UUID を持つ
    │  CAN (CAN-H / CAN-L / GND / 24V)
    ├──▶ EBB SB2209 (RP2040)   ← UUID を持つ
    │         │  CAN
    │         └──▶ Cartographer V3   ← UUID を持つ
```

**重要なポイント**

- `printer.cfg` の `[mcu]` は `canbus_uuid` + `canbus_interface: can0` を使う
  → つまり **M8P はシリアル接続ではなく CAN ノードとして扱われている**
- したがって、**M8P のファームが "USB to CAN bridge" でないと `can0` 自体が生えない**
  → `can0` がなければ、当然どの UUID も取得できない
- CAN の通信速度は本キット全体で **1000000 bps (1Mbps)** で統一されている
  （Cartographer の公式ファーム名も `Survey_Cartographer_CAN_1000000_8kib_offset.bin`）

## 4-2. printer.cfg の選択とアップロード

本リポジトリの [`Configure/Printer.cfg/`](../../Configure/Printer.cfg/) から
自機の構成に合うものを 1 つ選びます。

| ファイル | 構成 |
| --- | --- |
| `AWD_300_Model_TMC2240.cfg` | AWD / 300mm / XY ドライバ TMC2240 |
| `AWD_300_Model_TMC5160.cfg` | AWD / 300mm / XY ドライバ TMC5160 |
| `AWD_350_Model_TMC2240.cfg` | AWD / 350mm / TMC2240 |
| `AWD_350_Model_TMC5160.cfg` | AWD / 350mm / TMC5160 |
| `2WD_300_Model_TMC2240.cfg` 他 | 2WD 版（同上の組み合わせ） |

> AWD/2WD はモータ 4 個駆動か 2 個駆動か、TMC2240/5160 は **実際に挿さっているドライバ**で決まります。
> BOM 上の標準構成は **TMC2240 ×4（XY） + TMC2209 ×3（Z）** です。

手順:

1. Mainsail → `Machine`（マシン設定）タブ
2. 選んだ cfg をアップロード
3. アップロードしたファイルを **`printer.cfg` にリネーム**
4. `SAVE & RESTART`

この時点では UUID が空 or 他人の値なのでエラーになります。**正常です。**

## 4-3. can0 インターフェースの確認

SSH で:

```bash
ip -details -statistics link show can0
```

期待する出力の要点:

```
can0: <NOARP,UP,LOWER_UP,ECHO> mtu 16 qdisc pfifo_fast state UP qlen 1024
    can state ERROR-ACTIVE ... bitrate 1000000
```

### `can0` が存在しない場合

→ M8P のファームが USB-CAN bridge になっていない可能性が高い。**4-6 へ**。

まず USB デバイスとして見えているか確認:

```bash
dmesg | grep -i -E "gs_usb|can0|klipper"
lsusb
```

`gs_usb ... can0` の行があれば、デバイスは生えています。

### `can0` はあるが `DOWN` の場合

設定ファイルを作成します。

```bash
sudo nano /etc/network/interfaces.d/can0
```

```
allow-hotplug can0
iface can0 can static
    bitrate 1000000
    up ifconfig $IFACE txqueuelen 1024
```

反映:

```bash
sudo systemctl restart networking.service
# または一時的に
sudo ip link set can0 up type can bitrate 1000000
```

> **bitrate はボード側ファームの設定と一致していなければなりません（本キットは 1000000）。**
> ここが 500000 などにズレていると、can0 は UP でも UUID は 1 件も返りません。

## 4-4. UUID を 3 つ取得する（SIBOOR 公式手順）

CAN デバイスは **「まだ `printer.cfg` に UUID が書かれていないもの」だけが
未使用デバイスとして列挙される**性質があります。
そのため **1 台ずつ繋いで順番に確定**していくのが公式手順です。

### ⚠ CAN ケーブルの抜き差しは必ず電源を落としてから

BTT が Manta M8P V2.0 の注意事項で明記しています。

> Power off before connecting/disconnecting anything except USB, HDMI and Ethernet.
> （USB・HDMI・Ethernet 以外の接続/切断は、必ず電源を落としてから行うこと）

CAN ハーネスは CAN-H / CAN-L だけでなく **24V と GND も通っています**。
活線で抜き差しすると、コンタクトの接触順序によっては電源とデータ線が一瞬ショートします。
SIBOOR も「ツールヘッドボードの 5V ショートは MCU・5V モジュール・Cartographer を破損させる」
と警告しています。

**電源断が必要な操作とそうでない操作:**

| 操作 | 電源断 |
| --- | --- |
| CAN ケーブルの抜き差し | **必要** |
| `SAVE & RESTART`（Mainsail） | 不要（Klipper のソフト再起動） |
| `FIRMWARE_RESTART` | 不要 |
| UUID を書いて保存 | 不要 |

つまり **以下の 3 ステップで、電源の OFF→ON は 2 回**です。
UUID を書くたびではなく、**ケーブルに触るときだけ**落とします。

```
[電源ON]  ステップ1: EBB・Carto を外した状態 → M8P の UUID → 記入 → SAVE & RESTART
[電源OFF] EBB の CAN ケーブルを接続
[電源ON]  ステップ2: EBB の UUID → 記入 → SAVE & RESTART
[電源OFF] Cartographer の CAN ケーブルを接続
[電源ON]  ステップ3: Cartographer の UUID → 記入 → SAVE & RESTART
```

**CB2 は先に OS をシャットダウンしてから主電源を切る**と、eMMC / SD に優しいです。

```bash
sudo shutdown now
```

緑 LED の点滅が止まったのを確認してから主電源を切ってください。

### なぜ 1 回で 3 つまとめて取れないのか

全部繋いだ状態で `canbus_query.py` を実行すれば 3 つ同時に列挙はできます。
しかし **どの UUID がどのボードかを判別する手段がありません。**

M8P は `stm32h723xx` なので接続テストで区別できますが、
**EBB SB2209 と Cartographer V3 はどちらも RP2040** であり、
`canbus_query.py` の出力（`Found canbus_uuid=..., Application: Klipper`）では区別が付きません。

SIBOOR が 1 台ずつ繋ぐ手順を採っているのはこのためで、結局この方法が最短かつ確実です。

### ステップ 1: M8P（メインボード）の UUID

1. **電源を落としてから** EBB SB2209 と Cartographer の CAN ケーブルを外す
   （メインボードのみが CAN 上にいる状態）→ 電源 ON
2. Mainsail で `printer.cfg` をダブルクリックして開く
3. 右上の **`DEVICES`** ボタン → **`Refresh`**
4. 出てきた UUID をコピー
5. `[mcu]` セクションに貼る

```ini
[mcu]
#serial: /dev/serial/by-id/usb-Klipper_stm32h723xx_slipper-if00
canbus_uuid: 41cbab4642d7      # ← 自機の値に置き換える
canbus_interface: can0
```

6. `SAVE & RESTART`

### ステップ 2: EBB SB2209 (RP2040) の UUID

1. **電源を落としてから** M8P ↔ EBB SB2209 の CAN ケーブルを接続する
   （Cartographer はまだ外したまま）→ 電源 ON
2. `printer.cfg` → `DEVICES` → `Refresh`
3. 新しく出てきた UUID が EBB のもの

> **M8P の UUID が消えずに残って表示される場合があります。無視して、
> 新たに現れた 2 つ目の UUID を使ってください。**

4. `[mcu EBBCan]` に記入

```ini
[mcu EBBCan]
canbus_uuid: 2733cea0ce24      # ← 自機の値
```

5. `SAVE & RESTART`

### ステップ 3: Cartographer V3 の UUID

1. **電源を落としてから** EBB ↔ Cartographer の CAN ケーブルを接続する → 電源 ON
2. `printer.cfg` → `DEVICES` → `Refresh`
3. 新しく出てきた UUID を `[scanner]` に記入

```ini
[scanner]
canbus_uuid: da9011b7aec6      # ← 自機の値
```

4. `SAVE & RESTART`

3 つすべて入ると、Klipper が `Ready` になります。

### SSH からの取得（Mainsail の DEVICES が使えないとき）

```bash
sudo systemctl stop klipper.service
~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0
sudo systemctl start klipper.service
```

出力例:

```
Found canbus_uuid=fa5ad324b369, Application: Klipper
Total 1 uuids found
```

- `Application: Klipper` → Klipper 本体が動いている
- `Application: CanBoot` → Katapult（ブートローダ）状態。Klipper 未書き込み
- 何も見つからない → ボードをリセット（リセットボタン or 電源 OFF/ON）してもう一度

## 4-5. 疎通テスト

```bash
~/klippy-env/bin/python ~/klipper/klippy/console.py -c can0 <UUID>
```

`==================== connected ====================` が出れば OK。`Ctrl+C` で終了。

## 4-6. M8P のファームウェアを書き直す場合

SIBOOR キットは出荷時に書き込み済みですが、**UUID が一切取れない / can0 が生えない**
場合はここをやり直します。

### 方法 A: SD カードで焼く（最も手軽）

1. `M8P-firmware.bin`（SIBOOR Release V1.0）または自分でビルドした `klipper.bin` を用意
2. ファイル名を **`firmware.bin`** にリネーム
3. FAT32 の microSD の**ルート**に置く
4. M8P の SD スロットに挿して、リセットボタン or 電源投入
5. 書き込みが終わると SD 上のファイルが **`FIRMWARE.CUR`** にリネームされる
   （リネームされていなければ書き込まれていない）

### 方法 B: CB2 上でビルドして USB 経由で焼く（推奨・確実）

```bash
cd ~/klipper
make menuconfig
```

MANTA M8P V2.0 (STM32H723) 用の設定:

```
[*] Enable extra low-level configuration options
    Micro-controller Architecture (STMicroelectronics STM32)  --->
    Processor model (STM32H723)  --->
    Bootloader offset (128KiB bootloader)  --->
    Clock Reference (25 MHz crystal)  --->
    Communication interface (USB to CAN bus bridge (USB on PA11/PA12))  --->
    CAN bus interface (CAN bus (on PD0/PD1))  --->
    (1000000) CAN bus speed
```

> **`Communication interface` は必ず `USB to CAN bus bridge` を選ぶこと。**
> ここを単なる `USB` にすると `can0` が生えず、EBB / Cartographer に一切到達できません。
> 逆にここが `USB` になっているのが「UUID が取れない」典型原因です。

ビルドと書き込み:

```bash
make -j4
ls /dev/serial/by-id/          # デバイス名を確認
make flash FLASH_DEVICE=/dev/serial/by-id/usb-katapult_stm32h723xx_XXXX-if00
```

Katapult 経由で焼く場合は `/dev/ttyACM0` を指定する形もあります:

```bash
make -j4 flash FLASH_DEVICE=/dev/ttyACM0
```

> 書き込み最後に `dfu-util: Error during download get_status` が出ることがありますが、
> **これは無視して構いません**（BTT 公式の記載）。

`pyserial` が無いと言われたら:

```bash
sudo apt install python3-serial
```

### DFU モード（Katapult を入れ直す等、最終手段）

1. `dmesg -HW` を実行して待機
2. MCU 近くの **BOOT0 ボタンを押しながら、RESET ボタンを短く押して離し、BOOT0 を離す**
3. `Product: DFU in FS Mode` / `idVendor=0483, idProduct=df11` が出れば DFU モード

Katapult の書き込み例:

```bash
dfu-util -R -a 0 -s 0x08000000:mass-erase:force -D ~/katapult/out/katapult.bin
```

`MASS_ERASE` でエラーが出たら `:mass-erase` を省く:

```bash
dfu-util -R -a 0 -s 0x08000000:force -D ~/katapult/out/katapult.bin
```

> **注意**: SIBOOR イメージ (Debian11/kernel4.19) 同梱の `arm-none-eabi-gcc` は古く、
> Katapult の最新版がビルドできないことが知られています。
> その場合は `git checkout 3e23332` で既知の動作するコミットに戻すのが定番の回避策です。

## 4-7. EBB SB2209 (RP2040) のファームウェアを書き直す場合

1. **BOOT ボタンを押しながら USB 接続**（または BOOT 押しながら RST を 1 回押して離す）
2. `Product: RP2 Boot` / `idVendor=2e8a, idProduct=0003` として認識される
3. Katapult を書き込む

```bash
cd ~/katapult
make menuconfig
```

```
    Micro-controller Architecture (Raspberry Pi RP2040)  --->
    Flash chip (W25Q080 with CLKDIV 2)  --->
    Communication interface (CAN bus)  --->
    (4) CAN RX gpio number
    (5) CAN TX gpio number
    (1000000) CAN bus speed
```

```bash
make -j4
make flash FLASH_DEVICE=2e8a:0003
```

4. **USB ケーブルを抜く**（以降は CAN 経由のみで通信）→ RST を 1 回押す
5. Klipper 本体を CAN 経由で書き込む

```bash
cd ~/klipper
make menuconfig
```

```
[*] Enable extra low-level configuration options
    Micro-controller Architecture (Raspberry Pi RP2040)  --->
    Bootloader offset (16KiB bootloader)  --->
    Communication interface (CAN bus)  --->
    (4) CAN RX gpio number
    (5) CAN TX gpio number
    (1000000) CAN bus speed
```

```bash
make -j4
~/klippy-env/bin/python3 ~/katapult/scripts/flash_can.py -i can0 -f ~/klipper/out/klipper.bin -u <EBBのUUID>
```

`Flash Success` が出れば完了。再度 `canbus_query.py` で
`Application: Klipper` に変わっていることを確認します。

> SIBOOR Release V1.0 の `RP2040-firmware.bin` を SD/UF2 で入れる方法もありますが、
> **イメージ内の Klipper とバージョンがズレると `MCU Protocol error` になる**ため、
> 上記の「自分でビルドして焼く」方が安全です。

---

次へ → [05_cartographer.md](05_cartographer.md)
