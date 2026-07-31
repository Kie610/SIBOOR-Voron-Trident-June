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
4. `G28 Z` の扱いは**モードによって異なる**（下の 6-3 を先に読むこと）
   - **タッチモード**: モデル未生成でも `G28 Z` してよい。むしろ**タッチ Z ホーミングが
     較正の出発点**になる
   - **スキャンモード**: モデルがないと `No Scanner model loaded` で停止する。
     ノズルは動かないので危険ではないが、先へ進めない

> **旧記述の訂正（2026-07-31）**: 以前ここには「`G28 Z` はまだ実行しない」とだけ書いていたが、
> これは**スキャンモードを前提とした記述**で、タッチモードには当てはまらない。
> 実機ではタッチ Z ホーミングを先に行わないと較正を開始できなかった。

## 6-3. Cartographer の較正

> **2026-07-31 に実機で通した手順。** 以下は実測値と実際のコマンド列である。
> Cartographer 公式手順:
> https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/touch-installation/calibration

### 最初に理解すべきこと — touch と scan は役割が違う

**ここを取り違えると必ず詰まる。** 2 つは排他的な「設定」ではなく、**工程ごとに切り替えて使う**。

| モード | 用途 | モデルの要否 |
| --- | --- | --- |
| **touch** | **Z ホーミング**（`G28`） | **不要**。閾値だけで動く |
| **scan** | **モデル生成**（`CARTOGRAPHER_CALIBRATE`）、ベッドメッシュ | 必要（生成する側） |

切り替えコマンド:

```bash
PROBE_SWITCH METHOD=touch
```

```bash
PROBE_SWITCH METHOD=scan
```

> **`calibration_method: touch` を `printer.cfg` に書いても、実行時のモードは touch にならない。**
> これは較正手法の宣言であって、実行時モードとは別物。**Klipper 再起動のたびにリセットされる**ため、
> モデル未生成の段階では毎回 `PROBE_SWITCH METHOD=touch` が要る。
> 忘れると `G28` が `!! No Scanner model loaded` で止まる。
>
> **モデル生成後はこの操作が不要になる**（実機で確認済み）。

なお SIBOOR 出荷時の `printer.cfg` では `#calibration_method: touch` が
**コメントアウトされている**。タッチ較正を行うなら有効化する（[05 章](05_cartographer.md)）。

### 手順

**1. 予熱する**

実際の印刷温度で較正する（熱膨張を含めるため）。PLA なら:

```bash
M140 S60
M104 S140
```

> **ノズルは 140℃ にする。150℃ ではいけない。** `scanner_touch_max_temp` の既定が 150 で、
> **その値「以上」だとタッチ系コマンドが拒否される**。実機では 150 に設定して
> `Extruder temperature 150.0C is still too high, waiting until below 150.0C` で待たされた。

到達後、**5〜10 分のヒートソーク**を行う。ベッドが 60℃ に達しても内部は均一でない。
`temperature_sensor cartographer_coil` の上昇が鈍化したら平衡と判断してよい
（実機では 0.35℃/30s → 0.13℃/30s まで低下した時点で開始した）。

**2. ノズルを清掃する**

**最重要。** 残留フィラメントがあるとタッチ閾値が収束しない。150℃ 前後で真鍮ブラシ等を使う。

**3. X / Y をホーミングし、タッチモードにする**

```bash
G28 X Y
```

```bash
PROBE_SWITCH METHOD=touch
```

**4. Z をホーミングする**

```bash
G28
```

`homing_override` により `G0 Z10` → `G28 Y` → `G28 X` → `G1 X175 Y175` → `G28 Z` の順で動く。

> **実行前にノズルとベッドの隙間を目視すること。** Z は未ホーミングなので Klipper は
> 実際の高さを知らない。`G0 Z10` は「現在位置から 10mm 上げる」だけで、
> 下限は `position_min: -5`。**10mm 以上の余裕がない状態で始めない。**

**5. タッチ閾値を決める**

```bash
CARTOGRAPHER_THRESHOLD_SCAN
```

500 から 250 刻みで閾値を上げ、各値で 6 回タッチしてばらつきを測る。
**数分かかり、その間ノズルは何十回もベッドを突く。** 個々の閾値で
`Qualification Failed` が出るのは探索の一部であり異常ではない。

