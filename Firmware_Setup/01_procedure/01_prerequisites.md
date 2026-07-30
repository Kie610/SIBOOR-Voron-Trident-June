# 01. 事前準備

## 1-1. 用意するもの

### ハードウェア

| 品目 | 備考 |
| --- | --- |
| microSD カード 16GB 以上 (Class10/A1 以上) | イメージ展開後は約 8GB 弱。**16GB 以上必須** |
| USB カードリーダー | |
| USB Type-C ケーブル（データ通信対応） | eMMC を RKDevTool で焼く場合のみ。**充電専用ケーブル不可** |
| LAN ケーブル | WiFi 設定なしで初回起動する場合に非常に有用（保険として推奨） |
| Windows PC | RKDevTool は Windows 専用 |
| 24V 電源が入った状態のプリンタ | RKDevTool 利用時は PC の USB 給電だけでは不足しがち。**外部 24V 給電推奨** |

### ソフトウェア

| ツール | 用途 | 入手先 |
| --- | --- | --- |
| 7-Zip | `.img.xz` の展開 | https://7-zip.org/ |
| balenaEtcher **または** Raspberry Pi Imager | microSD への書き込み | https://etcher.balena.io/ / https://www.raspberrypi.com/software/ |
| RKDevTool + DriverAssistant | eMMC への直接書き込み | `RKDevTool.zip`（SIBOOR Release V1.0 添付 / bigtreetech/CB2 リポジトリ） |
| MobaXterm または PuTTY | SSH | https://mobaxterm.mobatek.net/ |
| テキストエディタ (VSCode / Notepad++) | `system.cfg`, `armbianEnv.txt` 編集。**メモ帳は改行コードの都合で非推奨** | |

> Raspberry Pi Imager を使う場合、**「設定を書き込む（WiFi/SSH のカスタマイズ）」は使わないこと。**
> CB2 は Raspberry Pi ではないため、Imager のカスタマイズ設定は反映されず、
> かえって起動不良の原因になります。WiFi は後述の `system.cfg` で設定します。

## 1-2. イメージの入手

### SIBOOR イメージ（推奨）

フォーク元リポジトリの Release から取得します。

- Release ページ: https://github.com/Lzhikai/SIBOOR-Voron-Trident-June/releases
- 対象: **V1.0.2 / tag `2024-1017`** の `CB2-1017.img.xz`（約 1.42 GB）

同 Release 群には以下も添付されています（必要に応じて）。

| ファイル | 所属 Release | 用途 |
| --- | --- | --- |
| `CB2-1017.img.xz` | V1.0.2 | CB2 用 OS イメージ（最新） |
| `CB2-0828.img.xz` | V1.0.1 | 旧イメージ |
| `CB2-0625.img.xz` | V1.0 | 旧イメージ |
| `M8P-firmware.bin` | V1.0 | MANTA M8P 用 Klipper ファーム（SD カード書き込み用） |
| `RP2040-firmware.bin` | V1.0 | EBB SB2209 (RP2040) 用 Klipper ファーム |
| `RKDevTool.zip` | V1.0 | eMMC 書き込みツール（Windows） |

> **注意**: `M8P-firmware.bin` / `RP2040-firmware.bin` は 2024/08 時点のビルドです。
> イメージ側の Klipper が 2024/10 版なので、**バージョン不一致になる可能性があります。**
> 基本は「イメージ内の Klipper で `make` して焼く」のが安全です（04 章参照）。

### BTT 公式イメージ（代替）

- https://github.com/bigtreetech/CB2/releases
- `CB2_Debian13_Klipper_kernel6.1_*.img.xz` … Klipper 一式入り
- `CB2_Debian13_minimal_kernel6.1_*.img.xz` … 最小構成（root のみ。**KlipperScreen なし**）

> **`minimal` を焼くと、起動時に Armbian の初期セットアップ画面（root パスワード設定・
> ユーザ作成）がコンソールに出ます。** これが「Armbian の画面が出た」現象の典型例のひとつです。

## 1-3. `.xz` の展開

RKDevTool は **`.xz` を直接扱えません**。必ず `.img` に展開してから使います。
（balenaEtcher / Raspberry Pi Imager は `.xz` のまま読めます）

PowerShell (7-Zip 導入済み):

```powershell
& "C:\Program Files\7-Zip\7z.exe" x "$HOME\Downloads\CB2-1017.img.xz" -o"$HOME\Downloads\"
```

展開後 `CB2-1017.img`（数 GB）ができます。ディスク空き容量に注意。

### チェックサム

SIBOOR の Release には `.sha256` が添付されていません（BTT 公式にはあります）。
ダウンロードサイズが約 1.42 GB であることと、7-Zip の展開がエラーなく完了することで
代用してください。展開中に CRC エラーが出る場合はダウンロードし直します。

## 1-4. 事前のハードウェア確認（通電前）

イメージを焼く前に、SIBOOR 公式が強く警告している配線チェックを済ませておきます。
ここを飛ばすと**不可逆的な破損**につながります。

- [ ] 110/220V 配線部
- [ ] 5V/24V 配線部
- [ ] ジャンパがすべて正しい位置に刺さっているか
- [ ] ドライバが正しいスロットに正しい向きで確実に挿さっているか
- [ ] ヒートベッドの電圧（110V/220V）がコンセントと合っているか
- [ ] Z0/Z1/Z2 の電圧ジャンパが **VIN** 側になっているか（2024/8/16 以降の指定）

想定される事故:

| 事象 | 結果 |
| --- | --- |
| 110/220V ショート | ブレーカーが落ちる |
| 24V ショート | 起動しない・電源が保護動作に入る |
| メインボード 5V ショート | **メインボードの MCU が破損** |
| ツールヘッドボード 5V ショート | **MCU・5V モジュール・Cartographer が破損** |

### CAN 終端抵抗（120Ω）の確認

CAN バスは両端に 120Ω が必要です。今回の構成では

- **M8P 側の 120R ジャンパ** … ON
- **EBB SB2209 側の 120R ジャンパ** … ON
- Cartographer V3 は EBB を経由してぶら下がる（中間ノード扱い）

電源を切った状態で CAN-H / CAN-L 間の抵抗を測ると **約 60Ω** になるのが正常です。

---

次へ → [02_flash_image.md](02_flash_image.md)
