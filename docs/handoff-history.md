# Handoff history

新しいものが上。`HANDOFF.agent.md` を短縮・置換する前に、旧内容の要点をここへ退避すること。

---

## 2026-07-30 — 初回ハンドオフ作成

**先行ハンドオフ**: なし。本日時点で `AGENTS.md` / `CLAUDE.md` / `HANDOFF*.md` / `docs/` は
いずれも存在せず、退避すべき既存記述はなかった。

### この時点の Git 状態

- branch: `main`（`origin/main` を追跡）
- HEAD: `2dccfff Correction content`
- worktree: `Firmware_Setup/` のみ未追跡。他はクリーン
- remote: `origin` = https://github.com/Kie610/SIBOOR-Voron-Trident-June.git のみ。
  上流 `Lzhikai/...` は未登録

### この時点で行った作業

1. リポジトリ全体を調査し、ビルド系を持たない資産リポジトリであることを確認した。
2. 上流 Release を GitHub API で列挙し、`CB2-1017.img.xz` が
   Release V1.0.2 (`2024-1017`, 2024-10-17, 1.42GB) の添付バイナリであること、
   本リポジトリのファイルからは生成できないことを確認した。
3. 一次情報（SIBOOR docs / BTT Wiki / Cartographer docs / Dr. Klipper Wiki）を収集し、
   `Firmware_Setup/` として手順書・ナレッジ・参考資料を新規作成した。

### 調査で確定した主要事実（当時の根拠つき）

| 事実 | 根拠 |
| --- | --- |
| CB2 は eMMC 32GB を内蔵し、SD と二重に OS が入ると意図しない方が起動する | BTT CB2 Wiki "Precautions" |
| `minimal` イメージは root のみで、初回起動時にコンソールでユーザ作成を促す | BTT CB2 README / Dr. Klipper Wiki |
| RKDevTool は `.xz` を直接書き込めない（`.img` に展開が必要） | BTT CB2 Wiki "Flashing the System" |
| eMMC 直書きすると `system.cfg` を PC から編集できず WiFi 設定手段が無くなる | BTT CB2 Wiki 同上 |
| M8P は `USB to CAN bus bridge` でビルドしないと `can0` が生えない | Dr. Klipper Wiki / printer.cfg の `canbus_interface: can0` |
| CAN ビットレートは 1000000 | Cartographer 公式ファーム名 `Survey_Cartographer_CAN_1000000_8kib_offset.bin` |
| UUID は「未割り当ての CAN デバイス」のみ列挙されるため 1 台ずつ接続して取得する | SIBOOR Initial Startup (Dec/05) |
| 画面は BTT HDMI5（HDMI 接続）。`overlays=hdmi` / `ks_src` で指定 | SIBOOR BOM / BTT CB2 Wiki |

### 未解決のまま引き継いだ事項

- U1: 実機での焼き込み・起動・CAN 通信を一切実行していない（すべて文献調査ベース）
- U2: `CB2-1017.img` を展開していないため、can0 設定の同梱有無が未確認
- U3: `ks_src` の実値（`HDMI-1` / `HDMI-A-1`）が未確認
- U4: 上流リポジトリが git remote 未登録で、上流差分を取得していない

### 補足（当時のユーザー報告）

過去に手順を調べながら自力で焼き込みを試みた際、

- 起動時に Armbian の画面が出てしまった
- CAN の UUID が取得できなかった

という 2 件の不具合に遭遇している。本調査ではこの 2 件について原因候補を整理し、
`Firmware_Setup/02_knowledge/tr_armbian_console.md` と
`Firmware_Setup/02_knowledge/tr_can_uuid.md` に切り分け手順としてまとめた。
**ただし実機での再現・解消は未検証**であり、原因特定は文献に基づく推定である。

---

## 2026-08-16 — HANDOFF.agent.md から退避した項目

`HANDOFF.agent.md` は 4096 バイト上限のため、決着済みの項目をここへ移した。

### complete から移動（いずれも C: 確認済み）

- 実機 Klipper 復旧。ホストと MCU の版ズレが原因。詳細は `Firmware_Setup/02_knowledge/tr_misc.md`。
- 実機 KlipperScreen 復旧。venv の psutil 欠落が原因。
- sonar が停止しているのは `sonar.conf` の `enable: false` によるもので正常。
- `max_accel` は 10000 → 7000 へ変更。シェイパー測定の推奨上限に合わせた。