実機の結果（所要 3 分 56 秒）:

| 閾値 | ばらつき |
| --- | --- |
| 500 | 3.371 |
| 1500 | 0.868 |
| 2250 | 0.320 |
| **2500** | **0.000**（`ideal (6/6)`、標準偏差 0.0000） |

```bash
SAVE_CONFIG
```

> **ここで一度保存する。** 4 分かけた結果であり、失うと取り直しになる。
> `SAVE_CONFIG` は Klipper を再起動するため、**予熱とホーミングはやり直し**になる。

**6. スキャンモデルを生成する**

再起動後、予熱と `PROBE_SWITCH METHOD=touch` → `G28` をやり直してから:

```bash
G0 Z5 F600
```

```bash
PROBE_SWITCH METHOD=scan
```

```bash
CARTOGRAPHER_CALIBRATE
```

> **`G0 Z5` を省いてはいけない。** このコマンドは**手動 Z プローブ（紙テスト）**を開始し、
> Klipper の手動プローブは**開始位置より下でしか `ACCEPT` を受け付けない**。
> タッチ直後は Z=0（ベッド接触位置）にいるため、そこから始めると
> どこへ動かしても `!! Manual probe failed!` になる。**実機で踏んだ。**

手動プローブの操作:

| コマンド | 動作 |
| --- | --- |
| `TESTZ Z=-1` / `Z=-0.1` / `Z=-0.05` | 下げる |
| `TESTZ Z=+0.1` | 上げる |
| `TESTZ Z=-` | 直前の移動幅の半分だけ下げる |
| `ACCEPT` / `ABORT` | 確定 / 中止 |

Z=5 から刻みを細かくしながら下げ、ベッドに近づけて紙またはシックネスゲージで確認する。

> **厚みのあるゲージを使う場合は補正が要る。** 0.2mm ゲージで抵抗を感じた位置は
> 真の接触点より 0.2mm 高い。**ゲージを抜いてから `TESTZ Z=-0.2`** し、それから `ACCEPT` する。
> 抜かずに下げるとゲージを噛む。

```bash
SAVE_CONFIG
```

生成されるもの（実機の値）:

```ini
#*# [scanner model default]
#*# model_coef = ...（10 個の係数）
#*# model_range = 0.100000,5.000000
#*# model_temp = 52.085164
#*# model_offset = 0.00000
```

`model_temp` は**較正時のコイル温度**。以後の測定はこの値を基準に温度補正される。
ヒートソークが効いてくるのはここ。

**7. Z_TILT と ベッドメッシュ**

```bash
Z_TILT_ADJUST
```

```bash
BED_MESH_CALIBRATE
```

```bash
SAVE_CONFIG
```

モデル生成後は `PROBE_SWITCH` は不要（`G28` がスキャンで通る）。
このとき `G28` 後の Z は 0 ではなく 2mm 前後になる。**非接触で止まっているためで、正常。**

### 実機の結果（350 モデル）

| 項目 | 値 |
| --- | --- |
| Z_TILT 初期レンジ | **2.622885 mm** |
| Z_TILT 収束後 | **0.006127 mm**（許容値 0.0075）※粗調整→精密の 2 段で計 4 反復 |
| ベッドメッシュ | 90,104 サンプル → 900 点、所要 1 分 41 秒 |
| ベッド起伏 | **0.0992 mm**（−0.0439 〜 +0.0552） |

> **`Z_TILT_ADJUST` のログの読み方に注意。** `probe at X,Y,Z is z=...` の `z=` の値を
> 3 点で比較しても傾きは分からない。**各点の開始 Z が異なる**ため。
> 傾きは Klipper が出力する `Probed points range` を見る。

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

**実行前にセンサの生値を確認する。**

```gcode
ACCELEROMETER_QUERY
```

静止状態で **Z が約 −10000 mm/s²（−1G）** を示せば、センサと SPI 配線は正常。
ここが 0 や異常値なら、`cs_pin: scanner:PA3` / `spi_bus: spi1` の配線・設定を疑う。

```gcode
SHAPER_CALIBRATE
SAVE_CONFIG
```

`[resonance_tester]` の `probe_points` はベッド中央（300 モデルなら `150,150,20`、
350 モデルなら `175,175,20`）。

