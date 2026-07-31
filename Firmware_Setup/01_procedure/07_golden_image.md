# 07. 自分用イメージの作成と 2 台目への複製

稼働中の CB2 の eMMC をまるごとイメージ化し、**秘匿情報を除去したうえで**
同じ構成の 2 台目を立ち上げるための手順。

> **検証状態（2026-07-31）**
>
> | 範囲 | 状態 |
> | --- | --- |
> | 手順 A〜E（複製・サニタイズ・検証・イメージ化） | **実機で実施済み。以下は実測値** |
> | 手順 F（2 台目への書き込み） | **未実施** |
> | 手順 G（2 台目の個体設定） | **未実施**（04〜06 章の手順を流用する想定） |
> | SD クローンからの起動 | **未実施**（クローンは作ったが起動確認はしていない） |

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

---

## 前提条件

| 項目 | 条件 | 実機での値 |
| --- | --- | --- |
| microSD | **eMMC 容量より大きいもの** | 64GB（57.6G 認識） |
| 2 台目のボード | 同じ BTT CB2 | — |
| PC の空き容量 | 5GB 程度 | 圧縮後 2.5GB |
| 所要時間 | **合計 2〜3 時間** | 複製 16 分 + サニタイズ 10 分 + zerofree 6 分 + イメージ化 20 分 + 転送 9 分 + 検証 10 分 |

DTB が `rk3566-bigtreetech-pi2.dtb` に固定されているため、**CB1 や Raspberry Pi では起動しない**。

**イメージに MCU ファームウェアは含まれない。** M8P と EBB のフラッシュ上にあるため、
2 台目でも別途書き込みが必要（[04 章](04_printer_cfg_and_can.md) の 4-6 / 4-7）。
**必ずイメージ内のホスト Klipper と同一コミットから焼くこと。**

---

## 全体の流れ

```
[A] eMMC → SD へ複製          … 稼働中の eMMC は読むだけ
[B] SD の UUID を振り直す      … これを省くと起動先が不定になる
[C] SD 側をサニタイズ          … eMMC から起動したまま /mnt/sd を編集
[D] 3 段階で検証               … ここを省くと「消したつもり」で終わる
[E] zerofree → dd | gzip       … 未使用領域を消してからイメージ化
[F] 2 台目へ書き込み
[G] 2 台目の個体設定
```

**SD から起動し直す必要はない。** eMMC から起動したまま SD をマウントして作業できる。
当初「クローン側で起動してサニタイズ」と想定していたが、その必要はなかった。

---

## 手順 A: eMMC → SD へ複製

### A-1. デバイスを特定する

```bash
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,MODEL
```

```bash
df -h /
```

実機の出力:

```
mmcblk1      29.1G disk              ← eMMC（コピー元）
└─mmcblk1p1  28.8G part /
mmcblk0      57.6G disk              ← SD（コピー先）
└─mmcblk0p1  57.6G part
```

**番号は世代で入れ替わる。サイズと `/` のマウント状態で判断すること。**

### A-2. サービスを止める

書き込み中のファイルを減らす。

```bash
sudo systemctl stop klipper moonraker KlipperScreen crowsnest && sync
```

### A-3. 複製する

```bash
sudo dd if=/dev/mmcblk1 of=/dev/mmcblk0 bs=4M status=progress conv=fsync
```

> **`if=` と `of=` を取り違えると eMMC が破壊され、復旧できない。**
> 実行前に指差し確認する。SD の既存内容はすべて消える。

実測: 31,272,730,624 バイトを **16 分 24 秒 / 平均 31.8 MB/s**。

### A-4. ファイルシステムを検査する

**稼働中のファイルシステムを読んだので不整合が生じている。必ず実行する。**

```bash
sudo e2fsck -f -y /dev/mmcblk0p1
```

実機では次が検出・修正された。**いずれも軽微で、構造の破損ではない。**

```
/dev/mmcblk0p1: recovering journal
Free blocks count wrong (5910162, counted=5892011).  Fix? yes
Free inodes count wrong (1773496, counted=1773483).  Fix? yes
```

---

## 手順 B: SD の UUID を振り直す

**これを省くと、eMMC と SD が同じファイルシステム UUID を持つ。**
`/boot/armbianEnv.txt` は `rootdev=UUID=` で起動ルートを指定するため、
**同じ UUID のデバイスが 2 つ存在すると、どちらが選ばれるか予測できない。**

```bash
sudo tune2fs -U random /dev/mmcblk0p1
```

```bash
sudo blkid /dev/mmcblk0p1 /dev/mmcblk1p1
```

