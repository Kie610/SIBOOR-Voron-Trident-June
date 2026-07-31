# コンポーネント更新計画

作成: 2026-07-30 / 対象機: `Trident-June`

> 本文中の `<PRINTER_IP>` は各自の機体の IP に読み替える。
> **公開リポジトリのため、実際の IP アドレスは記載しない。**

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

## 実行中の進捗を見る（SSH 側の定点観測）

更新マネージャーの出力は **Moonraker のログにすべて流れる**。これが一次情報。

```bash
tail -f ~/printer_data/logs/moonraker.log
```

もう 1 ペイン割けるなら状態を並べておく。MobaXterm は右クリック →
`Split` → `Horizontal split` でペインを分割できる。

```bash
watch -n 2 'systemctl is-active klipper moonraker KlipperScreen crowsnest sonar; curl -s localhost:7125/printer/info | head -c 120'
```

- **`htop` では「今どのステップか」は分からない。** 走っているのが `git` か `pip` か
  `apt` かが見える程度。ただし `make -j4` や PyGObject のソースビルドのように
  **数分無言になる工程**で「固まったのか動いているのか」を判断するには有効。
- Mainsail の更新マネージャー画面はライブコンソールを持つ。
  API 経由で叩いた場合も同じ出力がそこに流れる。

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

#### 実施記録: 2026-07-31 — 完了

Windows から Moonraker REST に直接届くため、SSH を経由せず実施できた。

```bash
curl -sX POST "http://<PRINTER_IP>:7125/machine/update/client?name=<名前>"
```

| コンポーネント | 更新前 → 更新後 |
| --- | --- |
| sonar | v0.1.3-1 → v0.2.0-1 |
| mainsail-config | v1.2.1-0 → v1.2.1-1 |
| crowsnest | v4.1.9-1 → v4.2.0-1 |

判明したこと:

- **`mainsail-config` の更新は Klipper を再起動させる**（設定断片を書き換えるため）。
  更新直後は `/printer/info` が `503 Klippy Host not connected` を返す。**異常ではない。**
  復帰待ちは `curl --retry 20 --retry-delay 5 --retry-all-errors -f` で吸収できる。
- **`sonar` は更新後 `inactive/dead` だった。→ 後日、更新とは無関係と判明。**
  `~/printer_data/config/sonar.conf` が **`enable: false`**（SIBOOR 出荷時の既定）。
  sonar はサービスを起動しても設定が false なら自ら終了する。**正常な挙動。**
  WiFi のスリープ対策デーモンなので、有線接続なら無効のままでよい。
- `moonraker-obico` が `activating/auto-restart` を繰り返しているが、
  これは Obico 未設定による既存状態でフェーズ 1 とは無関係。
- Klipper は `v0.13.0-152-gf54b7b937` のまま。巻き込まれていない。

> **次フェーズへの教訓**: 更新前に `system_info` のサービス状態も控えること。
> 版数だけでは「更新でサービスが落ちたか」を後から判定できない。
>
> ```bash
> curl -s "http://<PRINTER_IP>:7125/machine/system_info"
> ```

### フェーズ 2 — Web スタック（2 つをセットで）

4. `moonraker`（先）
5. `mainsail`（後）

**順序を守る。** 新しい Mainsail は新しい Moonraker の API を前提にしているため、
Mainsail を先に上げると画面が正しく動かなくなることがある。

Moonraker 更新中は Web UI が一時的に落ちる。SSH は生きているので慌てないこと。
更新後に Moonraker が起動しない場合は Python 依存の再インストールを確認する。

#### 実施記録: 2026-07-31 — 完了

```bash
curl -sX POST "http://<PRINTER_IP>:7125/machine/update/moonraker"
curl -sX POST "http://<PRINTER_IP>:7125/machine/update/client?name=mainsail"
```

| コンポーネント | 更新前 → 更新後 |
| --- | --- |
| moonraker | v0.9.3-0 → v0.10.0-31 |
| mainsail | v2.12.0 → v2.18.2 |

判明したこと:

- **Moonraker の更新は想定より静かだった。** メジャー版が上がる更新だが、
  API 呼び出しはそのまま `{"result": "ok"}` を返し、再接続待ちも数秒で済んだ。
  それでも切断は起こりうるので `--retry` 付きで待つ構えは崩さないこと。
- Klipper は `v0.13.0-152-gf54b7b937` のまま `ready`。MCU 3 台の接続も維持。
- Mainsail の実体は静的ファイルの入れ替えのみ。`curl -o /dev/null -w "%{http_code}" http://<IP>/`
  が `200` を返せば配信できている。**ブラウザ側は強制リロード（Ctrl+F5）が必要**な場合がある。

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

#### 実施記録: 2026-07-31 — 完了

**手作業の pip install は不要だった。** `moonraker.conf` の
`[update_manager KlipperScreen]` に

```ini
virtualenv: ~/.KlipperScreen-env
requirements: scripts/KlipperScreen-requirements.txt
managed_services: KlipperScreen
```

が設定されているため、**Moonraker が更新の一環で venv に pip install し、
サービスを停止・再起動するところまで面倒を見る**。

```bash
curl -sX POST "http://<PRINTER_IP>:7125/machine/update/client?name=KlipperScreen"
```

| コンポーネント | 更新前 → 更新後 | 所要 |
| --- | --- | --- |
| KlipperScreen | v0.4.4-33 → v0.4.7-149 | 73 秒 |

- **ソースビルドは発生しなかった。** 7/30 に PyGObject のビルドで 2 分かかったのは
  当時の requirements のピンに wheel が無かったためで、更新後の版では wheel で入った。
- 更新中は 5 インチ画面が一度落ちて復帰する。**想定内。**
- クラッシュループしていないことは **`KlipperScreen.log` の更新時刻が現在時刻に
  追随しているか**で判定できる。C-2 のケースではここが 1 年以上前で凍結していた。

> **venv が壊れた場合の復旧も SSH なしでできる。**
> `curl -sX POST ".../machine/update/recover?name=KlipperScreen&hard=false"`
> で install スクリプトと requirements を再実行できる。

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

SSH を使わず Windows 側からまとめて確認できる（`localhost` を機体 IP に置換）。

```bash
curl -s "http://<PRINTER_IP>:7125/printer/objects/list"
```

- [ ] `curl -s localhost:7125/printer/info` が `"state": "ready"`
- [ ] `grep Loaded ~/printer_data/logs/klippy.log|tail -3` で 3 MCU が接続
      （`objects/list` に `mcu` / `mcu EBBCan` / `mcu scanner` が並ぶことでも確認できる）
- [ ] 5 インチ画面に KlipperScreen が表示されている
- [ ] `systemctl show KlipperScreen -p NRestarts` が増え続けていない
- [ ] ブラウザで Mainsail が開く

いずれかが崩れたら、**次のフェーズへ進まずその場で切り分ける。**