**5〜135Hz まで加速度を上げながら揺らすため、大きな音と振動が出る。正常。**
所要は X・Y あわせて 5 分程度。

### 実機の結果（2026-07-31 / 350 モデル）

| 軸 | 推奨シェイパー | 周波数 | 残留振動 | 推奨 `max_accel` |
| --- | --- | --- | --- | --- |
| X | `ei` | 79.2 Hz | 0.0% | 7200 |
| Y | `mzv` | 64.2 Hz | 0.0% | 7400 |

素の共振周波数（`zv` の値）は X 74.2Hz / Y 63.6Hz。**40Hz 以上あれば良好**で、
この機体は剛性が高い。X が Y より高いのは CoreXY の一般的な傾向
（Y はガントリー全体を動かすため質量が大きい）。

### `max_accel` の見直しが要る

**SIBOOR 出荷時は `max_accel: 10000`。これはシェイパー未設定を前提にした値。**
測定が示す推奨上限（X 7200 / Y 6600〜7400）を超えているため、そのままでは
高加速の区間で**過剰なスムージング＝角の丸まり**が起きうる。

実機では **7000** に変更した（両軸の推奨値を満たす）。

```ini
[printer]
max_accel: 7000
```

> **`max_accel` は `SAVE_CONFIG` では書き換わらない。** `SAVE_CONFIG` が触るのは
> `[input_shaper]` だけ。`[printer]` セクションは手で編集する。
>
> **順序に注意**: 先に `SAVE_CONFIG` を実行し、再起動後に `printer.cfg` を編集する。
> 逆順にすると、`SAVE_CONFIG` が Klipper 内部に保持した内容でファイルを書き直すため、
> **手編集が消える。**

## 6-6b. フィラメントのロードと押し出し方向の確認

`[extruder]` の `dir_pin` は 2024/09/21 に反転されている。**実機で必ず確認する。**

**1. ノズルを 200℃ に加熱する**（PLA。`min_extrude_temp` が 170 なので 170 未満では拒否される）

**2. フィラメント先端を斜めにカットし、エクストルーダのギアに軽く当たるところまで入れる**

> **奥まで押し込まないこと。** 方向が逆だった場合、押し込んだ状態で送ると
> フィラメントが引き戻されてギアが削り、粉を出す。当てるだけなら少し戻るだけで済む。

**3. ツールヘッドを上げてから、ゆっくり少量だけ送る**

```gcode
G28
G90
G0 X175 Y175 Z80 F3000
G91
G1 E5 F60
G90
```

`F60`（毎分 60mm）と遅くするのは、逆方向だった場合に目視して止める余裕を作るため。

| 観察 | 判定 |
| --- | --- |
| フィラメントが引き込まれる | **正常** |
| 押し戻される / ギアが逆に回る | `dir_pin` に `!` を付けて反転 |
| ギアは回るがフィラメントが動かない | 届いていない、またはテンション不足 |
| 何も動かない | 配線・モータ有効化の問題 |

正常なら送り続け、**ノズルから樹脂が出るまで**ロードする（`max_extrude_only_distance` が
50 なので 1 コマンド 50mm 以内）。`LOAD_FILAMENT` マクロも使える。

**垂れる樹脂がまっすぐ下に落ちれば正常。** カールしたり横に曲がるならノズルの詰まりや汚れ。

---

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

## 6-9. 較正データが保存されたことの確認

`printer.cfg` 末尾の `SAVE_CONFIG` ブロックに 3 セクションが揃っていれば完了。

```bash
curl -s "http://<PRINTER_IP>:7125/server/files/config/printer.cfg" | grep '^#\*# \['
```

```
#*# [scanner]                 <- scanner_touch_threshold
#*# [scanner model default]   <- モデル係数
#*# [bed_mesh default]        <- 900 点の高さマップ
```

較正前はこのブロック自体が存在しない（0 行）。**存在しない状態では印刷してはいけない。**

再起動後に `bed_mesh` の `profile_name` が空になるのは正常。プロファイルは保存されている。
手動で適用するなら:

```bash
BED_MESH_PROFILE LOAD=default
```

印刷時は `PRINT_START` 内で `BED_MESH_CALIBRATE` が走るため、通常は意識しなくてよい。

---

戻る → [../README.md](../README.md)
