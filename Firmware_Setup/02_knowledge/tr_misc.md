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

## `PWM pin max duration too large` — ホストと MCU の Klipper バージョン不整合

> **2026-07-30 に実機で発生・解決したケース。** 以下は実測値。

### 症状の連鎖

MCU ファームだけを個別に新しくすると、次の順にエラーが現れる。
**それぞれ別の問題に見えるが、根本原因は 1 つ（ホストと MCU のバージョン不整合）**である。

```
1) PWM pin max duration too large
2) MCU Protocol error / Unknown command: spi_set_software_bus
3) Internal error during connect: 'MCU' object has no attribute 'register_response'
4) MCU 'mcu' error during config: oids already allocated
```

UUID が揃うまで Klipper は接続段階で止まるため、**3 台目の UUID を入れた直後に初めて 1) が表面化する**。
ステップ 3 の操作が原因ではない。

### 1) `PWM pin max duration too large` の発生条件

`klippy/mcu.py`:

```python
mdur_ticks = self._mcu.seconds_to_clock(self._max_duration)
if mdur_ticks > MAX_SCHEDULE_TICKS:      # MAX_SCHEDULE_TICKS = (1<<31) - 1
    raise pins.error("PWM pin max duration too large")
```

`max_duration` を設定するのはヒーターのみ（`MAX_HEAT_TIME`）。つまり

```
MAX_HEAT_TIME × MCU クロック周波数 > 2,147,483,647
```

| Klipper | `MAX_HEAT_TIME` | STM32H723 クロック | 積 | 判定 |
| --- | --- | --- | --- | --- |
| v0.12.0 / v0.13.0 | 5.0 s | 400 MHz | 2.00e9 | ぎりぎり OK |
| 現行 master | 3.0 s | 520 MHz | 1.56e9 | OK |
| **混在** | **5.0 s**（古いホスト） | **520 MHz**（新しいファーム） | **2.60e9** | **エラー** |

Klipper は H723 を 400→520MHz にした際、**同時に `MAX_HEAT_TIME` を 5.0→3.0 に下げている**。片方だけ新しいと破綻する。

**該当するのは M8P (STM32H723) だけ。** EBB SB2209 と Cartographer V3 は RP2040 = 12MHz なので届かない。
本キットで `max_duration` を持つ PWM ピンは `[heater_bed] heater_pin`（M8P 側）。
`[extruder]` は EBB 側なので無関係。`[output_pin]` / `maximum_mcu_duration` はキットの cfg に存在しない。

### 診断コマンド

```bash
grep Loaded ~/printer_data/logs/klippy.log|tail -3
```

```bash
grep Git ~/printer_data/logs/klippy.log|tail -2
```

```bash
grep -o CLOCK_FREQ=[0-9]* ~/printer_data/logs/klippy.log|sort -u
```

```bash
curl -s localhost:7125/printer/info
```

> `klippy.log` は再起動のたびに追記される。`grep -m1` は過去セッションの行を拾うので使わない。
> ログ末尾には `~/klipper/out/klipper.dict` のダンプも出る。**これは手元のビルド成果物であり、
> 接続中の MCU とは限らない**（別ボード用の残骸が `MCU=stm32g0b1xx CLOCK_FREQ=64000000` 等として出た実例あり）。

### 実際に観測された値

| 項目 | 値 |
| --- | --- |
| ホスト klippy | `v0.12.0-317-gb89d55238`（SIBOOR イメージ同梱）→ `MAX_HEAT_TIME = 5.0` |
| M8P ファーム | `v0.13.0-152-gf54b7b937` → `CLOCK_FREQ=520000000` |
| EBB ファーム | `v0.13.0-152-gf54b7b937` → `CLOCK_FREQ=12000000` |
| Cartographer | `CARTOGRAPHER 5.0.0` |

### 解決策：ホストを MCU ファームと同一コミットに固定する

**これが最小の手数で 4 つの問題を同時に解決する。**

```bash
cd ~/klipper && git checkout <MCUファームのコミットID>
curl -sX POST "localhost:7125/machine/services/restart?service=klipper"
curl -sX POST localhost:7125/printer/firmware_restart
```

上の例では `git checkout f54b7b937`。理由:

- ホスト↔MCU のプロトコルが完全一致 → 2) が解消
- そのコミットの `MAX_HEAT_TIME` は 3.0 → 1) が解消
- そのコミットには `MCU.register_response` が存在 → 3) が解消
- **MCU の再書き込みが一切不要**

