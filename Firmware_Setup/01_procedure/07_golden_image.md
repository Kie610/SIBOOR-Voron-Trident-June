# 07. 自分用イメージの作成と 2 台目への複製

稼働中の CB2 の eMMC をまるごとイメージ化し、**同じ構成の 2 台目を立ち上げる**ための手順。
バックアップ（復旧用）と、複製（2 台目用）を兼ねる。

> **検証状態: 未実施。** 本章は一次情報と実機で確認済みの構成情報から組み立てた
> **机上の手順**であり、実機で通したことはない。実施したら結果をこのファイルに追記すること。
> 実機で確認済みなのは「対象機の構成」と「サニタイズ対象ファイルの実在」までである。

---

## この方法が有効な理由

SIBOOR の `CB2-1017.img` 自体がこの方法で作られている。**動いている構成を丸ごと固定できる**のが
最大の利点で、コンポーネントを個別に入れ直す方式で必ず起きる「片側だけ新しくして壊れる」事故
（[tr_misc.md](../02_knowledge/tr_misc.md) の症状連鎖）を原理的に回避できる。

## イメージの保管場所

**リポジトリの中に置かないこと。** 本リポジトリは GitHub 上で公開設定であり、
数 GB のバイナリを含めると履歴からの除去も困難になる。

```
D:\GitHub_WorkSpace\_backup_Trident-June\images\
```

リポジトリの外（親フォルダ側）に置く。`AGENTS.md` の `## Secrets` も参照。

---

## 全体の流れ

```
[1 台目]  サニタイズ → 空き領域ゼロ埋め → 電源断
              ↓
        SD から起動して eMMC を dd → PC 上に .img.gz
              ↓
[2 台目]  .img.gz を eMMC へ書き込み → 起動
              ↓
        個体設定（WiFi・ホスト名・CAN UUID・較正）
```

**イメージに含まれないもの: MCU ファームウェア。**
M8P と EBB のフラッシュ上にあるため、2 台目でも別途書き込みが必要
（[04 章](04_printer_cfg_and_can.md) の 4-6 / 4-7）。
**必ずイメージ内のホスト Klipper と同一コミットから焼く**こと。

---

## 前提条件

| 項目 | 条件 |
| --- | --- |
| 2 台目のボード | **同じ BTT CB2** であること |
| eMMC 容量 | 1 台目と同じか大きいこと |
| 必要なもの | 32GB 以上の microSD 1 枚、PC の空き容量 40GB 程度 |

DTB が `rk3566-bigtreetech-pi2.dtb` に固定されているため、**CB1 や Raspberry Pi では起動しない**。
これは実機の `/boot/armbianEnv.txt` で確認済み。

---

## 手順 A: サニタイズ（1 台目で実施）

### A-0. どこで実施するかを選ぶ

| 方式 | 内容 | 評価 |
| --- | --- | --- |
| **方式 1（推奨）** | 先に eMMC を SD へ複製し、**SD から起動してサニタイズ**、その SD をイメージ化 | 1 台目の稼働環境に一切触れない。**安全** |
| 方式 2 | 1 台目で直接サニタイズ → イメージ化 → 1 台目を元に戻す | 速いが、戻し作業が必要。設定バックアップが手元にあることが前提 |

**方式 2 を選ぶ場合**、事前に `~/printer_data/config/` の控えを取ること
（Moonraker 経由で PC から取得できる。`06` 章の共通チェック参照）。

### A-1. 削除・初期化する対象

以下はすべて**機体固有、または秘匿情報**である。

| 対象 | 理由 |
| --- | --- |
| `/boot/system.cfg` の `WIFI_SSID` / `WIFI_PASSWD` | **平文の WiFi パスワード** |
| `/etc/NetworkManager/system-connections/*` | WiFi プロファイル（PSK を含む） |
| `/etc/ssh/ssh_host_*` | SSH ホスト鍵。複製すると接続元に警告が出る |
| `~/.ssh/authorized_keys` | 登録済み公開鍵 |
| `/etc/machine-id`、`/var/lib/dbus/machine-id` | 複製すると DHCP のリース識別が衝突する |
| `~/printer_data/database/` | Moonraker DB（履歴・ジョブ・認証情報） |
| `~/printer_data/logs/*` | ログ。IP やユーザー名が残る |
| `~/printer_data/gcodes/*` | 印刷データ |
| `~/moonraker-obico/` の設定 | **Obico の認証トークン**が入る |
| `printer.cfg` の `canbus_uuid` | **基板ごとに固有。2 台目では必ず別の値** |
| `printer.cfg` 末尾の `#*#` ブロック | `SAVE_CONFIG` の較正結果。個体固有 |
| `~/.bash_history` | 操作履歴 |

