# 05. Cartographer V3 / Survey Touch モード

## 5-1. Classic モードと Survey Touch モード

| | Classic（旧） | Survey Touch（新・現行） |
| --- | --- | --- |
| 原理 | 周波数の絶対値を読み Z エンドストップとする | 周波数の**変化率**でノズル接触を検出 |
| 温度補償 | **必要**（コイル温度で周波数が変わる） | 不要 |
| 精度 | 温度ドリフトの影響を受ける | 毎回ノズル接触点を実測するため安定 |
| Klipper 設定 | `[cartographer]` | **`[scanner]`** |

本リポジトリの `Configure/Printer.cfg/*.cfg` は **すでに `[scanner]` 形式（Survey Touch 前提）**です。
したがって、**Cartographer 側のソフト/ファームも Survey Touch 対応版に揃える必要があります。**

必要バージョン:

- Cartographer **ソフトウェア**: `v1.0.0-50` 以上（SIBOOR 1017 イメージは `v1.0.0-59`）
- Cartographer **プローブファーム**: **`CARTOGRAPHER 5.0.0`** 以上

> `Unknown pin chip name 'probe'` というエラーが出る場合、
> **cfg は新形式なのにファーム/ソフトが旧世代**というズレが原因です。

## 5-2. ソフトウェアの更新

```bash
cd ~/cartographer-klipper
git pull
./install.sh
```

> リポジトリの取得元が Gitee になっていて `git pull` が失敗する場合は、
> GitHub から clone し直して `install.sh` を実行します。

## 5-3. プローブファームウェアの更新

```bash
bash <(wget -qO - firmware.cartographer3d.com/firmware.sh)
```

対話メニューでの選択:

1. `yes` を入力 → Katapult ツールキットのダウンロードを待つ
2. **`6`** を選択 → CANBUS 経由で書き込み
3. **`1`** を選択 → **with Survey Touch**
4. **`1`** を選択 → `Survey_Cartographer_CAN_1000000_8kib_offset.bin`
   （ファイル名の **`1000000`** が CAN ビットレート。本キットと一致していることの確認になる）
5. 進行表示が出たら `Enter`
   - パスワードを聞かれたら **`biqu`**
6. 最後に **`r`** を入力して再起動

## 5-4. printer.cfg の該当セクション

本リポジトリの cfg を使っていれば既に下記の形になっているはずです。
古い cfg から手で移行する場合の内容:

```ini
[scanner]
canbus_uuid:                  # 04 章で取得した Cartographer の UUID
x_offset: 0
y_offset: 23                  # ノズル〜コイル中心のオフセット（実測に合わせる）
backlash_comp: 0.5
calibration_method: touch      # 出荷時はコメントアウト。有効化が必要
sensor: cartographer
sensor_alt: carto
scanner_touch_z_offset: 0.05  # UI から Z オフセット保存で上書きされる
mesh_runs: 2
```

```ini
[adxl345]
cs_pin: scanner:PA3
spi_bus: spi1
```

`[bed_mesh]`（300 モデル）:

```ini
[bed_mesh]
zero_reference_position: 150,150
speed: 200
horizontal_move_z: 5
mesh_min: 30, 30
mesh_max: 270, 270
probe_count: 30, 30
algorithm: bicubic
```

`[bed_mesh]`（350 モデル）:

```ini
[bed_mesh]
zero_reference_position: 175,175
speed: 200
horizontal_move_z: 5
mesh_min: 30, 30
mesh_max: 320, 320
probe_count: 30, 30
algorithm: bicubic
```

削除するもの:

```ini
# 旧 Classic モードのマクロ。削除する
[gcode_macro PROBE_CALIBRATE]
gcode:     CARTOGRAPHER_CALIBRATE
```

```ini
# ファイル末尾の SAVE_CONFIG 領域に残っている旧モデルデータも削除する
#*# [cartographer model default]
#*# model_coef = ...
#*# ...
```

> **加速度センサについて**: SIBOOR 構成では **Cartographer 側の ADXL345 を使う**方針のため、
> `printer.cfg` 内の EBB 側 `[adxl345]`（`EBBCan:gpio1` 等）は**コメントアウトされたまま**です。

## 5-5. バージョン確認

再起動後、Mainsail のシステム情報で

- Cartographer ファーム: **`CARTOGRAPHER 5.0.0`**
- Cartographer ソフト: **`v1.0.0-59-xxxxxxxx`**（50 以上）

になっていることを確認します。

## 5-6. 既知の落とし穴

- `printer.cfg` の書式崩れで `SAVE_CONFIG` の結果が反映されないケースがある。
  - `[extruder]` の `dir_pin` に付いた不要な `!` を外す
  - `[bed_mesh default]` セクションの**直前に空行を 1 行入れる**
- Cartographer の較正が終わるまで **`G28` を実行しない**。
  リポジトリの cfg から Cartographer モデルが削除されているのは、
  未較正のまま Z ホーミングして事故るのを防ぐためです。

較正の本手順は Cartographer 公式ドキュメントに従います:
https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/touch-installation/calibration

---

次へ → [06_calibration.md](06_calibration.md)