`FIRMWARE_RESTART` は 4) の `oids already allocated` に必須。
これは MCU に前回の設定が残っているだけで、ホスト再起動では消えない。

> **トレードオフ**: detached HEAD になるため Mainsail の Update Manager では更新不可表示になる。
> 戻すときは `git checkout master`（その場合は MCU の再書き込みが必要）。

### やってはいけないこと

- **`git pull` でホストを最新に上げる。**
  実例では `v0.12.0-317` → `v0.13.0-711` まで飛び、`MCU.register_response` が
  `register_serial_response` に改名済みだったため **Cartographer プラグインが壊れた**
  （`Internal error during connect: 'MCU' object has no attribute 'register_response'`）。
  cartographer-klipper は `scanner.py` / `cartographer.py` を **シンボリックリンク**で
  `klippy/extras/` に置くため、`grep -r`（リンクを辿らない）では検出できない。
  `__pycache__/scanner.cpython-39.pyc` の存在が手掛かりになる。
- **`MAX_HEAT_TIME` の書き換えだけで済ませる。**
  1) は消えるが 2) が残る。応急処置にしかならない。
  なお `git pull` 前にはこの改変を `git checkout klippy/extras/heaters.py` で戻す必要がある。

### 予防

**MCU ファームは必ずホストの `~/klipper` からビルドする。**
別クローンや別マシンでビルドすると、この不整合が起きる。

```bash
cd ~/klipper && make menuconfig && make -j4
```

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

### 訂正（2026-07-31、実機で確認）

**上の記述はスキャンモードにしか当てはまりません。**

タッチモード（`PROBE_SWITCH METHOD=touch`）では、**モデルがなくても `G28` は安全に実行でき、
むしろこれが較正の出発点**です。タッチ Z ホーミングは `scanner_touch_threshold`（既定 2500）
だけで動作し、モデルを参照しません。

実機ではタッチ Z ホーミングを先に行わないと `CARTOGRAPHER_THRESHOLD_SCAN` も
`CARTOGRAPHER_CALIBRATE` も開始できませんでした（どちらも Z=5 への移動を要求するため）。

正しい順序は [06 章 6-3](../01_procedure/06_calibration.md) を参照。

---

## LED (neopixel) が点灯しない

> **2026-07-31 に実機で切り分けたケース。** 結論は **EBB SB2209 のサブボード不良**。
> ただし**その前に確認すべきことが 2 つ**ある。設定側の勘違いであることが多い。

### まず確認: エフェクトの向き先は `my_neopixel`

**SIBOOR 出荷時の `printer.cfg` では、`[led_effect]` 4 つがすべて `my_neopixel` を対象にしている。**

```ini
[led_effect rainbow]
leds:
  neopixel:my_neopixel      ← ツールヘッドの LED ではない
```

キットには neopixel が 2 つ定義されている。

| 定義 | ピン | 数 | 実体 |
| --- | --- | --- | --- |
| `hotend_rgb` | `EBBCan:gpio16` | 3 (GRBW) | ツールヘッドの LED |
| `my_neopixel` | `PD15`（M8P） | 50 (GRB) | **フレーム用テープ LED。標準構成では未搭載** |

つまり **`SET_LED_EFFECT` を実行しても、標準構成では何も光らないのが正常**。
エフェクトは計算されているが、表示先のハードウェアが存在しない。

`printer.cfg` の `[neopixel]` セクションを見て、**エフェクトの対象がどちらか**を必ず確認する。

### 次に確認: LED 単体を直接光らせる

エフェクトを介さず `SET_LED` で直接叩く。エフェクトが動いていると上書きされるので先に止める。

```gcode
STOP_LED_EFFECTS
SET_LED LED=hotend_rgb RED=1 GREEN=1 BLUE=1 WHITE=1 SYNC=0 TRANSMIT=1
```

### 切り分け: 2 つの基板で同じ LED を試す

**これが最も確実。** 当キットには 5V RGB ポートが 2 つある（EBB の `gpio16` と M8P の `PD15`）。
**同じ LED を両方に繋いで比較すれば、LED 側と基板側を分離できる。**

| M8P | EBB | 判定 |
| --- | --- | --- |
| 光る | 光る | 正常 |
| **光る** | **光らない** | **EBB 側の不良。次項でサブボードを切り分ける** |
| 光らない | 光らない | LED かハーネスの不良 |

