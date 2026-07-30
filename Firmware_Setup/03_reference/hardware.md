# ハードウェア構成リファレンス

出典: [SIBOOR BOM](https://docs.siboor.com/siboor-trident-june/bill-of-materials) /
[配線図](../../images/SIBOOR-Voron-Trident-June%20Wiring%20Diagram.jpg)（V1.5 / 2024-12-31）/
[BTT Wiki](https://bttwiki.com/CB2.html)

## 電子系の主要部品

| 部品 | メーカー | 数量 | 備考 |
| --- | --- | --- | --- |
| MANTA M8P V2.0 メインボード | BigTreeTech | 1 | STM32H723 |
| **BTT PI CB2**（または CM4102032） | BIQU / Raspberry Pi | 1 | RK3566 / 2GB LPDDR4 / 32GB eMMC |
| TMC2240 ステッピングドライバ | BigTreeTech | 4 | XY (X0/Y1/X1/Y0) |
| TMC2209 ステッピングドライバ | BigTreeTech | 3 | Z (Z0/Z1/Z2) |
| EBB SB2209 (RP2040) CAN ボード | BigTreeTech | 1 | ツールヘッド |
| Cartographer V3（ADXL345 付） | Cartographer | 1 | ベッドプローブ + 加速度計 |
| **HDMI5 タッチスクリーン** | BigTreeTech | 1 | 800x480 / HDMI + USB タッチ |
| Rapido Plus Hotend V2.0 UHF | Phaetus | 1 | |
| A-350FGF-24 電源 | CHUANGLIAN | 1 | 24V |
| Delixi リレー CDG1-1DA 20A (SSR) | DELIXI | 1 | ヒートベッド制御 |
| ヒートベッド | SIBOOR | 1 | 300: 110/220V 800W / 350: 1000W |

## CB2 の仕様（BTT Wiki より）

| 項目 | 値 |
| --- | --- |
| SoC | Rockchip RK3566 / Quad Cortex-A55 @1.8GHz |
| GPU | Mali-G52 1-Core-2EE |
| NPU | 0.8 TOPS |
| RAM | 2GB / 4GB LPDDR4 |
| ストレージ | **オンボード eMMC 32GB** |
| 外形 | 40mm × 55mm（Raspberry Pi CM4 互換フォームファクタ） |
| 入力電圧 | 5V ±5% / 2A |
| 映像出力 | Micro HDMI / MIPI DSI |
| ネットワーク | Gigabit Ethernet + 2.4G/5G WiFi + BT5.2 |
| 接続 | 100pin BTB コネクタ ×2（CM4 と同一） |

### CB2 の重要なスイッチ

| 名称 | 場所 | 機能 |
| --- | --- | --- |
| **SW1** | CB2 基板上 | 押し続けると **eMMC の CLK 信号を GND に落とし、SoC ↔ eMMC 通信を遮断**する（TS-1125S タクトスイッチ）。SD 強制起動の切り分け、および **MASKROM モードへの強制移行**に使う |

### M8P V2.0 側の DIP スイッチ（eMMC 書き込み用）

Type-C コネクタの左上にある 4 連 DIP。シルク印刷は上から下へ次の順（公式基板画像で確認）。

| # | 名称 | eMMC 書き込み時 | 通常運用時 |
| --- | --- | --- | --- |
| 1 | eeprom-WP | OFF | OFF |
| 2 | NEXTRST | OFF | OFF |
| 3 | **RPIBOOT** | **ON** | OFF |
| 4 | **USBOTG** | **ON** | OFF |

- `USBOTG` が OFF だと Type-C がデバイス側にならず、PC からは何も見えない
- `NEXTRST` は CM4 由来の power-good/reset 出力。CB2 では使わない
- Type-C の近くにある **VUSB ジャンパ**は、USB 給電するときだけショートする。
  24V 外部給電時は挿さない

その他:
- **BOOT0 / RESET ボタン** … STM32 MCU 近傍。**STM32 の DFU 用**で、CB2 の eMMC 書き込みとは無関係
- **Recovery ボタン** … BTT CB2 Wiki は言及するが、**M8P V2.0 の公式資料には記載がない**。
  M8P V2.0 では DIP スイッチ 3 (RPIBOOT) がその役割を果たす。
  CB2 モジュール側の BTB ピン A93 が `RECOVERY` 信号だが、
  M8P V2.0 がボタンに引き出しているかは未確認

### 起動時の LED

電源投入から約 10 秒でカーネル段階に入り、
**青 LED 点灯 + 緑 LED 点滅**が正常動作のサイン。

## CAN バストポロジ

```
   CB2 ──(内部 USB)── MANTA M8P V2.0 ──(CAN)── EBB SB2209 ──(CAN)── Cartographer V3
                       [120R ジャンパ ON]        [120R ジャンパ ON]
                       USB-CAN bridge FW
```

| ノード | printer.cfg のセクション | ビットレート |
| --- | --- | --- |
| MANTA M8P V2.0 | `[mcu]` | 1000000 |
| EBB SB2209 (RP2040) | `[mcu EBBCan]` | 1000000 |
| Cartographer V3 | `[scanner]` | 1000000 |

### CAN ピン設定（ファームビルド時）

| ボード | MCU | CAN ピン |
| --- | --- | --- |
| MANTA M8P V2.0 | STM32H723 | `CAN bus (on PD0/PD1)`、USB は PA11/PA12 |
| EBB SB2209 | RP2040 | CAN RX gpio **4** / CAN TX gpio **5** |

### 終端抵抗

- M8P と EBB の両方に **120R ジャンパ**を挿す
- 電源 OFF で CAN-H / CAN-L 間を測定 → **約 60Ω** が正常

## モータ・ドライバ配置（配線図より）

| スロット | 用途 | ドライバ |
| --- | --- | --- |
| X0 / Y1 / X1 / Y0 | XY（AWD なので 4 個） | TMC2240 |
| Z0 / Z1 / Z2 | Z 軸リードスクリュー 3 本 | TMC2209 |

- **Hvin (MOTOR-POWER)** … モータ電源
- **Vin (POWER)** … ボード電源
- **Z0/Z1/Z2 の電圧ジャンパは VIN 側**（2024/8/16 の変更。XY を 48V 化した際に
  Z の TMC2209 を壊さないため）

## サーミスタのプルアップジャンパ

| センサ | ジャンパ | 実効プルアップ |
| --- | --- | --- |
| 100K NTC | 不要 | 4.7K 0.1% |
| **PT1000** | 赤枠部を短絡（4.12K 0.1% を並列） | 2.2K |

本キットは Rapido Plus UHF + **PT1000** 構成（配線図に PT1000 の記載あり）。

## ファン

| 名称 | 部品 |
| --- | --- |
| パーツクーリング | 5015 ブロワー ×2 |
| ホットエンド | 4010 ファン ×2 |
| Exhaust Fan（排気） | 60×60×20 ツインファン |
| Controller Fan / Driver Fan | 40mm ファン |
| 12032 Blower | FumePack フィルタ用 |

`[controller_fan]` / `[driver_fan]` のピンは **PF6**（2024/12/05 修正。旧 `PF8`）。

## 温度センサ（printer.cfg 上）

| セクション | 内容 |
| --- | --- |
| `[temperature_sensor EBB_NTC]` | EBB 上の Generic 3950 / `EBBCan:gpio28` |
| `[temperature_sensor BTT-MCU]` | M8P の MCU 温度 |
| `[temperature_sensor SOC]` | CB2 のホスト温度 |

## 運用時の注意（BTT 公式）

- eMMC 起動時は **microSD を挿さない**
- microSD 起動時は **eMMC を消す**
- **PCIe M.2 はホットプラグ非対応**（SSD は電源投入前に接続）
- USB / HDMI / Ethernet 以外の接続・切断は**必ず電源を落としてから**
- CM4 / CB2 は発熱するのでヒートシンクを付ける
