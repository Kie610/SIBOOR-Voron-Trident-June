# 03. 初回起動とネットワーク設定

## 3-1. BOOT パーティションの 2 つの設定ファイル

microSD に書き込むと、Windows から **FAT32 の `BOOT` パーティション**が見えます。
ここにある 2 つのファイルが「WiFi」「画面」を決めます。

| ファイル | 何を決めるか |
| --- | --- |
| `system.cfg` | WiFi SSID/パスワード、hostname、**KlipperScreen の画面種別・回転** |
| `armbianEnv.txt` | **カーネルの Device Tree Overlay**（HDMI / DSI / SPI 画面、MCP2515 等） |

> eMMC に直接焼いた場合、これらは PC から編集できません。
> SSH でログインして `/boot/` 配下を直接編集します（後述 3-4）。

## 3-2. `system.cfg`（WiFi・hostname・KlipperScreen）

VSCode / Notepad++ で開き、該当行のコメント（`#`）を外して編集します。

```ini
# hostname
hostname="BTT-CB2"

# wifi
WIFI_SSID="あなたのSSID"
WIFI_PASSWD="あなたのパスワード"

# KlipperScreen
ks_src="HDMI-1"
ks_angle="normal"
```

ポイント:

- SSID にスペースが含まれていてもエスケープ不要。`WIFI_SSID="My Home WiFi"` でよい
- `ks_src` は **KlipperScreen が使うディスプレイ出力名**。
  本キットは **BTT HDMI5 Touch Screen（HDMI 接続）** なので **HDMI 系**を指定する
- `ks_angle` は KlipperScreen 側のタッチ/表示回転（`normal` / `left` / `right` / `inverted`）

> `ks_src` の正確な文字列は OS 世代で異なることがあります（`HDMI-1` / `HDMI-A-1` など）。
> 実機で確認する場合は SSH で:
> ```bash
> ls /sys/class/drm/
> ```
> `card0-HDMI-A-1` のように出るので、そのコネクタ名に合わせます。
> **SIBOOR イメージは HDMI5 前提で出荷設定済みのはずなので、まずは触らない**のが無難です。

### 実機で確認した `ks_src` の実態（2026-07-31）

**稼働中の対象機では `ks_src` と `ks_angle` は両方ともコメントアウトされたまま**だった。

```ini
## ks_src: "HDMI-1", "DSI-1", "TFT35"
#ks_src="HDMI-1"
#ks_angle="normal"
```

この状態で **KlipperScreen は 5 インチ画面に正常に表示されている**。
つまり SIBOOR イメージでは**既定値で HDMI5 に出る**ようになっており、
`ks_src` を明示的に設定する必要はない。

**画面が出ないときに真っ先に `ks_src` を疑うのは誤り。** コメントアウトが正常な状態である。
実際の原因は KlipperScreen 自体の起動失敗であることが多い
（[tr_armbian_console.md](../02_knowledge/tr_armbian_console.md) の原因 C / C-2）。

## 3-3. `armbianEnv.txt`（画面の Device Tree Overlay）

```ini
overlays=hdmi
```

| 値 | 対応画面 |
| --- | --- |
| `hdmi` | **HDMI 画面（BTT HDMI5 / HDMI7）← 本キットはこれ** |
| `dsi` | DSI 画面（BTT PI TFT43 等） |
| `tft_35` | SPI 画面（TFT35 SPI）。`tft35_spi_rotate` で回転指定 |
| `mcp2515` | SPI-CAN モジュール（本キットでは不要） |

注意:

- **overlays 行は 1 行しか有効になりません。** 複数指定したいときは
  `overlays=dsi mcp2515 i2c1` のように**スペース区切りで 1 行に**書く
- **画面は同時に 1 種類しか使えません**
- HDMI5 は 800x480 なので、解像度が自動認識されない場合は
  `extraargs=video=HDMI-A-1:800x480-24@60` を追記する手がある（症状が出たときのみ）

## 3-4. eMMC 起動時の設定変更（PC から編集できない場合）

SSH でログインしてから直接編集します。

```bash
sudo nano /boot/armbianEnv.txt
sudo nano /boot/system.cfg
sudo reboot
```

WiFi だけなら CLI ツールでも設定できます（Armbian ベース）:

```bash
sudo nmtui
```

## 3-5. IP アドレスの特定

いずれかの方法で:

1. **5" 画面の KlipperScreen** に IP が表示される（正常起動していれば最速）
2. **ルータの管理画面**で DHCP クライアント一覧を見る → hostname `BTT-CB2` を探す
3. **MobaXterm の Tools → Network scanner** でサブネットをスキャン
4. https://angryip.org/ (Angry IP Scanner) でホスト名順に並べ替えて探す

> **有線 LAN はプラグアンドプレイ**で追加設定不要です。WiFi でつまずいたら
> 一度 LAN ケーブルを挿して切り分けるのが早いです。

## 3-6. SSH ログイン

| 役割 | ユーザ | パスワード |
| --- | --- | --- |
| 一般ユーザ | `biqu` | `biqu` |
| 管理者 | `root` | `root` |

```bash
ssh biqu@192.168.x.x
```

MobaXterm なら `Session` → `SSH` → Remote host に IP → OK。
初回は鍵の警告が出るので Accept。パスワード入力時は画面に何も表示されません（正常）。

> `minimal` イメージには `biqu` ユーザが存在せず **`root` のみ**です。
> `biqu` でログインできない場合、焼いたのが minimal イメージである可能性が高いです。

## 3-7. Mainsail への接続

ブラウザで `http://<IP>` を開きます。
**この時点では `printer.cfg` が未設定なのでエラーが出ますが正常です。**

## 3-8. （任意）apt リポジトリの有効化

BTT イメージは `/etc/apt/sources.list` の deb 行がコメントアウトされていることがあり、
`apt install` が「Unable to locate package」で失敗します。

```bash
sudo nano /etc/apt/sources.list   # deb 行の先頭 # を外す
sudo apt update && sudo apt full-upgrade
sudo apt install -y can-utils usbutils nano htop
```

`can-utils` は CAN のトラブルシュートで役立つので入れておくと便利です。

---

次へ → [04_printer_cfg_and_can.md](04_printer_cfg_and_can.md)