### 切り分け: EBB のサブボードを交換する

**「EBB 側の不良」と出たら、次はここを疑う。メイン基板ではない。**

EBB SB2209 は**メイン基板 + サブボード**の 2 枚構成で、**RGB コネクタはサブボード側**にある。
サブボードだけを予備品と入れ替えて再確認する。**実機ではこれで直った。**

| サブボード交換後 | 判定 |
| --- | --- |
| **光る** | **サブボードの不良。交換で完了**（UUID もファームも変わらない） |
| 光らない | メイン基板側を疑う段階に進む |

> **抜き差しは必ず電源を落としてから。** 通電中の抜き差しは LED と基板を壊す。
> **ピン並び順（5V / DIN / GND）は基板ごとに違う。** シルク印刷で確認する。
> 5V RGB ポートなので、**12V/24V のテープ LED を繋いではいけない。**

### 色ズレから LED のチャンネル数が分かる

赤単色を指定したのに **1 番目が赤・2 番目が白・3 番目が青**になる場合、
**設定は 3 チャンネル（GRB）だが、実物は 4 チャンネル（GRBW）**である。

`GRB` で赤を送ると `00 FF 00` の 3 バイトが繰り返される。これを 4 バイト単位で解釈すると:

| LED | 受け取るバイト | 解釈 (GRBW) | 見え方 |
| --- | --- | --- | --- |
| 1 | `00 FF 00 00` | R=255 | 赤 |
| 2 | `FF 00 00 FF` | G=255, W=255 | 白 |
| 3 | `00 00 FF 00` | B=255 | 青 |

**故障ではない。** `color_order` を実物に合わせれば直る。

### 実機での切り分け経過

| 検証 | 結果 |
| --- | --- |
| LED モジュール 2 個とも | **正常**（M8P では点灯） |
| EBB コネクタの給電 | **正常**（実測 4.87V） |
| 結線順 | **正常**（5V と GND が正しければ、残り 1 本は必然的に DIN） |
| MCU 種別・ピン名 | `rp2040` / `gpio16`。**BTT 公式サンプルと一致** |
| EBB の CAN・温度・ヒーター | すべて正常 |
| **`gpio16` のデータ出力** | **これのみ機能せず** |

ここまでで「RP2040 の GPIO 出力かレベルシフタの不良」と判断したが、**これは誤りだった。**

### 原因: EBB のサブボードの不良（2026-07-31 実機で解決）

**サブボードを予備品と交換したところ、LED は正常に点灯した。**

EBB SB2209 は **メイン基板とサブボード（ツールヘッド側のコネクタ基板）の 2 枚構成**で、
RGB コネクタはサブボード側にある。したがって **`gpio16` から出た信号は正常でも、
サブボード上の配線・コネクタが死んでいれば LED には届かない。**

> **重要: 上表の「`gpio16` のデータ出力が不良」という結論は、
> サブボードを切り分けていなかったために生じた誤診である。**
> **メイン基板の MCU を疑う前に、必ずサブボードを交換して確かめること。**
> 給電（5V）とデータ（DIN）はサブボード上の別経路のため、
> **「4.87V 来ているのに光らない」はサブボード不良の典型的な症状**になる。

対処は **サブボードの交換のみ**。メイン基板・MCU・ファームウェア・`printer.cfg` は
いずれも交換不要で、**CAN UUID も変わらない**（UUID はメイン基板側が持つ）。

