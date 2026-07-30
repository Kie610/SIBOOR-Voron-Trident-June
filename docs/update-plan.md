# コンポーネント更新計画

作成: 2026-07-30 / 対象機: `Trident-June` (<PRINTER_IP>)

Mainsail のアップデートマネージャーに出ている更新を、**安全な順序で段階的に**適用するための計画。
一度に全部やらないこと。**今日の障害はすべて「片側だけ新しくした」ことが原因だった。**

---

## 絶対に守るルール

### 1. 「すべてのコンポーネントを更新」ボタンを押さない

Klipper が巻き込まれ、MCU ファームとの対応が崩れる。
[tr_misc.md](../Firmware_Setup/02_knowledge/tr_misc.md) の症状連鎖が再発する。

### 2. Klipper を単独で更新しない

現在のホストは **`f54b7b937`（v0.13.0-152）に固定（detached HEAD）**。
これは **M8P と EBB に書き込まれているファームと同一コミット**であり、意図的な状態。

Klipper を更新するなら、**必ず M8P と EBB のファームを同じソースから焼き直す**こと。
セットでしか動かせない。

> **注意**: アップデートマネージャーの `klipper` 行が `v0.13.0-711-gd7cea5bb` /
> 「最新の状態」と表示されることがあるが、これは **Moonraker のキャッシュで実態と異なる**。
> 実際は `git -C ~/klipper describe --tags` で確認すること。
> パネル右上の更新アイコンで再取得できる。

### 3. 更新前に現在の版数を控える

```bash
for d in klipper moonraker KlipperScreen cartographer-klipper;do echo -n "$d ";git -C ~/$d describe --tags --always;done
```

```bash
grep Loaded ~/printer_data/logs/klippy.log|tail -3
```

### 4. 1 つ更新するごとに必ず動作確認する

```bash
curl -s localhost:7125/printer/info
systemctl status KlipperScreen --no-pager|head -8
```

まとめて更新して壊れると、**どれが原因か切り分けられなくなる。**

---

## 更新対象一覧（2026-07-30 時点）

| コンポーネント | 現在 | 最新 | リスク | 備考 |
| --- | --- | --- | --- | --- |
| sonar | v0.1.3-1 | v0.2.0-1 | 低 | ネットワーク keepalive。独立 |
| mainsail-config | v1.2.1-0 | v1.2.1-1 | 低 | 設定断片のみ |
| crowsnest | v4.1.9-1 | v4.2.0-1 | 低 | カメラ streamer。独立 |
| moonraker | v0.9.3-0 | v0.10.0-31 | 中 | API が変わる。mainsail とセット |
| mainsail | v2.12.0 | v2.18.2 | 中 | 新版は新しい moonraker API を前提とする |
| KlipperScreen | v0.4.4-33 | v0.4.7-149 | 中 | **venv の再インストールが必須** |
| led_effect | v0.0.13-0 | v0.0.19-0 | 中〜高 | Klipper の extras プラグイン |
| cartographer | v1.0.0-59 | v1.2.5-0 | **高** | Klipper API と密結合。プローブ FW も要更新の可能性 |
| klipper | v0.13.0-152 | (固定) | **最高** | **MCU 再書き込みとセットでのみ** |
| print_area_bed_mesh | v1.2.1-21 | 最新 | — | 更新不要 |
| システム (apt) | — | 80 packages | **高** | Armbian + BTT 独自カーネル 4.19 |

---

## 推奨する実施順序

### フェーズ 1 — 低リスク（単独で実施可）

1. `sonar`
2. `mainsail-config`
3. `crowsnest`

いずれも Klipper 本体から独立しているため、単独更新で問題になりにくい。

> `crowsnest` は起動時の `unknown control 'white_balance_automatic'`
> （v4l2 のコントロール名がカーネル 4.19 世代と食い違っている）の出所と思われる。
> 更新でこのメッセージが変わる可能性がある。**このメッセージ自体は無害。**

