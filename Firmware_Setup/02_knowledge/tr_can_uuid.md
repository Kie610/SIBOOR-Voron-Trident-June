# 不具合 #2: CAN の UUID が取得できない

## 症状

- Mainsail の `printer.cfg` エディタ → `DEVICES` → `Refresh` で何も出てこない
- `canbus_query.py can0` が `Total 0 uuids found` を返す
- `Unable to open CAN socket` / `Unable to connect` エラー
- Klipper が `mcu 'mcu': Unable to open CAN device` で起動しない

## 切り分けフローチャート

```
can0 は存在する？
 ├ No ──▶ 【原因1】M8P のファームが USB-CAN bridge ではない
 │         または USB が認識されていない
 └ Yes
     └ can0 は UP？
         ├ No ──▶ 【原因2】/etc/network/interfaces.d/can0 が無い / DOWN
         └ Yes
             └ UUID が 0 件？
                 ├ Yes ─▶ 【原因3】bitrate 不一致
                 │        【原因4】終端抵抗 / 配線
                 │        【原因5】ボードに電源が来ていない
                 └ 一部だけ出る ─▶ 【原因6】既に cfg に記入済みの
                                     デバイスは列挙されない（正常動作）
```

---

## 原因 1: M8P のファームが「USB to CAN bridge」になっていない（最頻出）

本キットの `printer.cfg` は `[mcu]` に対して

```ini
canbus_uuid: 41cbab4642d7
canbus_interface: can0
```

を使います。つまり **M8P 自身も CAN ノード**です。
この構成が成立するには、M8P の Klipper ファームが
**`USB to CAN bus bridge (USB on PA11/PA12)`** でビルドされている必要があります。

M8P のファームが単なる `USB (on PA11/PA12)` だと:

- `/dev/serial/by-id/usb-Klipper_stm32h723xx_...` は生える
- しかし **`can0` は生えない**
- 結果、EBB も Cartographer も一切見えない

### 確認

```bash
ip link show can0            # 存在するか
dmesg | grep -i gs_usb       # gs_usb ... can0 の行があるか
lsusb
ls /dev/serial/by-id/
```

`gs_usb` が出ていなければ bridge モードではありません。

### 対処

[04_printer_cfg_and_can.md の 4-6](../01_procedure/04_printer_cfg_and_can.md) に従って
M8P の Klipper を再ビルド・再書き込みします。menuconfig の要点:

```
Processor model (STM32H723)
Bootloader offset (128KiB bootloader)
Clock Reference (25 MHz crystal)
Communication interface (USB to CAN bus bridge (USB on PA11/PA12))   ← ここ
CAN bus interface (CAN bus (on PD0/PD1))
(1000000) CAN bus speed
```

---

## 原因 2: `can0` が DOWN / 設定ファイルが無い

`can0` はネットワークインターフェースなので、**明示的に UP にする設定が必要**です。

### 確認

```bash
ip -details link show can0
```

`state DOWN` なら未起動。