新しい UUID を控えて、**SD 側の** `armbianEnv.txt` に反映する。

```bash
sudo mkdir -p /mnt/sd && sudo mount /dev/mmcblk0p1 /mnt/sd
```

```bash
sudo sed -i 's|^rootdev=.*|rootdev=UUID=<新しいUUID>|' /mnt/sd/boot/armbianEnv.txt
```

```bash
grep rootdev /mnt/sd/boot/armbianEnv.txt
```

> **PARTUUID は `dd` で複製したため同一のまま**（実機では両方 `b04b4db4-01`）。
> `armbianEnv.txt` が `UUID=` を使う限り実害はないが、`PARTUUID=` 方式に
> 変更する場合は別途対処が要る。

---

## 手順 C: サニタイズ

SD をマウントしたまま、eMMC 側から SD 内のファイルを直接操作する。

**すべてのパスが `/mnt/sd/` で始まることを保証すること。** スクリプト化して、
冒頭に次の 3 つの安全確認を入れるのが確実。

1. `/mnt/sd` がマウントポイントであること（`mountpoint -q`）
2. `/mnt/sd/etc/armbian-release` が存在すること
3. `/mnt/sd` と `/` が**別のファイルシステム**であること（`stat -c %d` で比較）

### C-1. 削除対象（実機で確認した完全版）

| 対象 | 理由 |
| --- | --- |
| `/boot/system.cfg` の `WIFI_SSID` / `WIFI_PASSWD` | **平文の WiFi パスワード** |
| `/etc/NetworkManager/system-connections/*` | WiFi プロファイル（PSK を含む） |
| **`/var/lib/NetworkManager/*.lease`** | **DHCP リース。IP が残る** |
| **`/var/lib/NetworkManager/seen-bssids`** | **接続履歴のある AP の MAC 一覧** |
| `/etc/ssh/ssh_host_*` | SSH ホスト鍵 |
| `~/.ssh/authorized_keys`、`known_hosts` | 登録済み公開鍵・接続先履歴 |
| `/etc/machine-id`、`/var/lib/dbus/machine-id` | 複製すると DHCP 識別が衝突 |
| `~/printer_data/database/` | Moonraker DB |
| `~/printer_data/logs/`、`gcodes/`、`backup/` | ログ・印刷データ |
| **`/var/log/` と `/var/log.hdd/`** | **後述。両方消す必要がある** |
| **`/usr/share/nginx/off`** | **nginx のエラーログ。`error_log off;` の書き損じで生成される** |
| `printer.cfg` の `canbus_uuid` | 基板ごとに固有 |
| `printer.cfg` の `#*#` ブロック | `SAVE_CONFIG` の較正結果 |
| **`~/printer_data/config/printer-*.cfg`** | **Klipper が `SAVE_CONFIG` のたびに作る自動バックアップ。UUID と較正データを含む** |
| `~/.bash_history` | 操作履歴 |

> ### 落とし穴 1: `/var/log` を消しても意味がない
>
> **Armbian は `/var/log` を zram（メモリ）上に置き、実体を `/var/log.hdd` に保存する。**
> イメージに焼かれるのは後者。実機では `/var/log` を空にした後も
> **`/var/log.hdd` に 127 ファイルが残っており、そこに SSID が入っていた。**

> ### 落とし穴 2: `printer.cfg` 本体だけでは足りない
>
> Klipper は `SAVE_CONFIG` のたびに `printer-YYYYMMDD_HHMMSS.cfg` を残す。
> 実機では較正で 4 回保存したため 4 世代あり、**すべてに CAN UUID と
> 較正データがそのまま入っていた。**

> ### 落とし穴 3: 手順書のために作ったコピーを消し忘れる
>
> 実機では `/boot/system.cfg` を回収するため `~/printer_data/config/` に
> コピーしていた。**これが消されておらず、そのままクローンに入った。**
> Mainsail の設定画面から LAN 内の誰でも読める場所である。

### C-2. `printer.cfg` の処理

```bash
sed -i -E 's/^(canbus_uuid:).*/\1/' /mnt/sd/home/biqu/printer_data/config/printer.cfg
```

```bash
sed -i '/^#\*#/,$d' /mnt/sd/home/biqu/printer_data/config/printer.cfg
```

```bash
rm -f /mnt/sd/home/biqu/printer_data/config/printer-*.cfg
```

---

## 手順 D: 検証（3 段階。どれも省けない）

**「消したつもり」が最も危険。** 実機ではこの 3 段階すべてで新しい残存が見つかった。

### D-1. 生きているファイルの検索（バイナリを含める）