各更新後に `curl -s localhost:7125/printer/info` が `ready` のままか確認する。

### フェーズ 2 — Web スタック（2 つをセットで）

4. `moonraker`（先）
5. `mainsail`（後）

**順序を守る。** 新しい Mainsail は新しい Moonraker の API を前提にしているため、
Mainsail を先に上げると画面が正しく動かなくなることがある。

Moonraker 更新中は Web UI が一時的に落ちる。SSH は生きているので慌てないこと。
更新後に Moonraker が起動しない場合は Python 依存の再インストールを確認する。

### フェーズ 3 — KlipperScreen（venv 再構築が必須）

6. `KlipperScreen`

**更新後に必ず venv の依存関係を入れ直す。**
これを飛ばすと、今日と同じ `ModuleNotFoundError` によるクラッシュループになる。

```bash
curl -sX POST "localhost:7125/machine/services/stop?service=KlipperScreen"
~/.KlipperScreen-env/bin/pip install -r ~/KlipperScreen/scripts/KlipperScreen-requirements.txt
curl -sX POST "localhost:7125/machine/services/start?service=KlipperScreen"
```

確認は「再起動しなくなったこと」で見る。

```bash
systemctl show KlipperScreen -p NRestarts
systemctl status KlipperScreen --no-pager|head -8
```

詳細は [tr_armbian_console.md](../Firmware_Setup/02_knowledge/tr_armbian_console.md) の原因 C-2。

### フェーズ 4 — Klipper 周辺（まとめて実施、要判断）

7. `klipper` + `cartographer` + `led_effect` + **MCU ファーム再書き込み**

**ここは 1 つの作業単位。**個別にやってはいけない。手順:

1. `cd ~/klipper && git checkout master && git pull`
2. `~/klipper` から **M8P のファームをビルドして書き込む**
   （[04 章 4-6 方法 B](../Firmware_Setup/01_procedure/04_printer_cfg_and_can.md)）
3. 同じく **EBB SB2209 のファームを CAN 経由で書き込む**（4-7）
4. `cartographer` と `led_effect` を更新
5. 必要なら Cartographer プローブの FW も更新
   （[05 章](../Firmware_Setup/01_procedure/05_cartographer.md)）
6. `FIRMWARE_RESTART` して 3 MCU すべてが接続することを確認

**このフェーズをやる前に、必ず現在動いている状態のバックアップを取ること。**
最低限 `~/printer_data/config/` は保全する。

> **判断材料**: 現状の組み合わせは SIBOOR が検証した構成に近く、実機で `ready` に到達している。
> 新機能が必要でないなら、**フェーズ 4 をやらない**という選択も十分合理的。

### フェーズ 5 — システムパッケージ（別途、慎重に）

8. `システム` (80 packages)

**「アップグレード」ボタンを押す前に、何が更新されるかを確認する。**

```bash
apt list --upgradable
```

このイメージは **Armbian 23.05 + BTT 独自カーネル `4.19.232-bigtree-cb2`** で、
カーネルや firmware、`armbian-*` パッケージが更新対象に入っていると
**起動しなくなる / 画面が出なくなる**リスクがある。

カーネル関連を保留する:

```bash
sudo apt-mark hold linux-image-* linux-dtb-* linux-u-boot-* armbian-*
```

そのうえでセキュリティ更新中心に絞るのが無難。

---

## 各フェーズ後の共通チェック

- [ ] `curl -s localhost:7125/printer/info` が `"state": "ready"`
- [ ] `grep Loaded ~/printer_data/logs/klippy.log|tail -3` で 3 MCU が接続
- [ ] 5 インチ画面に KlipperScreen が表示されている
- [ ] `systemctl show KlipperScreen -p NRestarts` が増え続けていない
- [ ] ブラウザで Mainsail が開く

いずれかが崩れたら、**次のフェーズへ進まずその場で切り分ける。**
