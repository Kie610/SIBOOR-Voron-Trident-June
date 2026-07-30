# 参考リンク集（一次情報）

調査日: **2026-07-30**

## このプロジェクト

| 内容 | URL |
| --- | --- |
| 自分のフォーク | https://github.com/Kie610/SIBOOR-Voron-Trident-June |
| フォーク元（SIBOOR 公式配布） | https://github.com/Lzhikai/SIBOOR-Voron-Trident-June |
| **Release ページ（`CB2-1017.img.xz` はここ）** | https://github.com/Lzhikai/SIBOOR-Voron-Trident-June/releases |

### Release 一覧（2026-07-30 時点）

| Release | tag | 公開日 | 添付物 |
| --- | --- | --- | --- |
| V1.0.2 | `2024-1017` | 2024-10-17 | `CB2-1017.img.xz` (1.42GB), `SIBOOR.Trident.JUNE.AWD.350.MODEL.rar` (608MB) |
| V1.0.1 | `2024-0828` | 2024-08-29 | `CB2-0828.img.xz` (1.40GB) |
| V1.0 | `2024` | 2024-08-05 | `CB2-0625.img.xz` (1.36GB), `M8P-firmware.bin`, `RP2040-firmware.bin`, `RKDevTool.zip` |

V1.0.2 の同梱バージョン:

| ソフト | バージョン |
| --- | --- |
| Klipper | `v0.12.0-317-gb89d5523` |
| Mainsail | `v2.12.0` |
| Moonraker | `v0.9.3-0-g71f9e677` |
| KlipperScreen | `v0.4.4-33-ga7b8c4cf` |
| Cartographer | `v1.0.0-59-gf52e31c3` |
| Led_effect | `v0.0.10-1` |

ログイン: `biqu` / `biqu`

## SIBOOR 公式ドキュメント

組み立て・調整ガイドは GitHub から https://docs.siboor.com/ へ移行済み。

| ページ | URL |
| --- | --- |
| Trident [JUNE] トップ | https://docs.siboor.com/siboor-trident-june |
| **Initial Startup (Dec/05)** ← UUID 取得の公式手順 | https://docs.siboor.com/siboor-trident-june/the-build/initial-startup-dec-05 |
| Assembly Manual | https://docs.siboor.com/siboor-trident-june/the-build/assembly-manual |
| Slicer Setup (Nov/28) | https://docs.siboor.com/siboor-trident-june/the-build/slicer-setup-nov-28 |
| SSH Quick Guide | https://docs.siboor.com/siboor-trident-june/the-build/ssh-quick-guide |
| Tuning Guides | https://docs.siboor.com/siboor-trident-june/tuning-guides |
| Bill of Materials | https://docs.siboor.com/siboor-trident-june/bill-of-materials |
| FAQ (Oct/17) | https://docs.siboor.com/siboor-trident-june/faq-oct-17 |
| └ Cartographer → Survey Touch | https://docs.siboor.com/siboor-trident-june/faq-oct-17/cartographer-to-survey-touch-mode-nov-26 |
| └ CB2 Timer too close | https://docs.siboor.com/siboor-trident-june/faq-oct-17/new-cb2-timer-too-close |
| └ Unused Ports Overview | https://docs.siboor.com/siboor-trident-june/faq-oct-17/unused-ports-overview |
| └ Klipper LEDHelper Error Fix | https://docs.siboor.com/siboor-trident-june/faq-oct-17/new-klipper-ledhelper-error-fix-tutorial |
| ドキュメント全ページ索引 | https://docs.siboor.com/llms.txt |

> **Tips**: 各ページの URL 末尾に `.md` を付けると Markdown 版が取得できます。
> 例: `https://docs.siboor.com/siboor-trident-june/the-build/initial-startup-dec-05.md`

## BigTreeTech（ハード一次情報）

| 内容 | URL |
| --- | --- |
| **CB2 Wiki（イメージ書き込み手順の原典）** | https://bttwiki.com/CB2.html |
| CB2 リポジトリ（イメージ配布 + RKDevTool） | https://github.com/bigtreetech/CB2 |
| CB2 Release（最新 OS イメージ） | https://github.com/bigtreetech/CB2/releases |
| Manta M8P Wiki | https://bttwiki.com/M8P.html |
| Manta M8P V2.0 Wiki | https://bttwiki.com/M8P-V2_0.html |
| Manta-M8P リポジトリ（リファレンス cfg） | https://github.com/bigtreetech/Manta-M8P |
| EBB リポジトリ（SB2209 サンプル cfg） | https://github.com/bigtreetech/EBB |
| ドキュメントのソース（Markdown） | https://github.com/bigtreetech/docs |
| 新 Wiki（移行先） | https://neo.bttwiki.com/ |
| CB2 ビルドスクリプト | https://github.com/bigtreetech/build/tree/bpi-main |
| CB2 カーネル | https://github.com/bigtreetech/linux-rockchip/tree/bpi-rk-6.1-rkr5.1 |
| CB2 u-boot | https://github.com/bigtreetech/u-boot/tree/bpi-v2025.04 |

### BTT 公式 CB2 イメージ（2026-07-30 時点の最新）

| Release | イメージ |
| --- | --- |
| V3.1.0 (2026-07-03) | `CB2_Debian13_Klipper_kernel6.1_20260630.img.xz` (1.19GB) |
| | `CB2_Debian13_Klipper_kernel6.1_20260630_obico.img.xz` (1.17GB) |
| | `CB2_Debian13_minimal_kernel6.1_20260630.img.xz` (499MB) |
| V3.0.2 (2025-08) | `CB2_Debian12_Klipper_kernel6.1_20250821.img.xz` |

## Cartographer

| 内容 | URL |
| --- | --- |
| 公式ドキュメント | https://docs.cartographer3d.com/ |
| Touch インストール・較正 | https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/touch-installation/calibration |
| ファームウェア書き込みスクリプト | `bash <(wget -qO - firmware.cartographer3d.com/firmware.sh)` |

## Klipper / Katapult

| 内容 | URL |
| --- | --- |
| Klipper 公式 | https://www.klipper3d.org/Overview.html |
| Katapult (ブートローダ) | https://github.com/Arksine/katapult |
| Katapult ツールチェーン問題 (issue #128) | https://github.com/Arksine/katapult/issues/128 |
| KIAUH（導入ヘルパー） | https://github.com/dw-0/kiauh |

## サードパーティの実践ガイド（非公式・有用）

| 内容 | URL |
| --- | --- |
| **Dr. Klipper — BTT CB2 + Manta M8P (Bridge) + SB2209 の完全手順（ドイツ語）** | https://drklipper.de/doku.php?id=klipper_faq%3Aklipper_0_auf_100%3Abtt_cb2_manta_m8p_bridge_sb2209 |
| Dr. Klipper — BTT Pi2 / CB2 イメージの既知問題（ドイツ語） | https://drklipper.de/doku.php?id=klipper_faq:sbcs:btt_pi2_cb2_image_probleme |
| Mainline Armbian for BTT CB1/CB2 | https://anarsoul.github.io/blog/Mainline-Armbian-For-BTT-CB1-CB2/ |

## ツール

| ツール | URL |
| --- | --- |
| balenaEtcher | https://etcher.balena.io/ |
| Raspberry Pi Imager | https://www.raspberrypi.com/software/ |
| MobaXterm | https://mobaxterm.mobatek.net/download-home-edition.html |
| PuTTY | https://www.putty.org/ |
| Angry IP Scanner | https://angryip.org/ |
| 7-Zip | https://7-zip.org/ |
