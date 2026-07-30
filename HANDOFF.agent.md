# Agent handoff v1

updated: 2026-07-30T23:30:00+09:00
repo: D:/GitHub_WorkSpace/SIBOOR-Voron-Trident-June (fork of Lzhikai/SIBOOR-Voron-Trident-June)
work_branch: docs/firmware-setup-handoff
upstream: none
base: 2dccfff
goal: SIBOOR Trident JUNE の CB2 を 1 から焼き直せる手順書を整備し実機検証まで到達する。

## State

complete:
- C: ビルド系を持たない資産リポジトリと確認。
- C: `CB2-1017.img.xz` は本リポジトリから生成不可。上流 Release V1.0.2 の添付物。
- C: `Firmware_Setup/` 新規作成（手順 7、ナレッジ 3、参考資料 3）。
- C: 実機 Klipper を復旧。ホスト v0.12.0-317 と MCU v0.13.0-152 の不整合。詳細は tr_misc.md。
- C: 実機 KlipperScreen を復旧。venv の psutil 欠落。詳細は tr_armbian_console.md。
- C: Moonraker / KlipperScreen / cartographer-klipper は SIBOOR 出荷版と一致。更新不要。

verified:
- C: 2026-07-30 — evidence: status=PASS; kind=compile; command=python C:/Users/Kie/.claude/skills/agent-handoff/scripts/validate_handoff.py --root .; environment=Windows 11 / Python 3; scope=書式・サイズ検証のみ; counts=passed=49, failed=0, skipped=0, not-run=0
- C: 2026-07-30 — evidence: status=PASS; kind=hardware; command=curl -s localhost:7125/printer/info; environment=BTT CB2 / Klipper v0.13.0-152 / M8P V2.0 + EBB SB2209 + Cartographer V3; scope=ready 到達と 3 MCU 接続のみ。較正・印刷は対象外; counts=passed=1, failed=0, skipped=0, not-run=0
- C: 2026-07-30 — evidence: status=PASS; kind=hardware; command=systemctl status KlipperScreen; environment=BTT CB2 / BTT HDMI5 / KlipperScreen v0.4.4-33; scope=再起動停止と実画面への表示をユーザーが目視確認; counts=passed=1, failed=0, skipped=0, not-run=0

not-run:
- U: U1 `CB2-1017.img` の SD/eMMC 書き込み手順自体は未実行。
- U: U2 `CB2-1017.img` 未展開のため can0 設定の同梱有無が未確認。
- U: U3 `system.cfg` の `ks_src` 実値が未確認。
- U: U4 上流 Lzhikai が git remote 未登録のため上流差分を未取得。
- U: U5 RKDevTool 接続を未検証。SW1 と DIP 3+4 は文献根拠のみ。
- U: U6 ホーミング・Cartographer 較正・試し印刷は未実施。
- U: U7 KlipperScreen の venv から psutil が消えた経緯が不明。再発条件は未特定。

## Decisions

- C: 手順書は SIBOOR `CB2-1017.img.xz` 前提。BTT 公式最新は代替として併記。
- C: 推奨経路は SD 起動 → WiFi 設定 → `nand-sata-install` → eMMC 起動。
- C: 一次情報の原文は `Firmware_Setup/03_reference/excerpts.md` に英語のまま保存。
- C: M8P V2.0 に Recovery ボタンはない。DIP は上から eeprom-WP/NEXTRST/RPIBOOT/USBOTG。
- C: 実機ホストは f54b7b937 に固定（detached HEAD）。Update Manager からは更新不可。
- C: これ以上のモジュール更新はしない。片側だけ新しくすると壊れる。
- A: CAN ビットレートは全ノード 1000000。実機で直接は未確認。

## Next

1. 実機で `ls /sys/class/drm/` と `ks_src` を確認し 03 章へ反映する — blocked-by: U3
2. `git remote add upstream` して Release と cfg の差分を確認する — blocked-by: U4
3. Cartographer 較正と試し印刷まで通して手順書 06 章を検証する — blocked-by: U6
4. `CB2-1017.img` を展開し can0 設定の同梱有無を確認して 04 章へ反映する — blocked-by: U2

## Paths

- C: `Firmware_Setup/` — 主成果物。手順書・ナレッジ・参考資料
- C: `Configure/Printer.cfg/` — 機種別 Klipper 設定 8 種。`[scanner]` 形式（Survey Touch 前提）
- C: `images/` — 配線図 V1.5 (2024-12-31) ほか上流画像
- C: `docs/repository-overview.md` — リポジトリ構成と上流関係の詳細

## Resume protocol

1. Read `AGENTS.md`, `HANDOFF.agent.md`, and linked procedures.
2. Recheck branch, HEAD, worktree, upstream, remote state, and named tests.
3. Replace stale `A` and `U` entries only with current evidence.
