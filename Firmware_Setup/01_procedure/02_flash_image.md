# 02. CB2 へのイメージ書き込み

> **この章が今回の不具合の震源地です。**
> CB2 は「microSD」と「内蔵 eMMC」の 2 つのブート元を持ち、
> **両方に OS が入っていると、意図しない方が起動します。**

## 大原則（BTT 公式の注意書き）

> - eMMC から起動するときは **microSD を挿さないこと**
> - microSD から起動するときは **eMMC のデータを消すこと**
> - 電源投入から約 10 秒でカーネル段階に入る。**青 LED 点灯 + 緑 LED 点滅**が正常動作のサイン
> - PCIe M.2 はホットプラグ非対応（SSD は事前に接続しておく）

---

## 方式A: microSD に焼く（まずはこれを推奨）

### A-1. 書き込み

1. balenaEtcher を起動
2. `Flash from file` → `CB2-1017.img.xz`（または展開済み `.img`）を選択
3. ターゲットに **microSD を選択**（ドライブ選択を絶対に間違えないこと）
4. `Flash!` → 完了まで待つ

Raspberry Pi Imager を使う場合:
`OS を選ぶ` → 一番下の **`カスタムイメージを使う`** → `.img.xz` を選択 →
ストレージに microSD → 書き込み。
**「設定をカスタマイズしますか？」は「いいえ / 設定を編集しない」を選ぶこと。**

### A-2. eMMC を消す（重要）

microSD 運用にするなら、**eMMC を空にしておかないと eMMC 側が優先起動します。**

方法1: **RKDevTool で消す**（PC 側から）
→ 後述の「B-1 の接続手順」で LOADER デバイスとして認識させ、
   `Advanced Function` → `EraseAll` → `Erasing sectors success` で完了。
   （そもそも `MASKROM` として認識される場合は eMMC が空なので消す必要なし）

方法2: **SD で起動してから消す**（SD 起動が成功する場合）

```bash
sudo mkfs /dev/mmcblk1
# y を入力して確定
```

方法3: **SW1 ボタン**（暫定的な回避）
CB2 基板上の SW1 を押し続けると eMMC の信号線が GND に落ち、SoC ↔ eMMC 間の通信が
遮断されます。**電源投入時に押しておくと eMMC を無視して SD から起動**できます。
恒久策ではないので、切り分け用途に留めてください。

### A-3. 起動

- microSD を CB2 のスロットに挿す
- ヒートシンクと WiFi アンテナの取り付けを忘れずに
- 電源 ON → 1〜2 分待つ

---

## 方式B: eMMC に焼く（最終的にはこちらが安定）

### B-1. RKDevTool（Windows）で直接書く

準備:
- `RKDevTool.zip` をダウンロードして展開
- **microSD は挿さない**
- **`.img` に展開済み**であること（`.xz` は不可）

手順:

1. MANTA M8P V2.0 基板上の **DIP スイッチ 4 (USBOTG) と 3 (RPIBOOT) を ON** にする
   （BOOT モードに入る）
2. Type-C ケーブルで PC に接続する
   - PC の USB 給電だけでは電流が不足しがちなので、**基板には外部 24V を給電しておくのが推奨**
3. ドライバをインストール
   - デバイスマネージャに「不明なデバイス」が出ていればドライバ未導入
   - 展開した RKDevTool フォルダ内の **DriverAssistant** を実行
   - 「①ドライバのアンインストール」→「②ドライバのインストール」の順で実行
   - 完了後、**Recovery ボタンを押しながら Type-C を挿し直す**
   - デバイスマネージャに **`Rockusb Device`** が現れれば成功
4. `RKDevTool.exe` を起動
   - 画面下部に **`LOADER`** または **`MASKROM`** デバイスとして認識される
   - 画面内のパラメータは基本デフォルトのまま。**`.img` の実際のパスだけ設定する**
5. **`Write by Address`（アドレス指定書き込み）にチェック**
6. `Run` をクリック
7. **`Download image OK`** が出れば成功
8. **DIP スイッチ 4 (USBOTG) と 3 (RPIBOOT) を OFF に戻す**
9. Type-C を抜いて電源を入れ直す

> **B-1 の弱点**: eMMC は PC からファイルシステムとして見えません。
> つまり **`system.cfg` を PC で編集して WiFi を設定することができません。**
> → 初回は **有線 LAN**、または USB-UART でシリアルコンソールに入る必要があります。
> LAN が用意できないなら方式 B-2 を使ってください。

### B-2. microSD 起動 → eMMC へ転送（ネットワーク設定が楽・推奨）

1. 方式A の手順で microSD に焼き、**`system.cfg` で WiFi を設定**してから起動
2. SSH でログイン（`biqu` / `biqu`）
3. eMMC へ転送:

```bash
sudo nand-sata-install
```

4. メニューで **`2 Boot From eMMC - system on eMMC`** を選び `OK`
5. `Yes` を選んで eMMC の消去 + 書き込みを開始
6. ファイルシステムは **`1 ext4`** を選んで `OK`
7. 書き込み完了まで待つ
8. 完了後に電源オフを聞かれるので **`Power off`** を選択
9. 電源を落とし、**microSD を抜いてから**電源を入れ直す
10. eMMC から起動すれば成功

> この方法だと WiFi 設定込みで eMMC にコピーされるため、
> 「eMMC に焼いたらネットワークに繋がらない」問題が起きません。

---

## 書き込み後の正常性チェック

| チェック | 期待値 |
| --- | --- |
| 電源投入 10 秒後の LED | 青 LED 点灯 + 緑 LED 点滅 |
| 1〜2 分後、ルータの DHCP クライアント一覧 | `BTT-CB2`（または `system.cfg` の hostname）が出る |
| 5" 画面 | **KlipperScreen の UI**（Armbian のログインプロンプトではない） |
| ブラウザで `http://<IP>` | Mainsail が開く（`printer.cfg` 未設定エラーは正常） |

**5" 画面に Armbian のコンソールやログインプロンプトが出た場合は、
ここで先に進まず [02_knowledge/tr_armbian_console.md](../02_knowledge/tr_armbian_console.md) を参照してください。**

---

次へ → [03_first_boot_network.md](03_first_boot_network.md)
