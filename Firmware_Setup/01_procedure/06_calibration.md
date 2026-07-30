# 06. 初期キャリブレーションと動作確認

`printer.cfg` が通り、Klipper が `Ready` になった後のチェックリストです。
**この順序を守らないと、ノズルやベッドを破損します。**

## 6-1. 通電直後の確認（動かす前）

- [ ] Mainsail 上で **3 つの MCU がすべて接続**されている
      （`mcu` / `EBBCan` / `scanner`）
- [ ] 温度が全て妥当な室温を示している
      （`extruder` / `heater_bed` / `EBB_NTC` / `BTT-MCU` / `SOC`）
      - 極端な値（-273 や 999）＝ サーミスタ配線・PT1000 ジャンパの誤り
- [ ] PT1000 を使う構成なら **M8P 側のプルアップジャンパ**が正しいか
      （100K NTC はジャンパ不要 / PT1000 は赤枠のジャンパを短絡）

## 6-2. モータ方向とエンドストップ

1. `FORCE_MOVE` が有効なので（`[force_move] enable_force_move: true`）、
   まず **各軸をゆっくり手で動かして干渉がないこと**を確認
2. Mainsail の `ENDSTOPS` で X / Y のリミットスイッチを**指で押して**
   `TRIGGERED` に変わることを確認
3. `G28 X` → `G28 Y` を個別に実行し、**正しい方向へ動くか**確認
   - 逆に走る場合は該当 `[stepper_x]` / `[stepper_y]` の `dir_pin` の `!` を反転
4. **`G28 Z` はまだ実行しない**（Cartographer 未較正のため）

## 6-3. Cartographer の較正

Cartographer 公式手順に従います（Survey Touch）。

https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/touch-installation/calibration

大まかな流れ:

1. `SCANNER_TOUCH` / `CARTOGRAPHER_TOUCH` でタッチ動作の確認
2. Z オフセットの決定と保存
3. `BED_MESH_CALIBRATE` でメッシュ取得

## 6-4. Z_TILT（3 点レベリング）

Trident は Z が 3 本なので `Z_TILT_ADJUST` が必須です。

```gcode
G28 X Y
Z_TILT_ADJUST
G28 Z
```

> リポジトリの cfg では `z_tilt` の動作速度が意図的に落としてあります（2024/08/20 更新）。

## 6-5. ファンの確認

2024/12/05 の修正で `[controller_fan]` / `[driver_fan]` のピンが
**`PF8` → `PF6`** に変更されています。古い cfg を使い回している場合は要確認。

M106 が再定義されており、スライサーから
FAN0 / FAN2 / FAN3（パーツクーリング・追加パーツクーリング・FumePack フィルタ）を
個別に制御できるようになっています。

## 6-6. Input Shaper

Cartographer 側の ADXL345 を使います。

```gcode
SHAPER_CALIBRATE
SAVE_CONFIG
```

`[resonance_tester]` の `probe_points` はベッド中央（300 モデルなら `150,150,20`）。

## 6-7. スライサー設定

[`Configure/OrcaSlicer/`](../../Configure/OrcaSlicer/) に 300 / 350 モデル用の
プロファイルがあります。

Start G-code は必ず SIBOOR の想定形に合わせます:

```gcode
M104 S150                                           ; ノズルを150℃に予熱（非ブロッキング）
M140 S[bed_temperature_initial_layer_single]        ; ベッド目標温度設定（非ブロッキング）
M190 S[bed_temperature_initial_layer_single]        ; ベッドの温度到達を待つ
M109 S150                                           ; ノズル150℃到達を待つ
PRINT_START EXTRUDER=[nozzle_temperature_initial_layer] BED=[bed_temperature_initial_layer_single]
```

`PRINT_START` 内部で `G28` → `Z_TILT_ADJUST` → `BED_MESH_CALIBRATE` →
`CARTOGRAPHER_TOUCH` → ノズル加熱 → プライムラインの順に実行されます。

## 6-8. 最終チェックリスト

- [ ] 3 MCU すべて接続
- [ ] 全温度センサが正常値
- [ ] X / Y ホーミング方向が正しい
- [ ] Z_TILT_ADJUST が収束する
- [ ] Cartographer ファーム = `CARTOGRAPHER 5.0.0`
- [ ] ベッドメッシュが取得できる
- [ ] エクストルーダの押し出し方向が正しい（2024/09/21 で方向反転済み）
- [ ] 各ファンがスライサーから個別制御できる
- [ ] KlipperScreen が 5" 画面に表示されている
- [ ] テストプリント（1 層目の定着確認）

---

戻る → [../README.md](../README.md)