### A-2. コマンド

サービスを止めてから実施する。

```bash
sudo systemctl stop klipper moonraker KlipperScreen crowsnest moonraker-obico
```

秘匿情報の削除:

```bash
sudo rm -f /etc/ssh/ssh_host_*
rm -f ~/.ssh/authorized_keys ~/.bash_history
sudo rm -f /etc/NetworkManager/system-connections/*
sudo truncate -s 0 /etc/machine-id
sudo rm -f /var/lib/dbus/machine-id
```

機体固有データの削除:

```bash
rm -rf ~/printer_data/database/* ~/printer_data/gcodes/* ~/printer_data/logs/*
sudo rm -rf /var/log/journal/* /var/log/*.log
```

`/boot/system.cfg` の WiFi 欄を空にする:

```bash
sudo sed -i -E 's/^(WIFI_SSID=).*/\1""/; s/^(WIFI_PASSWD=).*/\1""/' /boot/system.cfg
```

`printer.cfg` の CAN UUID を空にし、較正結果を落とす:

```bash
sed -i -E 's/^(canbus_uuid:).*/\1/' ~/printer_data/config/printer.cfg
sed -i '/^#\*#/,$d' ~/printer_data/config/printer.cfg
```

> **注意**: `#*#` ブロックの削除は、そのブロックがファイル末尾にあることが前提。
> 現在の対象機は `#*#` が **0 行**（未較正）なので、この時点では何も起きない。

Obico を使っていない場合は、設定ごと消してよい。

```bash
rm -rf ~/moonraker-obico ~/printer_data/config/moonraker-obico.cfg
sudo systemctl disable moonraker-obico
```

### A-3. 空き領域をゼロ埋め

これをやらないと、**圧縮しても 32GB のままになる**。ゼロで埋めておけば gzip 後は数 GB に落ちる。

```bash
sudo dd if=/dev/zero of=/zero.fill bs=4M status=progress; sync; sudo rm -f /zero.fill; sync
```

`No space left on device` で終了するのが正常。

### A-4. 電源を落とす

```bash
sudo poweroff
```

**稼働中のファイルシステムを dd してはいけない。** 書き込み途中の状態が混ざり、
起動しないイメージになる。

---

## 手順 B: イメージの吸い出し

### B-1. SD から起動する

eMMC を止めた状態で起動する必要がある。[02 章](02_flash_image.md) と同じ要領で、
**CB2 基板上の SW1 を押しながら電源投入**する（eMMC の CLK が GND に落ち、SoC が eMMC を見なくなる）。
SD には任意の起動可能な Armbian / CB2 イメージを入れておく。

起動したら、eMMC がデータとして見えることを確認する。

```bash
lsblk
```

約 32GB のデバイス（`/dev/mmcblk1` など）が eMMC。**サイズで判断すること。**
デバイス番号は世代で入れ替わる。

### B-2. PC へ吸い出す

PC 側（Windows の Git Bash など）から実行する。

```bash
ssh biqu@<PRINTER_IP> "sudo dd if=/dev/mmcblk1 bs=4M status=none | gzip -1" > cb2-golden-2026-07-31.img.gz
```

**有線接続を推奨。** ただし理由は速度ではなく**安定性**である。

2026-07-31 の実測値（Moonraker 経由で 5.3MB を反復取得）:

| 経路 | 平均 | 範囲 |
| --- | --- | --- |
| eth0（`wlan0` を down して測定、n=8） | **32 MB/s**（269 Mbps） | 24〜39 MB/s |
| wlan0（n=3） | 30 MB/s | 24〜36 MB/s |

**差は約 7% で、実用上は有意といえない。** どちらもリンク速度ではなく
**CB2 側の処理能力**が上限を決めている。32GB を 32 MB/s で流すと転送だけで約 17 分だが、
実際は **CB2 の `gzip -1`（単コアで 20〜40 MB/s）が先に頭打ちになる**ため、
有線・無線で全体所要はほぼ変わらない。

有線を選ぶ理由は、**数十分の連続転送中に WiFi が切れるとやり直しになる**こと。

> **`.28` のような有線側 IP を指定しただけでは、有線を通る保証がない。**
> Linux の既定の挙動では、応答パケットはルーティングテーブルの既定経路から出る。
> 無線が既定経路のままだと、有線 IP に接続しても戻りは無線を通る。
> 確実に有線で測る/流すには `sudo nmcli radio wifi off` などで無線を落とす。

