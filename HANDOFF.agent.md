# Agent handoff v1

updated: 2026-07-30T16:56:42+09:00
repo: D:/GitHub_WorkSpace/SIBOOR-Voron-Trident-June (fork of Lzhikai/SIBOOR-Voron-Trident-June)
work_branch: main
upstream: origin/main
base: 2dccfff
goal: SIBOOR Trident JUNE の CB2 を 1 から焼き直せる手順書を整備し実機検証まで到達する。

## State

complete:
- C: 調査完了。ビルド系なしの資産リポジトリ（Klipper 設定 8 種、CAD/STL、PDF、DXF、配線図）。
- C: `CB2-1017.img.xz` は本リポジトリから生成不可。上流 Release V1.0.2 添付のバイナリ配布物。
- C: `Firmware_Setup/` 新規作成（手順 7、ナレッジ 3、参考資料 3）。
- C: 既知不具合 2 件の原因を一次情報から特定（Armbian 画面 = SD/eMMC 二重ブート、UUID 不取得 = CAN 3 層）。

verified:
- C: 2026-07-30 — evidence: status=PASS; kind=compile; command=python C:/Users/Kie/.claude/skills/agent-handoff/scripts/validate_handoff.py --root .; environment=Windows 11 / Python 3 / Git Bash; scope=handoff v1 の書式とサイズのみ。文書内容の正しさは対象外; counts=passed=49, failed=0, skipped=0, not-run=0

not-run:
- U: U1 実機（CB2 / M8P / EBB SB2209 / Cartographer V3）での焼き込み・起動・CAN 通信を未実行。
- U: U2 `CB2-1017.img` 未展開のため `/etc/network/interfaces.d/can0` 同梱有無が未確認。
- U: U3 `system.cfg` の `ks_src` 実値が未確認。実機で `ls /sys/class/drm/` により確定する。
- U: U4 上流 Lzhikai が git remote 未登録のため上流差分を未取得。
- U: U5 実機での RKDevTool 接続（Rockusb Device 認識）を未検証。SW1 押下と DIP 3+4 の効果は文献根拠のみ。

## Decisions

- C: 手順書は SIBOOR `CB2-1017.img.xz` 前提。BTT 公式最新（Debian13/kernel6.1）は代替として併記。
- C: 推奨経路は SD 起動 → WiFi 設定 → `nand-sata-install` → eMMC 起動。eMMC 直書きは設定手段が失われる。
- C: 一次情報の原文は `Firmware_Setup/03_reference/excerpts.md` に英語のまま保存（リンク切れ対策）。
- C: M8P V2.0 に Recovery ボタンは存在しない。公式基板画像で DIP は上から eeprom-WP / NEXTRST / RPIBOOT / USBOTG と確認。Recovery 相当は DIP 3。
- A: CAN ビットレートは全ノード 1000000。根拠は Cartographer 公式ファーム名と BTT 系ガイド。実機未確認。

## Next

1. 追加した文書群のコミット可否をユーザーに確認する — blocked-by: none
2. `git remote add upstream` して Release と cfg の差分を確認する — blocked-by: U4
3. 実機で焼き直し、Armbian 画面と UUID 不取得の解消を検証して手順書へ反映する — blocked-by: U1
4. `CB2-1017.img` を展開し can0 設定の同梱有無を確認して 04 章へ反映する — blocked-by: U2

## Paths

- C: `Firmware_Setup/` — 主成果物。手順書・ナレッジ・参考資料
- C: `Configure/Printer.cfg/` — 機種別 Klipper 設定 8 種。`[scanner]` 形式（Survey Touch 前提）
- C: `images/SIBOOR-Voron-Trident-June Wiring Diagram.jpg` — 配線図 V1.5 / 2024-12-31
- C: `docs/repository-overview.md` — リポジトリ構成と上流関係の詳細

## Resume protocol

1. Read `AGENTS.md`, `HANDOFF.agent.md`, and linked procedures.
2. Recheck branch, HEAD, worktree, upstream, remote state, and named tests.
3. Replace stale `A` and `U` entries only with current evidence.
