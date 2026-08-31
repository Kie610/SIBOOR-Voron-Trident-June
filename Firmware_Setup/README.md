# Firmware_Setup — SIBOOR Trident [JUNE] ファームウェア/OS 導入ナレッジベース

このフォルダは **SIBOOR Voron Trident [JUNE] キット（MANTA M8P V2.0 + BTT CB2 構成）** を
**ゼロからセットアップし直す**ための手順書・ナレッジ・参考資料をまとめたものです。

対象読者: 自分（および同じキットを触る人）。既製イメージ `CB2-1017.img.xz` を使った
「1 から焼き直して正常起動させる」までを再現可能にすることが目的です。

---

## 最初に押さえる 3 つの前提

1. **このリポジトリから `CB2-1017.img.xz` は生成できません。**
   本リポジトリは CAD / STL / パネル図面 / `printer.cfg` / スライサープロファイル等の
   *成果物置き場* であり、OS イメージのビルドスクリプトは一切含まれていません。
   `CB2-1017.img.xz` はフォーク元 [Lzhikai/SIBOOR-Voron-Trident-June](https://github.com/Lzhikai/SIBOOR-Voron-Trident-June)
   の **Release V1.0.2 (tag `2024-1017`) に添付されたバイナリ配布物**（約 1.42 GB）です。
   実体は BigTreeTech 公式 CB2 用 Debian イメージ（Klipper 入り）を SIBOOR が
   Klipper / Mainsail / Moonraker / KlipperScreen / Cartographer 込みで固めた派生イメージです。

2. **`CB2-1017.img.xz` だけで 1 から焼くことは可能です。**
   ただし「焼く先」が **microSD なのか CB2 内蔵 eMMC なのか** を意識しないと、
   ほぼ確実に *Armbian のログイン画面が出る / 何も起きない* のどちらかになります（後述）。

3. **CAN の UUID は「OS を焼いた」だけでは取得できません。**
   `can0` インターフェースと、M8P 側の *USB to CAN bridge* ファームウェアの
   両方が揃って初めて `canbus_query.py` が UUID を返します。

---

## フォルダ構成

| パス | 内容 |
| --- | --- |
| [01_procedure/](01_procedure/) | 実作業手順書（上から順に実施する） |
| [02_knowledge/](02_knowledge/) | 遭遇した/しやすい不具合の原因と対処ナレッジ |
| [03_reference/](03_reference/) | 一次情報のリンク集・ハード構成・公式ドキュメント抜粋 |

### 手順書（実施順）

| # | ファイル | 内容 |
| --- | --- | --- |
| 00 | [全体フロー](01_procedure/00_overview.md) | 全体像とゴール、所要時間、分岐（SD 運用 / eMMC 運用） |
| 01 | [事前準備](01_procedure/01_prerequisites.md) | 必要なもの、イメージ入手、`.xz` 展開、ハード確認 |
| 02 | [CB2 へのイメージ書き込み](01_procedure/02_flash_image.md) | microSD 方式 / eMMC 方式（RKDevTool・nand-sata-install） |
| 03 | [初回起動とネットワーク設定](01_procedure/03_first_boot_network.md) | `system.cfg` / `armbianEnv.txt`、IP 特定、SSH |
| 04 | [printer.cfg 適用と CAN UUID 取得](01_procedure/04_printer_cfg_and_can.md) | 本リポジトリの cfg 適用、can0、3 デバイスの UUID |
| 05 | [Cartographer / Survey Touch](01_procedure/05_cartographer.md) | ソフト更新・FW 書き換え・設定 |
| 06 | [初期キャリブレーションと動作確認](01_procedure/06_calibration.md) | 通電確認〜初印刷までのチェックリスト |
| 07 | [自分用イメージの作成と 2 台目への複製](01_procedure/07_golden_image.md) | eMMC のイメージ化、秘匿情報の除去と 3 段階検証、2 台目の立ち上げ |

### ナレッジ

| ファイル | 内容 |
| --- | --- |
| [起動すると Armbian 画面が出る](02_knowledge/tr_armbian_console.md) | 今回踏んだ不具合 #1 の原因と切り分け |
| [CAN の UUID が取得できない](02_knowledge/tr_can_uuid.md) | 今回踏んだ不具合 #2 の原因と切り分け |
| [起動ロゴが Armbian に変わる](02_knowledge/tr_boot_splash.md) | `apt upgrade` で SIBOOR ロゴが消える件と、更新に耐える戻し方 |
| [その他のよくあるエラー](02_knowledge/tr_misc.md) | Timer too close / Unknown pin chip name 'probe' 等 |

### 参考資料

| ファイル | 内容 |
| --- | --- |
| [リンク集](03_reference/links.md) | 一次情報 URL 一覧（出典） |
| [ハードウェア構成](03_reference/hardware.md) | 基板・CAN トポロジ・スイッチ/ジャンパ |
| [公式ドキュメント抜粋](03_reference/excerpts.md) | 参照時点の原文抜粋（リンク切れ対策） |

---

## 調査日・情報鮮度

- 調査実施日: **2026-07-30**
- SIBOOR イメージ `CB2-1017.img.xz`: 2024-10-17 公開（Debian 11 / kernel 4.19 世代）
- BTT 公式 CB2 イメージの最新: `CB2_Debian13_Klipper_kernel6.1_20260630`（V3.1.0, 2026-07-03）

> SIBOOR イメージはかなり古い世代です。「動く構成をそのまま再現する」なら SIBOOR イメージ、
> 「新しい OS を使いたい」なら BTT 公式イメージ + 手動セットアップという分岐になります。
> 本手順書は **SIBOOR イメージを使う前提**で書いています（分岐は 00_overview.md 参照）。