```bash
grep -r -a -F -f パターンファイル -l /mnt/sd
```

> **`-a` を付けること。** `grep -rIl` は**バイナリファイルを飛ばす**ため、
> 検出漏れが起きる。実機では最初この誤りで「クリーン」と誤判定した。
>
> **検索語は 1 つのパターンファイルにまとめて 1 回で走査する。**
> 語ごとに `grep` を回すと 29GB を何度も読むことになり、
> 実機では 6 語で 20 分以上 → 1 回走査に変えて **2 分 18 秒**になった。

検索すべき語:

- WiFi の SSID
- CAN UUID（3 台分すべて）
- 実機の IP アドレス（有線・無線とも）

実機ではこの段階で **DHCP リース 2 件と nginx エラーログ**が見つかった。

### D-2. 未使用領域の消去

**削除しただけではディスク上のデータは消えない。**

```bash
sudo apt install zerofree
```

```bash
sudo umount /mnt/sd
sudo e2fsck -f -y /dev/mmcblk0p1
sudo zerofree -v /dev/mmcblk0p1
```

> **`dd if=/dev/zero of=/mnt/sd/zero.fill` によるゼロ埋めでは不十分。**
> ファイルを作って埋める方式では予約ブロックやジャーナル周辺に届かない。
> 実機では `dd` でゼロ埋めした後でも、イメージから SSID が 16 件検出された。
> `zerofree` を追加実行したところ **1 件まで減った。**

実測: 約 593 万ブロック（約 23GB）を **6 分 16 秒**でゼロ化。

### D-3. イメージ自体の走査（PC 側）

**ここまでやって初めて確認したと言える。** 展開せずにストリームで走査する。

```python
import gzip
pats = [b'SSID', b'UUID1', b'UUID2', b'UUID3', b'192.168.x.x']
hits = {k: 0 for k in pats}
tail = b''
with gzip.open('image.img.gz', 'rb') as f:
    while (b := f.read(16 << 20)):
        buf = tail + b
        for k in pats:
            hits[k] += buf.count(k)
        tail = buf[-64:]   # チャンク境界をまたぐ一致を拾う
```

**WiFi パスワードそのものも検索対象に入れること。** SSID だけでは不十分。

### D-4. 実機での最終結果

| 検索語 | 結果 |
| --- | --- |
| WiFi パスワード | **0 件** |
| CAN UUID 3 種 | **0 件** |
| 有線 IP | **0 件** |
| 無線 IP | 1 件 → `/usr/share/doc/netplan/examples/` のサンプル。**上流ファイルで無害** |
| SSID | 1 件 → **ディレクトリエントリの残骸** |

> ### 落とし穴 4: `zerofree` でもディレクトリエントリは消えない
>
> `system-connections` ディレクトリ内のファイルを削除しても、
> **ディレクトリブロックに古いファイル名（＝SSID 名）が残る。**
> ディレクトリ自体は使用中のブロックなので `zerofree` の対象外。
> **中身（パスワード）は消えているので、自分用なら実害はない。**
>
> 他人へ配布するなら、ディレクトリごと作り直してから `zerofree` を再実行する。
>
> ```bash
> sudo rm -rf /mnt/sd/etc/NetworkManager/system-connections
> sudo mkdir -p /mnt/sd/etc/NetworkManager/system-connections
> ```

---

## 手順 E: イメージ化

`zerofree` 済みなら空き領域はゼロなので、gzip がよく効く。

```bash
sudo dd if=/dev/mmcblk0 bs=4M count=7500 status=none | gzip -1 > out.img.gz
```

`count=7500`（4M × 7500 = 30GB）で **eMMC 由来の領域だけ**を読み、
SD の未使用部分（57.6G のうち残り）を除外する。

実測: **20 分 18 秒**で 30GB → **2.5GB**（圧縮率 8%）。

### PC への転送

Moonraker のファイル API が使えるが、**`gcodes` ディレクトリは G-code 拡張子しか
一覧・配信しない。** 拡張子を `.gcode` に変えれば取得できる。

```bash
mv ~/printer_data/gcodes/out.img.gz ~/printer_data/gcodes/img.gcode
```

```bash
curl "http://<PRINTER_IP>:7125/server/files/gcodes/img.gcode" -o image.img.gz
```

実測: 2.5GB を **8〜9 分**（無線 5 MB/s）。転送後は SHA-256 を控えておく。

### 転送経路の実測値（参考）

| 経路 | 平均 | 範囲 |
| --- | --- | --- |
| eth0（`wlan0` を down して測定、n=8） | 32 MB/s | 24〜39 MB/s |
| wlan0（n=3） | 30 MB/s | 24〜36 MB/s |