### verified から移動

- C: 2026-07-30 — evidence: status=PASS; kind=hardware; command=systemctl status KlipperScreen;
  environment=BTT CB2 / BTT HDMI5; scope=再起動停止と実画面表示を目視確認;
  counts=passed=1, failed=0, skipped=0, not-run=0

### 「起動時に Armbian の画面が出る」問題について（2026-08-16 追記）

本ファイル冒頭の「補足（当時のユーザー報告）」に記録した 2 件のうち、
**Armbian の表示に関する件は原因を特定した。**

2 台目（先に購入した機体）で `/etc/os-release` の `PRETTY_NAME` が
`BTT-CB2_1.0.3_Armbian 23.05.0-trunk Bullseye` から `Armbian 25.2.3 bullseye` へ
変わっていた。原因は **`apt full-upgrade` 相当の実行**で、
`/etc/apt/sources.list.d/armbian.list` 経由で **Armbian 版 `base-files`
（`25.2.3-11.1+deb11u11-bullseye`）が Debian 版（`11.1+deb11u9`）を置き換えた**こと。
Armbian の `base-files` は `/etc/os-release` を所有する。
起動時の見た目は **`armbian-plymouth-theme` の 24.5.1 → 25.2.3 更新**による。

**カーネル・`/boot/armbianEnv.txt`・`/etc/armbian-release`・BTT の BSP パッケージ
（`armbian-bsp-cli-bigtreetech-cb2-legacy`）はいずれも両機で完全同一。**
版数差は 148 パッケージ（共通 977）で、大半は Debian の点更新。
有効な systemd ユニットも両機同一。機能面の実害は確認されていない。

> 当初 `/etc/armbian-release` の上書きと推定したが、**実測の結果これは誤り**だった。
> 実体は `/etc/os-release` を所有する `base-files` の入れ替え。

> ただし当時の報告がどちらの現象を指すのかは切り分けていない。候補は 2 つある。
> 1 つはここで特定した**ブランディングのロゴ表示**。
> もう 1 つは**コンソール画面が表示される現象**で、こちらは
> `Firmware_Setup/02_knowledge/tr_armbian_console.md` の対象として別件で残る。

### 2026-08-16 追加退避（サイズ確保のため）

- C: `Firmware_Setup/` 新規作成（手順 8、ナレッジ 3、参考資料 3）。
- C: M8P V2.0 に Recovery ボタンなし。DIP は eeprom-WP/NEXTRST/RPIBOOT/USBOTG。
  （詳細は `Firmware_Setup/03_reference/hardware.md`）
- C: 2026-07-31 — evidence: status=PASS; kind=compile; command=validate_handoff.py;
  environment=Windows 11; scope=書式・サイズのみ; counts=passed=68, failed=0, skipped=0, not-run=0

### 2026-08-16 追加退避（状態合わせ後のサイズ確保）

- C: ビルド系のない資産リポジトリ。`CB2-1017.img.xz` は上流 Release 添付物。
- C: 較正完了。閾値・モデル・Z_TILT・メッシュ・Shaper を保存。試し印刷合格。
  （2026-07-31 時点。**cartographer を v1.2.5 へ上げたため再較正が必要になった**）
- C: Moonraker REST に Windows から直接届く。venv 管理も任せられる。
  （2026-08-16 に非対話 SSH も通るようになり、こちらが主経路になった）
- C: 手順書は SIBOOR `CB2-1017.img.xz` 前提。BTT 公式最新は代替。
- C: 一次情報は `03_reference/excerpts.md` に英語のまま保存。

### 2026-08-16 — OS 更新と 2 台の状態合わせ

両機で `apt full-upgrade` を実施し、`Armbian 26.8.1 bullseye` で揃えた。
カーネルは両機とも `4.19.232-bigtree-cb2` のまま変わっていない。
パッケージ差は 148 件から 1 件（`armbian-config`）へ縮小。

2 台目へ `update-plan.md` のフェーズ 1〜3 を適用し、
sonar / crowsnest / moonraker / mainsail / KlipperScreen / led_effect / cartographer を
1 台目と同じ版へ揃えた。コンポーネントは 10 件中 9 件一致。

**罠**: 更新開始直後、`sonar` と `crowsnest` が
`Update aborted, repo not valid`（HTTP 400）で即座に拒否された。git 側は正常。
原因は Moonraker のリポジトリ検証結果のキャッシュ切れで、検証は週 1 回しか走らない。
`GET /machine/update/status?refresh=true` で全リポジトリを再検証させると解消した。

