# Agent handoff v1

updated: 2026-08-05T09:30:00+09:00
repo: D:/GitHub_WorkSpace/SIBOOR-Voron-Trident-June (fork of Lzhikai/同名)
work_branch: main (origin/main と一致)
upstream: none
base: 20a4bad
goal: CB2 を 1 から焼き直せる手順書を整備し実機検証まで到達する。

## State

complete:
- C: ビルド系のない資産リポジトリ。`CB2-1017.img.xz` は上流 Release 添付物。
- C: `Firmware_Setup/` 新規作成。
- C: 実機 Klipper 復旧。ホストと MCU の版ズレが原因。
- C: 実機 KlipperScreen 復旧。venv の psutil 欠落。
- C: update-plan.md フェーズ 1〜3 完了。4・5 未実施。
- C: 較正完了。試し印刷合格。
- C: サニタイズ済み img を `_backup_Trident-June/images/` に保管。
- C: max_accel 10000→7000（シェイパー推奨上限）。
- C: sonar 停止は `enable: false` による正常動作。
- C: led_effect を v0.0.19 へ更新。
- C: EBB の LED 不点灯はサブボード不良。交換で点灯。gpio16 は正常。
- C: ノズルめり込みはタッチ時と印刷時の温度差が主因。冷間↔高温で 0.075mm。
- C: キャンセル・電源遮断とも再現せず。設定破損なし。

verified:
- C: 2026-07-31 — evidence: status=PASS; kind=compile; command=validate_handoff.py; environment=Windows 11; scope=書式; counts=passed=68, failed=0, skipped=0, not-run=0
- C: 2026-07-31 — evidence: status=PASS; kind=hardware; command=CARTOGRAPHER_*, Z_TILT_ADJUST, BED_MESH_CALIBRATE; environment=Cartographer V3 / 350; scope=較正と試し印刷; counts=passed=6, failed=0, skipped=0, not-run=0
- C: 2026-07-31 — evidence: status=PASS; kind=hardware; command=curl -sX POST /machine/update/*; environment=Moonraker v0.10.0-31; scope=フェーズ 1〜3 の 6 件; counts=passed=6, failed=0, skipped=0, not-run=0
- C: 2026-07-31 — evidence: status=PASS; kind=hardware; command=SET_LED LED=hotend_rgb; environment=EBB SB2209 RP2040; scope=サブボード交換後に点灯; counts=passed=1, failed=0, skipped=0, not-run=0
- C: 2026-07-30 — evidence: status=PASS; kind=hardware; command=systemctl status KlipperScreen; environment=BTT HDMI5; scope=画面表示を目視; counts=passed=1, failed=0, skipped=0, not-run=0

not-run:
- U: U1 `CB2-1017.img` の書込手順が未実行。
- U: U2 同 img 未展開。can0 同梱の有無が未確認。
- U: U4 上流 Lzhikai が git remote 未登録で差分未取得。
- U: U5 RKDevTool 未検証。
- U: U7 KlipperScreen venv の psutil 欠落の経緯が不明。
- U: U9 07 章 F/G（2 台目書込・SD 起動）が未検証。
- U: U12 タッチ温度固定と scanner_touch_z_offset 再測定が未実施。誤差 0.08mm 残存。

## Decisions

- C: 手順書は SIBOOR `CB2-1017.img.xz` 前提。BTT 版は代替。
- C: 推奨は SD 起動 → WiFi 設定 → `nand-sata-install` → eMMC。
- C: 一次情報は `03_reference/excerpts.md` に原文保存。
- C: M8P V2.0 に Recovery ボタンなし。
- C: ホストは f54b7b937 に固定（detached HEAD）。更新は update-plan.md 順。
- A: CAN ビットレートは全ノード 1000000。実機で直接は未確認。

## Next

1. フェーズ 4（klipper + cartographer + MCU 再書込）の可否を判断する — blocked-by: none
2. 2 台目への書き込みと個体設定を実施し 07 章 F/G を検証する — blocked-by: U9
3. `git remote add upstream` して上流差分を確認する — blocked-by: U4
4. `CB2-1017.img` を展開し can0 同梱の有無を 04 章へ反映する — blocked-by: U2

## Paths

- C: `Firmware_Setup/` — 主成果物。手順書・ナレッジ・参考資料
- C: `Configure/Printer.cfg/` — 機種別 Klipper 設定 8 種。`[scanner]` 形式
- C: `docs/update-plan.md` — 更新の順序とリスク
- C: `docs/repository-overview.md` — 構成と上流関係

## Resume protocol

1. Read `AGENTS.md`, `HANDOFF.agent.md`, and linked procedures.
2. Recheck branch, HEAD, worktree, upstream, remote state, and named tests.
3. Replace stale `A` and `U` entries only with current evidence.
