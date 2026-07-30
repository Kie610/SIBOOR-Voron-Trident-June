# その他のよくあるエラーと対処

## `MCU 'mcu' shutdown: Timer too close`

```
This often indicates the host computer is overloaded. Check for other processes
consuming excessive CPU time, high swap usage, disk errors, overheating,
unstable voltage, or similar system problems on the host computer.
```

### 原因

ホスト（CB2）と MCU のタイマ同期の余裕不足。ハード故障ではなく設定・負荷の問題。

- ホストの CPU / メモリ負荷が高い
- 通信遅延（USB ケーブル品質、システム応答性）
- Knomi ディスプレイ・RGB ストリップ・カメラ等の追加でシステム負荷が増えた

### 対処（BigTreeTech 公式の推奨策）

`TRSYNC_TIMEOUT` を **0.025 → 0.05** に変更する。

```bash
cd ~/klipper
nano klippy/mcu.py
```

```python
TRSYNC_TIMEOUT = 0.05
```

保存（`Ctrl+O` → Enter → `Ctrl+X`）後:

```bash
sudo service klipper restart
```

> Klipper を更新すると `mcu.py` が上書きされて元に戻るので、
> アップデート後に再発したら再度適用します。

---

## `Unknown pin chip name 'probe'`

### 原因

`printer.cfg` が **Survey Touch 形式（`[scanner]`）** なのに、
Cartographer のソフトウェア / プローブファームが**旧 Classic 世代**のまま。

### 対処

[05_cartographer.md](../01_procedure/05_cartographer.md) に従って

1. `cd ~/cartographer-klipper && git pull && ./install.sh`
2. `bash <(wget -qO - firmware.cartographer3d.com/firmware.sh)` で
   `CARTOGRAPHER 5.0.0` 以上に更新

---

## Cartographer の較正結果（SAVE_CONFIG）が反映されない

### 原因

`printer.cfg` の書式崩れにより、`SAVE_CONFIG` で保存されたデータが
正しくパースされない。

### 対処

- `[extruder]` の `dir_pin` に付いた不要な `!` を削除する
- `[bed_mesh default]` セクションの**直前に空行を 1 行入れる**
- ファイル末尾に旧 Classic モードの残骸があれば削除する

```ini
#*# [cartographer model default]
#*# model_coef = ...
```

---

## `Z 軸が正しくホーミングしない` / 較正前に G28 して事故る

リポジトリの `printer.cfg` からは **Cartographer のモデルデータが意図的に削除**されています。
これは「Cartographer を較正せずに Z ホーミングしてノズルをベッドに突っ込む」事故を
防ぐためです。

**Cartographer の較正が終わるまで `G28`（Z を含む）を実行しないでください。**

---

## エクストルーダが逆方向に回る

2024/09/21 の cfg 更新で **エクストルーダのモータ方向が反転**されました。
古い cfg と新しい cfg を混在させていると逆回転します。
本リポジトリの最新 cfg を使ってください。

---

## `[controller_fan]` / `[driver_fan]` が回らない

2024/12/05 の修正でピン割り当てが **`PF8` → `PF6`** に変更されています。
古い cfg を使い回している場合は該当箇所を確認してください。

---

## `apt install` が "Unable to locate package" で失敗する

BTT イメージは `/etc/apt/sources.list` の deb 行がコメントアウトされていることがあります。

```bash
sudo nano /etc/apt/sources.list   # deb 行の # を外す
sudo apt update && sudo apt full-upgrade
```

---

## Katapult がビルドできない（`arm-none-eabi-gcc` が古い）

SIBOOR `CB2-1017`（Debian 11 / kernel 4.19）同梱のツールチェーンは古く、
Katapult の最新版がビルドできない、または書き込み時に
`FlashCanError: Error sending command [SEND_BLOCK] to Can Device` が出ます。

### 対処（有効なもの）

**方法 1: 既知の動作するコミットに戻す**

```bash
cd ~/katapult
git checkout 3e23332
make menuconfig
make -j4
```

**方法 2: 別のマシン（Raspberry Pi 等）でビルドして `.bin` をコピーする**

> 新しい ARM ツールチェーンを手動で入れる方法は、
> ライブラリ/インクルード不足で失敗することが報告されています（非推奨）。

---

## `make flash` で pyserial が無いと言われる

```
Python's pyserial module is required to update.
```

```bash
sudo apt install python3-serial
```

---

## `make flash` の最後に `dfu-util: Error during download get_status`

**無視して構いません**（BTT 公式の記載）。書き込み自体は成功しています。

---

## 参考

- [SIBOOR — [New] CB2 Timer too close](https://docs.siboor.com/siboor-trident-june/faq-oct-17/new-cb2-timer-too-close)
- [SIBOOR — Cartographer to Survey Touch mode](https://docs.siboor.com/siboor-trident-june/faq-oct-17/cartographer-to-survey-touch-mode-nov-26)
- [SIBOOR — FAQ (Oct/17)](https://docs.siboor.com/siboor-trident-june/faq-oct-17)
- [Dr. Klipper Wiki — BTT Pi2 CB2 Image Probleme](https://drklipper.de/doku.php?id=klipper_faq:sbcs:btt_pi2_cb2_image_probleme)