> 同症状の報告が [bigtreetech/EBB issue #78](https://github.com/bigtreetech/EBB/issues/78) にあるが、
> **解決策が記載されないままクローズ**されている。サブボードの交換で直る例として本件が該当する可能性がある。

---

## ノズルがベッドにめり込む / 高さが一様に低い

> **2026-08-05 に実機で切り分けた。** 発端は「印刷のセットアップ中に停止し、再開したらめり込んだ」という事象。
> **結論から言うと、キャンセルは原因ではなかった。** 真因はタッチ較正時のノズル温度。

### 結論

**タッチ較正時と印刷時でノズル温度が違うと、その差だけノズルが低くなる。**

ノズルは熱で伸びる。冷えた状態でタッチして Z 原点を決め、その後 200℃ まで加熱すると、
**伸びた分だけ指令値より低い位置に降りる。**

### 実測データ

同一機体・同一設定で、タッチ時のノズル温度だけを変えて測定した結果。

| タッチ時のノズル温度 | タッチ結果 | 冷間との差 |
| --- | --- | --- |
| 約 30℃（冷間） | 229.7750 | — |
| 約 30℃（冷間・電源遮断後） | 229.7838 | +0.009 |
| 150〜190℃（余熱あり） | 229.8212 | +0.046 |
| **220℃ から降温（`M109 S220` 経由）** | **229.8500** | **+0.075** |

**冷間と高温で 0.075mm 動く。** 各回の標準偏差は 0.0006〜0.0042 なので、測定ノイズではない。

物理測定（0.2mm シックネスゲージ）では、**指令 Z0.2 に対して実隙間が 0.2mm 未満**だった。
`Z0.28` まで上げてようやく一致し、**常時 0.08mm 低い**ことが確認できた。

### なぜスライサー経由だと条件が変わるのか

SIBOOR 出荷プロファイルの開始 G-code はこうなっている。

```gcode
M190 S55
M109 S220                          ← PRINT_START の前にノズルを加熱
PRINT_START EXTRUDER=220 BED=55
```

**`PRINT_START` が呼ばれた時点で、ノズルは既に 220℃ になっている。**
Cartographer はタッチ前に温度上限を適用し、ログに次を出す。

```
Target hotend temperature 219.9 exceeds maximum allowed temperature 150.0 lowering to 150.0
Initiating Touch Procedure...
```

**150℃ へ下げてからタッチするが、そこからどれだけ冷えた状態で実際に接触するかは直前の履歴で変わる。**
そのため実行ごとにタッチ結果がぶれる。

> **`PRINT_START` を手打ちして検証すると再現しない。** ノズルが冷間のままになり、
> スライサー経由（`M109` 先行）と条件が違ってしまうため。**検証は必ず実際の印刷経路で行う。**

### 対処

**順序が重要。温度条件を固定してから、オフセットを測り直す。**

1. `PRINT_START` の `CARTOGRAPHER_TOUCH` 直前で、**ノズル温度を固定値（150℃ 等）にして待つ**
2. その条件で再測定し、残る系統誤差を `scanner_touch_z_offset`（既定 0.05）に反映

### 否定された仮説（同じ道を辿らないための記録）

| 仮説 | 検証方法 | 結果 |
| --- | --- | --- |
| gcode オフセットの残留 | `PRINT_START` 冒頭の `SET_GCODE_OFFSET Z=0` を確認 | **否定。** 既に存在する |
| 古いベッドメッシュの二重適用 | `Z_TILT_ADJUST` 冒頭の `BED_MESH_CLEAR` を確認 | **否定。** 既に存在する |
| `Z_OFFSET_APPLY_PROBE` の加算 | `model_offset` を実測 | **否定。** `0.00000` |
| 電源遮断による設定破損 | 較正中に遮断し SHA-256 照合 | **否定。** 完全一致 |
| キャンセル→再開でめり込む | 再開後にゲージ実測 | **否定。** 基準と同じ |

> **`homing_origin.z` を監視しても無駄。** `CARTOGRAPHER_TOUCH` は gcode オフセットを使わず、
> **Z 原点そのものを書き換える。** 実測値は全実行で `0.0` のままだった。
> **物理測定（シックネスゲージ）が唯一の判定手段。**

### 副次的に見つかった 2 つの欠陥

**1. `CANCEL_PRINT` は即座に効かない。**
`BED_MESH_CALIBRATE` の完了を待ってから適用される。実測で **40 秒**かかり、
その間にタッチ較正まで完走していた。「セットアップ中に止めた」つもりでも、実際には最後まで走っている。

**2. 同一セッション 2 本目は Z_TILT の粗調整が飛ぶ。**

```jinja
{% if not printer.z_tilt.applied %}
  _Z_TILT_ADJUST horizontal_move_z=10 retry_tolerance=1   # 粗調整
{% endif %}
_Z_TILT_ADJUST horizontal_move_z=2                        # 微調整
```

`printer.z_tilt.applied` は**キャンセルでは False に戻らない**（電源遮断では戻る）。
ログ上の違いは明確で、**粗調整のある回は 0 回で収束、飛んだ回は 4 回リトライ**した。

| 実行 | 粗調整 (`tolerance: 1.000000`) | 収束 |
| --- | --- | --- |
| Klipper 再起動直後 | あり | 0 回 |
| 同一セッション 2 本目 | **なし** | **4 回** |

いきなり 2mm の高さからプローブを開始するため、ガントリが傾いていれば突っ込む。
`CANCEL_PRINT` に `BED_MESH_CLEAR` と `SET_GCODE_OFFSET Z=0` を追加し、
条件分岐を外して**毎回粗調整から行う**のが安全。

---

## 印刷開始直後だけ吐出されない（プライムラインと外周が出ない）

> **2026-07-31 に実機で発生。** 充填部分は正常に出たため、詰まりでもエクストルーダ不良でもない。

### 原因

**印刷前にノズルを高温で長時間放置したこと。**

溶融した樹脂は自重で垂れ続け、**メルトゾーンに空隙ができる**。次に押し出しても、
その空隙が埋まるまで樹脂は出てこない。実機では吐出確認のために 200℃ へ上げたあと、
G-code を用意する間ずっとその温度を維持していた。結果、
**プライムライン 20mm + 外周 2 周 14mm = 約 34mm 分**が空隙の充填に消費された。

### 見分け方

- **充填（内部）は正常に出ている** → 詰まりではない。空隙が原因
- 途中から急に正常になる → 同上
- 最後まで出ない → 詰まり・フィラメント切れ・エクストルーダ空回りを疑う

### 対処（効果の大きい順）

**1. 印刷前にノズルを高温で放置しない。**
`PRINT_START` が加熱を担当する設計なので、**事前加熱は不要**。
待機が必要なら 150℃ に留める。PLA はこの温度でほとんど垂れない。

**2. 高温で待つ場合はフィラメントを引き戻す。**

```gcode
G91
G1 E-5 F300
G90
```

**3. 印刷前にパージする。** `LOAD_FILAMENT` マクロは `purge_distance: 25` で捨て吐出する。
**ノズルから樹脂が連続して出ることを目視してから**印刷を開始する。

**4. スライサーでスカートを有効にする。** 造形物の周囲に捨て輪郭を引き、
吐出が安定してから本体に入る。**通常運用ではこれが最も現実的。**

> `printer.cfg` の `DRAW_LINES` マクロはベッド手前（Y=0 と Y=0.4）に 2 本線を引くもの。
> プライムラインの確認には使えるが、**`bed_mesh` の範囲（30〜320）の外側**なので
> Z オフセットの追い込みには向かない。中央にパッチを印刷して判断すること。

---

## Cartographer 較正でつまずく 4 つの箇所

> **2026-07-31 に実機で全部踏んだもの。** 詳しい手順は [06 章 6-3](../01_procedure/06_calibration.md)。

### 1. `!! No Scanner model loaded`（`G28` 実行時）

**原因**: プローブがスキャンモードのまま。**`calibration_method: touch` を `printer.cfg` に
書いてあっても、実行時モードは touch にならない。** Klipper 再起動のたびにリセットされる。

**対処**:

```bash
PROBE_SWITCH METHOD=touch
```

モデル生成後は不要になる。

### 2. `!! Must home axis first: ... 5.000`

**原因**: `CARTOGRAPHER_THRESHOLD_SCAN` / `CARTOGRAPHER_TOUCH` は Z=5 へ移動するため、
**Z ホーミング済みが前提**。`CARTOGRAPHER_TOUCH` は「タッチでホームする」コマンドだが、
**Z の初回確立には使えない**（それ自体が Z ホーミング済みを要求する）。

**対処**: 先に `PROBE_SWITCH METHOD=touch` → `G28`。

### 3. `!! You are not in scan mode.`（`CARTOGRAPHER_CALIBRATE` 実行時）

**原因**: モデル生成はスキャンモードで行う。

**対処**: `PROBE_SWITCH METHOD=scan`。`printer.cfg` を書き換える必要はない。

### 4. `!! Manual probe failed! Use TESTZ commands to position the nozzle prior to running ACCEPT.`

**原因**: Klipper の手動プローブは**開始位置より下でしか `ACCEPT` を受け付けない**。
タッチ Z ホーミング直後は Z=0（ベッド接触位置）にいるため、そこから始めると
上へしか動けず、必ず失敗する。

**対処**: `CARTOGRAPHER_CALIBRATE` の前に `G0 Z5 F600` で上げておく。

### おまけ: `Extruder temperature 150.0C is still too high, waiting until below 150.0C`

`scanner_touch_max_temp` の既定が 150 で、**その値「以上」だと拒否される**。
ノズル目標は **140℃** にする。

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
