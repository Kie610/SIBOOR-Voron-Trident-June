# 00. 全体フロー

## ゴール

電源投入 → **KlipperScreen が 5" タッチスクリーンに表示** され、
ブラウザから Mainsail に接続でき、**M8P / EBB SB2209 / Cartographer V3 の 3 つの CAN デバイスが
すべて Klipper に認識されている** 状態にする。

## 全体像

```
[1] 事前準備
     ├ CB2-1017.img.xz をダウンロード
     ├ .xz を展開して .img にする      ← RKDevTool は .xz を直接読めない
     └ 焼き先を決める（microSD or eMMC）

[2] イメージ書き込み                     ← ここの選択ミスが「Armbian 画面」の主因
     ├ 方式A: microSD に焼いて SD 起動   （eMMC は必ず消す）
     └ 方式B: eMMC に焼いて eMMC 起動    （SD は必ず抜く）
              B-1: RKDevTool (Windows / Type-C)
              B-2: SD 起動 → sudo nand-sata-install で eMMC へ転送

[3] 初回起動・ネットワーク
     ├ system.cfg で WiFi / hostname / ks_src
     ├ armbianEnv.txt で overlays=hdmi
     └ IP 特定 → SSH (biqu/biqu) & ブラウザで Mainsail

[4] printer.cfg 適用 + CAN
     ├ 本リポジトリ Configure/Printer.cfg/ から機種別 cfg を選ぶ
     ├ can0 が上がっているか確認（bitrate 1000000）
     └ CAN デバイスを 1 台ずつ繋いで UUID を 3 つ取得・記入

[5] Cartographer (Survey Touch)
[6] キャリブレーション → 試し印刷
```

## 所要時間の目安

| 工程 | 目安 |
| --- | --- |
| .xz 展開（1.42 GB → 約 8 GB） | 5–15 分 |
| SD 書き込み | 10–20 分 |
| eMMC 書き込み（RKDevTool） | 5–10 分 |
| 初回起動 + ネットワーク | 10 分 |
| printer.cfg + UUID 3 個 | 20–40 分（再起動を挟むため） |
| Cartographer + キャリブレーション | 30–60 分 |

## 重要な分岐：microSD 運用か eMMC 運用か

CB2 は **RK3566 + 32GB eMMC 搭載**のコンピュートモジュールです。
BTT 公式の注意書きは明確で、**「eMMC から起動するときは microSD を挿さない。
microSD から起動するときは eMMC のデータを消す」**です。

| | 方式A: microSD 運用 | 方式B: eMMC 運用（推奨） |
| --- | --- | --- |
| 書き込みツール | balenaEtcher / Raspberry Pi Imager | RKDevTool、または SD 起動後に `nand-sata-install` |
| WiFi 設定 | SD の BOOT パーティションを PC で編集できる → **楽** | eMMC は PC からマウント不可 → 有線 LAN か UART が必要 |
| 速度・信頼性 | SD 依存。SD 破損リスクあり | 速い・安定 |
| 落とし穴 | eMMC を消し忘れると **eMMC 側の古い OS が起動する** | SD を挿しっぱなしにすると SD 側が起動する |

> **今回「Armbian の画面が出た」現象は、ほぼこの分岐の取り違えです。**
> 詳しくは [02_knowledge/tr_armbian_console.md](../02_knowledge/tr_armbian_console.md)。

### おすすめの進め方（ハイブリッド）

1. まず **microSD に `CB2-1017.img` を焼く**（BOOT パーティションで WiFi を設定できるため）
2. SD で起動して WiFi/SSH が通ることを確認
3. `sudo nand-sata-install` で **eMMC に転送**
4. 電源断 → **SD を抜く** → eMMC 起動

この順序なら、eMMC 直書きで詰まりやすい「ネットワーク設定ができない」問題を回避できます。

## もう一つの分岐：SIBOOR イメージか BTT 公式イメージか

| | SIBOOR `CB2-1017.img.xz` | BTT 公式 `CB2_Debian13_Klipper_...img.xz` |
| --- | --- | --- |
| ベース | Debian 11 / kernel 4.19 | Debian 13 / kernel 6.1 |
| Klipper 等 | 導入済み・SIBOOR 検証済みバージョン | 導入済みだが SIBOOR 検証外 |
| Cartographer | 導入済み (v1.0.0-59) | **未導入**（手動インストール要） |
| can0 設定 | 設定済みの想定（要確認） | 未設定（手動で作成要） |
| SIBOOR ドキュメントとの整合 | ◎ | △（読み替え必要） |

**「まず確実に動かす」目的なら SIBOOR イメージ**を推奨します。本手順書もそちら基準です。
BTT 公式イメージを使う場合は、Cartographer 導入と `can0` 作成を自分で行う必要があります
（手順は [04_printer_cfg_and_can.md](04_printer_cfg_and_can.md) と
[05_cartographer.md](05_cartographer.md) 内に記載）。

---

次へ → [01_prerequisites.md](01_prerequisites.md)