### 書き出し先を SD / USB にする案

`dd` の出力を CB2 に挿した SD や USB メモリへ直接落とすこともできるが、**利点は乏しい。**

- ボトルネックは `gzip` なので**速くならない**
- eMMC を dd するには SD から起動している必要があり、
  **その SD が書き出し先を兼ねる**ため OS + イメージが載る容量（実質 64GB 以上）が要る
- CB2 の USB は 2.0（実効 30 MB/s 程度）で、やはり変わらない
- 書き出し後に結局 PC へ移す手間が残る

**ネットワーク経由のほうが、追加メディア不要でファイルが直接 PC に落ちる分だけ簡単。**

> `dd` の入力デバイスを間違えると**復旧できない事故になる**。
> `lsblk` の出力を必ず目視で確認してから実行すること。

### B-3. 1 台目を元に戻す（方式 2 を選んだ場合のみ）

- `/boot/system.cfg` に WiFi を再設定
- `printer.cfg` をバックアップから復元（CAN UUID を含む）
- SSH ホスト鍵は初回起動時に自動再生成される。
  **PC 側で警告が出るので `known_hosts` の該当行を削除する**

---

## 手順 C: 2 台目へ書き込む

[02 章](02_flash_image.md) の方式をそのまま使う。イメージが `.img.gz` である点だけ異なる。

- **方法 A（microSD 経由）**: 解凍して microSD へ書き、SD から起動 → `nand-sata-install` で eMMC へ移す
- **方法 B-1（RKDevTool）**: 解凍した `.img` を直接 eMMC へ書き込む

解凍は 7-Zip で行う（32GB の空き容量が必要）。

---

## 手順 D: 2 台目の個体設定

**ここを飛ばすと 2 台とも正常に動かない。** 特に CAN UUID とホスト名。

### D-1. ネットワークとホスト名

`/boot/system.cfg` を編集する（[03 章](03_first_boot_network.md)）。

```ini
hostname="Trident-June-2"
WIFI_SSID="あなたのSSID"
WIFI_PASSWD="あなたのパスワード"
```

**ホスト名は必ず 1 台目と変える。** 同一 LAN に同名が 2 台いると mDNS が衝突する。

### D-2. machine-id と SSH ホスト鍵の再生成

初回起動で自動生成されるが、されていない場合は明示的に実行する。

```bash
sudo systemd-machine-id-setup
sudo dpkg-reconfigure openssh-server
```

### D-3. CAN UUID の取得

**2 台目の EBB SB2209 と Cartographer は別個体なので、UUID は必ず異なる。**
[04 章](04_printer_cfg_and_can.md) の 3 ステップをそのまま実施する。
**ケーブルの抜き差しは毎回電源を落としてから**行うこと。

### D-4. MCU ファームウェアの書き込み

2 台目の M8P と EBB は**未書き込み、または別バージョン**である。
イメージ内のホスト Klipper と**同一コミット**から焼く。

```bash
cd ~/klipper && git describe --tags --always
```

この値を確認してから [04 章](04_printer_cfg_and_can.md) の 4-6 / 4-7 を実施する。
バージョンがずれると `PWM pin max duration too large` から始まる症状連鎖に入る。

### D-5. 較正

[05 章](05_cartographer.md) と [06 章](06_calibration.md) を実施する。
Cartographer のモデル係数・ベッドメッシュ・PID・Input Shaper は**すべて個体固有**で、
1 台目の値を流用してはいけない。

---

## 確認チェックリスト

イメージ作成時:

- [ ] `/boot/system.cfg` に WiFi パスワードが残っていない
- [ ] `/etc/ssh/ssh_host_*` が存在しない
- [ ] `~/printer_data/database/` が空
- [ ] `printer.cfg` に `canbus_uuid` の値が残っていない
- [ ] 空き領域をゼロ埋めした
- [ ] **電源を落としてから** dd した
- [ ] イメージをリポジトリの外に保存した

2 台目の立ち上げ後:

- [ ] ホスト名が 1 台目と異なる
- [ ] `curl -s localhost:7125/printer/info` が `ready`
- [ ] MCU 3 台が接続（`mcu` / `mcu EBBCan` / `mcu scanner`）
- [ ] 5 インチ画面に KlipperScreen が表示される
- [ ] Cartographer の較正を実施した

---

## 参考

- [BTT CB2 Wiki — Flashing the System](https://bttwiki.com/CB2.html)
- [02 章 — CB2 へのイメージ書き込み](02_flash_image.md)
- [04 章 — printer.cfg 適用と CAN UUID 取得](04_printer_cfg_and_can.md)