**差は約 7% で有意といえない。** どちらも CB2 側の処理能力が上限を決めている。
有線を選ぶ理由は速度ではなく、**長時間の転送中に切断されない安定性**。

> **有線側の IP を指定しただけでは有線を通る保証がない。** Linux の既定では
> 応答パケットはルーティングテーブルの既定経路から出る。確実に有線で流すには
> `sudo nmcli radio wifi off` などで無線を落とす。

### 書き出し先を SD / USB にする案

`dd` の出力を CB2 に挿した別の SD や USB へ直接落とすこともできるが、**利点は乏しい。**

- ボトルネックは `gzip`（RK3566 の単コアで 20〜40 MB/s）なので**速くならない**
- CB2 の USB は 2.0（実効 30 MB/s 程度）
- 書き出し後に結局 PC へ移す手間が残る

---

## 手順 F: 2 台目へ書き込む（未検証）

[02 章](02_flash_image.md) の方式をそのまま使う。イメージが `.img.gz` である点だけ異なる。

- **方法 A（microSD 経由）**: 解凍して microSD へ書き、SD から起動 → `nand-sata-install` で eMMC へ
- **方法 B-1（RKDevTool）**: 解凍した `.img` を直接 eMMC へ書き込む

サニタイズ済みの SD クローンがそのまま残っているなら、**それを 2 台目に挿して
起動し、`nand-sata-install` で eMMC へ移す**のが最短。

---

## 手順 G: 2 台目の個体設定（未検証）

**ここを飛ばすと 2 台とも正常に動かない。**

### G-1. ネットワークとホスト名

`/boot/system.cfg` を編集（[03 章](03_first_boot_network.md)）。

```ini
hostname="Trident-June-2"
WIFI_SSID="あなたのSSID"
WIFI_PASSWD="あなたのパスワード"
```

**ホスト名は必ず 1 台目と変える。** 同一 LAN に同名が 2 台いると mDNS が衝突する。

### G-2. machine-id と SSH ホスト鍵の再生成

初回起動で自動生成されるが、されていなければ明示的に実行する。

```bash
sudo systemd-machine-id-setup
sudo dpkg-reconfigure openssh-server
```

### G-3. CAN UUID の取得

**2 台目の基板は別個体なので UUID は必ず異なる。**
[04 章](04_printer_cfg_and_can.md) の 3 ステップを実施する。
**ケーブルの抜き差しは毎回電源を落としてから。**

### G-4. MCU ファームウェアの書き込み

イメージ内のホスト Klipper と**同一コミット**から焼く。

```bash
cd ~/klipper && git describe --tags --always
```

バージョンがずれると `PWM pin max duration too large` から始まる症状連鎖に入る
（[tr_misc.md](../02_knowledge/tr_misc.md)）。

### G-5. 較正

[05 章](05_cartographer.md) と [06 章](06_calibration.md) を実施する。
Cartographer のモデル係数・ベッドメッシュ・PID・Input Shaper は**すべて個体固有**で、
1 台目の値を流用してはいけない。

---

## チェックリスト

### イメージ作成時

- [ ] `e2fsck` を実行した（ジャーナル回復が走るのが正常）
- [ ] `tune2fs -U random` で UUID を振り直し、`armbianEnv.txt` に反映した
- [ ] `/var/log` **と** `/var/log.hdd` の両方を消した
- [ ] `printer-*.cfg` の自動バックアップを消した
- [ ] DHCP リースと `seen-bssids` を消した
- [ ] `grep -r -a`（`-I` なし）で生きているファイルを検索した
- [ ] `zerofree` を実行した
- [ ] **イメージ自体を PC 側で走査し、WiFi パスワードを含めて検出ゼロを確認した**
- [ ] イメージをリポジトリの外に保存し、SHA-256 を控えた

### 2 台目の立ち上げ後

- [ ] ホスト名が 1 台目と異なる
- [ ] `curl -s localhost:7125/printer/info` が `ready`
- [ ] MCU 3 台が接続（`mcu` / `mcu EBBCan` / `mcu scanner`）
- [ ] 5 インチ画面に KlipperScreen が表示される
- [ ] Cartographer 較正を実施した

---

## 参考

- [BTT CB2 Wiki — Flashing the System](https://bttwiki.com/CB2.html)
- [02 章 — CB2 へのイメージ書き込み](02_flash_image.md)
- [04 章 — printer.cfg 適用と CAN UUID 取得](04_printer_cfg_and_can.md)
- [06 章 — 初期キャリブレーション](06_calibration.md)