### 2026-08-16 — cartographer v1.2.5 化に伴う再較正（U11 の決着）

`HANDOFF.agent.md` の verified から退避した 2026-07-31 の記録。今回の再較正で置き換わった。

- C: 2026-07-31 — evidence: status=PASS; kind=hardware; command=CARTOGRAPHER_*, Z_TILT_ADJUST,
  BED_MESH_CALIBRATE, SHAPER_CALIBRATE; environment=BTT CB2 / Cartographer V3 / 350;
  scope=較正と試し印刷。閾値 2500、Z_TILT 0.0061mm、起伏 0.0992mm、shaper ei79.2/mzv64.2;
  counts=passed=6, failed=0, skipped=0, not-run=0

**罠**: v1.2.5 は `ScannerModel.validate()` を `home_start()` から呼ぶ。
保存済みモデルの `model_fw_version` と `model_mode` を実機の値と突き合わせ、
食い違えば `command_error` を投げる。**ホーミングが丸ごと止まる。**
v1.2.0 はこの 2 キーを書いていなかったため、既定値 `UNKNOWN` / `unknown` が入り必ず落ちる。

回避策として 1 台目の `[scanner model default]` へ
`model_mode = touch` と `model_fw_version = CARTOGRAPHER 5.0.0` を手で追記した。
プローブのファームは一度も焼き直しておらず、モデルは実際に 5.0.0 で作られていたため
申告として正しい。同時に `[scanner]` の `mode: touch` が 1 台目だけコメントアウトされていたのを
有効化した（`validate()` は `model_mode` と解決後の `calibration_method` も突き合わせるため）。
2 台目は両キーを既に持っており対処不要だった。

その後 `CARTO_THRESHOLD_SCAN` → `CARTO_CALIBRATE` → `BED_MESH_CALIBRATE` を両機で実施。
モデルが正規に作り直され、手書きの申告行は Klipper 自身の `save()` に上書きされた。

| | 1 台目 | 2 台目 |
| --- | --- | --- |
| `scanner_touch_threshold` | 2500 → 1750 | → 1000 |
| `model_coef[0]` | 1.436484… → 1.498525… | 1.461084… → 1.529584… |
| `model_temp` | 52.085164 → 40.749921 | 29.368717 → 36.872354 |
| メッシュ起伏（30×30） | 0.1281mm | 0.1192mm |

閾値が変わると基準面も動くため、**07-31 の起伏 0.0992mm と今回の値は比較できない。**
今回の両機の値どうしは同一手順・同一版で測ったので比較でき、差は 0.009mm に収まる。

2 台目の閾値 1000 は 1 台目の 1750 に対して低い。同一構成でこの開きは説明がつかず、
プローブ取り付けの剛性差が疑われる。`CARTO_TOUCH` の反復でばらつきを見る必要がある。

### 2026-08-17 — ドライバファンの不動を `cycle_time` で解決

2 台目で `[controller_fan driver_fan]`（旧型 4010 ×2 / `PF6`）が回らなかった。
**原因は `cycle_time: 0.00003`（33kHz）で、旧型ファンの内蔵ドライバが起動できていなかった。**
`cycle_time: 0.01`（100Hz）へ下げて解決。切り分けの詳細は `docs/fan-retrofit.md` の 6 章。

切り分けで消した容疑者と、その根拠は次のとおり。

| 観測 | 消えた容疑者 |
| --- | --- |
| 0.8 で 20V、0.4 で 10V（24×0.8 / 24×0.4 と一致） | MOSFET・PWM 生成・VF ジャンパ |
| `PF6` → `PF8` へ移設しても症状が同一 | ポート故障 |
| コネクタ端子へ安定化電源で 24V を直接与えると 2 個とも回る | 配線・圧着・極性・ファン本体 |

**教訓**: テスタの電圧値は PWM の波形を区別しない。純直流 24V も 33kHz チョップの平均も
同じ「20V」を返すため、電圧値を根拠にすると切り分けが止まる。

HANDOFF から退避した SSH 疎通の evidence:

- C: 2026-08-16 — evidence: status=PASS; kind=hardware; command=ssh 'hostname; uptime';
  environment=Windows OpenSSH 9.5p2 / CB2 2 台; scope=鍵認証の疎通のみ;
  counts=passed=2, failed=0, skipped=0, not-run=0
