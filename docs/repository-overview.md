# リポジトリ構成と上流関係

最終更新: 2026-07-30

## 位置づけ

`Kie610/SIBOOR-Voron-Trident-June` は `Lzhikai/SIBOOR-Voron-Trident-June`（SIBOOR 公式配布）の
フォークです。**ビルドシステム・ソースコード・CI・自動テストを一切持たない資産リポジトリ**で、
3D プリンタキット「SIBOOR Voron Trident [JUNE]」の設定ファイルと図面・モデルを配布することが目的です。

上流は現在 git remote に登録されていません。差分を追う場合:

```bash
git remote add upstream https://github.com/Lzhikai/SIBOOR-Voron-Trident-June.git
git fetch upstream
git log --oneline main..upstream/main
```

## ディレクトリ構成

| パス | 内容 | 形式 |
| --- | --- | --- |
| `README.md` | 概要、配線図、BOM リンク、CNC AWD 部品図。上流の画像を絶対 URL で参照している | Markdown |
| `Configure/Printer.cfg/` | 機種別 Klipper 設定 8 種。各 798〜852 行 | `.cfg` |
| `Configure/OrcaSlicer/` | 300 / 350 モデル用スライサープロファイル | ディレクトリ + `.rar` |
| `Manual/` | 組立マニュアル。新 `1231`、旧 `0807` の 2 版 | PDF |
| `CAD/` | 300 モデルの CAD データ | `.rar` |
| `STL/` | 印刷パーツ。必須機能部品 / 非必須機能部品の 2 系統 | `.stl` |
| `MOD/` | 改造パーツ（12032 パーツファン、電装反転、Rapido UHF SB、FumePack） | `.rar` ほか |
| `Panel/` | AWD 300 / 350 の PC パネル図面 | `.dxf` |
| `Standard book/` | 押出材とパネルの規格資料 | ディレクトリ |
| `images/` | 配線図（V1.5 / 2024-12-31）、色合わせ、ABS 部品一覧など | `.jpg` |
| `Firmware_Setup/` | **本フォークで追加**。CB2 の OS 導入手順・ナレッジ・参考資料 | Markdown |
| `Thumbs.db` | Windows のサムネイルキャッシュ。実質的なゴミ | バイナリ |

## `Configure/Printer.cfg/` の 8 バリアント

命名規則は `{駆動方式}_{ベッドサイズ}_Model_{XYドライバ}.cfg`。

| 軸 | 値 |
| --- | --- |
| 駆動方式 | `AWD`（XY モータ 4 個）/ `2WD`（2 個） |
| ベッドサイズ | `300` / `350` |
| XY ドライバ | `TMC2240` / `TMC5160` |

共通の特徴:

- `[mcu]` と `[mcu EBBCan]` はいずれも `canbus_uuid` を使う（M8P も CAN ノード）
- `[scanner]` 形式（Cartographer **Survey Touch** 前提）。旧 `[cartographer]` ではない
- `[virtual_sdcard] path: /home/biqu/printer_data/gcodes` → ホストユーザは `biqu`
- Z 軸は TMC2209 ×3（Trident の 3 点レベリング）
- `[force_move] enable_force_move: true` が有効

## 上流 Release（このリポジトリの成果物ではない）

| Release | tag | 日付 | 主な添付物 |
| --- | --- | --- | --- |
| V1.0.2 | `2024-1017` | 2024-10-17 | `CB2-1017.img.xz` (1.42GB), AWD 350 モデルデータ |
| V1.0.1 | `2024-0828` | 2024-08-29 | `CB2-0828.img.xz` |
| V1.0 | `2024` | 2024-08-05 | `CB2-0625.img.xz`, `M8P-firmware.bin`, `RP2040-firmware.bin`, `RKDevTool.zip` |

**`CB2-*.img.xz` はこのリポジトリのファイルからは生成できません。**
実体は BigTreeTech の CB2 用 Debian イメージに、SIBOOR が Klipper / Mainsail / Moonraker /
KlipperScreen / Cartographer を組み込んで固めた OS イメージのバイナリ配布物です。
ビルドスクリプトは公開されていません（BTT 側のビルド基盤は
https://github.com/bigtreetech/build/tree/bpi-main ）。

## ドキュメントの所在

組立・調整ガイドは README にある通り GitHub から https://docs.siboor.com/ へ移行済みです。
このリポジトリの Markdown より **docs.siboor.com の方が新しい**ことがある点に注意してください。

各ページの URL 末尾に `.md` を付けると Markdown 版が取得できます。
全ページ索引は https://docs.siboor.com/llms.txt にあります。

## ハードウェア構成の要点

詳細は [../Firmware_Setup/03_reference/hardware.md](../Firmware_Setup/03_reference/hardware.md) を参照。

- ホスト: **BTT CB2**（RK3566 / 2GB / eMMC 32GB）または CM4102032
- メインボード: **MANTA M8P V2.0**（STM32H723）
- ツールヘッド: **EBB SB2209 (RP2040)** — CAN 接続
- プローブ: **Cartographer V3**（ADXL345 内蔵）— CAN 接続
- 画面: **BTT HDMI5 タッチスクリーン**（800x480 / HDMI + USB タッチ）
- CAN は全ノード 1000000 bps（実機未確認の推定を含む。`HANDOFF.agent.md` の A 項目を参照）