### 対処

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
sudo systemctl restart networking.service
# 一時的に上げるなら
sudo ip link set can0 up type can bitrate 1000000
```

> SIBOOR の `CB2-1017.img` にはこの設定が入っている想定ですが、
> **必ず実機で `ip link show can0` を確認**してください。
> BTT 公式イメージには入っていないので自分で作る必要があります。

---

## 原因 3: bitrate（通信速度）の不一致

**本キットは全ノード 1000000 bps (1Mbps) で統一されています。**

根拠: Cartographer 公式が配布する本キット用ファーム名が
`Survey_Cartographer_CAN_1000000_8kib_offset.bin`。
M8P / EBB SB2209 も同じ 1000000 でビルドする。

ズレると **can0 は UP のままだが通信が一切成立せず、UUID が 0 件**になります。
（エラーが出ないので気付きにくい）

### 確認

ホスト側:

```bash
ip -details link show can0 | grep bitrate
```

ボード側は menuconfig の `CAN bus speed` の値。

### 対処

**ホストとすべてのボードを 1000000 に揃える。**
片方だけ直しても直りません。

### エラーカウンタで異常を見る

```bash
ip -details -statistics link show can0
```

- `ERROR-ACTIVE` … 正常
- `ERROR-PASSIVE` / `BUS-OFF` … **物理層または bitrate に問題あり**
- `bus_error` が増え続ける … 同上

`can-utils` を入れておくと生のフレームが見られます:

```bash
sudo apt install can-utils
candump can0
```

---

## 原因 4: 終端抵抗（120Ω）と配線

CAN は差動バスなので、**バスの両端に 120Ω** が必要です。

本キットでの設定:

- **M8P 側の `120R` ジャンパ … ON**
- **EBB SB2209 側の `120R` ジャンパ … ON**
- Cartographer V3 は EBB を経由してぶら下がる中間ノード

### 確認方法（電源 OFF 状態で）

CAN-H と CAN-L の間をテスターで測る → **約 60Ω**（120Ω が 2 つ並列）

| 測定値 | 判断 |
| --- | --- |
| 約 60Ω | 正常 |
| 約 120Ω | 終端が片方だけ。もう片方のジャンパを入れる |
| 数百Ω〜∞ | 終端なし / 断線 |
| 0Ω に近い | CAN-H と CAN-L がショート |

### 配線チェック

- CAN-H ↔ CAN-H、CAN-L ↔ CAN-L（**入れ替わっていないか**）
- GND が共通になっているか
- 24V がツールヘッドボードに届いているか
- コネクタの圧着不良（一番多い物理故障）
- ドラッグチェーン内での断線（可動部なので疲労断線しやすい）

---

## 原因 5: ボードが起動していない / ブートローダ状態

### LED で判断

| ボード | 状態 | 意味 |
| --- | --- | --- |
| M8P | Status LED が**点滅** | Katapult（ブートローダ）で待機中 = Klipper 未書き込み |
| M8P | Status LED が**消灯** | Klipper が動作中（正常） |
| EBB SB2209 | 赤 LED が**点滅** | Katapult で待機中 |
| EBB SB2209 | 赤 LED が**消灯** | Klipper が動作中（正常） |

### `canbus_query.py` の出力で判断

```bash
sudo systemctl stop klipper.service
~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0
sudo systemctl start klipper.service
```

| 出力 | 意味 | 対処 |
| --- | --- | --- |
| `Application: Klipper` | 正常 | UUID をそのまま cfg へ |
| `Application: CanBoot` | Katapult のみ。Klipper 未書き込み | `flash_can.py` で Klipper を書く |
| `Total 0 uuids found` | 通信不成立 | 原因 1〜4 を見直す |

> **UUID が出ないときはボードのリセットを試す。**
> リセットボタン、または電源を一度切って入れ直すだけで拾えることが多いです。

---

## 原因 6: 既に cfg に書かれた UUID は列挙されない（仕様・正常）

`canbus_query.py` / Mainsail の DEVICES は **「まだ Klipper に割り当てられていない
CAN デバイス」を列挙する**動作です。

つまり:

- `[mcu]` に UUID を書いて保存すると、**M8P はリストから消える**
- 3 台とも書き終わると **リストは空になる**（＝これは正常）

SIBOOR 公式も
「MANTA M8P の UUID が消えずに残っていても無視して、新しく現れた 2 番目の UUID を
使ってください」と補足しています（消える/消えないは状況依存）。

### だから 1 台ずつ繋ぐ

```
1) EBB と Cartographer の CAN を外す → Refresh → 出た UUID = M8P → [mcu] に記入 → 再起動
2) EBB を繋ぐ                        → Refresh → 出た UUID = EBB  → [mcu EBBCan] に記入 → 再起動
3) Cartographer を繋ぐ               → Refresh → 出た UUID = Carto → [scanner] に記入 → 再起動
```

**全部繋いだ状態で 3 つ同時に取ろうとすると、どれがどれか判別できません。**
これが「UUID が取れない」と感じる原因のひとつです。

---

## 原因 7: Klipper サービスが can0 を掴んでいる

`canbus_query.py` は Klipper が can0 を使用中だと失敗します。
**必ず Klipper を止めてから実行**します。

```bash
sudo systemctl stop klipper.service
~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0
sudo systemctl start klipper.service
```

（Mainsail の DEVICES 機能はこの停止/再開を内部でやってくれます）

---

## 疎通確認コマンドまとめ

```bash
# インターフェース
ip -details -statistics link show can0

# デバイス列挙
sudo systemctl stop klipper.service
~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0

# 個別ノードへの接続テスト
~/klippy-env/bin/python ~/klipper/klippy/console.py -c can0 <UUID>
#  => ==================== connected ==================== が出れば OK

sudo systemctl start klipper.service

# 生フレーム監視（can-utils）
candump can0

# カーネルログ
dmesg | grep -i -E "gs_usb|can0"
```

---

## 参考

- [Dr. Klipper Wiki — BTT CB2, Manta M8P (Bridge), SB2209](https://drklipper.de/doku.php?id=klipper_faq%3Aklipper_0_auf_100%3Abtt_cb2_manta_m8p_bridge_sb2209)
- [SIBOOR — Initial Startup (Dec/05)](https://docs.siboor.com/siboor-trident-june/the-build/initial-startup-dec-05)
- [BTT Manta M8P V2.0 Wiki](https://bttwiki.com/M8P-V2_0.html)
