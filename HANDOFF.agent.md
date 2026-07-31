# Agent handoff v1

updated: 2026-07-31T10:30:00+09:00
repo: D:/GitHub_WorkSpace/SIBOOR-Voron-Trident-June (fork of Lzhikai/同名)
work_branch: main (origin/main と一致)
upstream: none
base: 20a4bad
goal: CB2 を 1 から焼き直せる手順書を整備し実機検証まで到達する。

## State

complete:
- C: ビルド系のない資産リポジトリ。`CB2-1017.img.xz` は上流 Release 添付物で生成不可。
- C: `Firmware_Setup/` 新規作成（手順 7、ナレッジ 3、参考資料 3）。
- C: 実機 Klipper 復旧。ホストと MCU の版ズレが原因。tr_misc.md。
- C: 実機 KlipperScreen 復旧。venv の psutil 欠落。tr_armbian_console.md。
- C: update-plan.md フェーズ 1〜3 完了。4・5 は未実施。
- C: Cartographer 較正完了。閾値・モデル・Z_TILT・メッシュを保存。
- C: sonar 停止は `sonar.conf` の `enable: false` によるもので正常。
- C: Moonraker REST に Windows から直接届く。venv 管理も Moonraker 任せ。

verified:
- C: 2026-07-31 — evidence: status=PASS; kind=compile; command=validate_handoff.py; environment=Windows 11; scope=書式・サイズのみ; counts=passed=68, failed=0, skipped=0, not-run=0
- C: 2026-07-31 — evidence: status=PASS; kind=hardware; command=CARTOGRAPHER_THRESHOLD_SCAN/CALIBRATE, Z_TILT_ADJUST, BED_MESH_CALIBRATE; environment=BTT CB2 / Cartographer V3 / 350 モデル; scope=較正のみ。閾値 2500、Z_TILT 0.0061mm、メッシュ起伏 0.0992mm; counts=passed=4, failed=0, skipped=0, not-run=0
- C: 2026-07-31 — evidence: status=PASS; kind=hardware; command=curl -sX POST /machine/update/*; environment=BTT CB2 / Moonraker v0.10.0-31; scope=フェーズ 1〜3 の 6 件のみ。remote 版到達、ready と 3 MCU 維持; counts=passed=6, failed=0, skipped=0, not-run=0
- C: 2026-07-30 — evidence: status=PASS; kind=hardware; command=systemctl status KlipperScreen; environment=BTT CB2 / BTT HDMI5; scope=再起動停止と実画面表示を目視確認; counts=passed=1, failed=0, skipped=0, not-run=0

not-run:
- U: U1 `CB2-1017.img` の書き込み手順自体は未実行。
- U: U2 同 img 未展開。can0 設定の同梱有無が未確認。
- U: U4 上流 Lzhikai が git remote 未登録で差分未取得。
- U: U5 RKDevTool 接続が未検証。SW1/DIP は文献のみ。
- U: U7 KlipperScreen の venv から psutil が消えた経緯が不明。
- U: U9 07 章（イメージ複製）は机上手順で未実施。
- U: U10 試し印刷・Z オフセット確定・Input Shaper が未実施。

## Decisions

- C: 手順書は SIBOOR `CB2-1017.img.xz` 前提。BTT 公式最新は代替。
- C: 推奨経路は SD 起動 → WiFi 設定 → `nand-sata-install` → eMMC。
- C: 一次情報は `03_reference/excerpts.md` に英語のまま保存。
- C: M8P V2.0 に Recovery ボタンなし。DIP は eeprom-WP/NEXTRST/RPIBOOT/USBOTG。
- C: ホストは f54b7b937 に固定（detached HEAD）。更新は update-plan.md 順。
- A: CAN ビットレートは全ノード 1000000。実機で直接は未確認。

## Next

1. フェーズ 4（klipper + cartographer + MCU 再書込）の可否を判断する — blocked-by: none
2. 試し印刷で Z オフセットを確定し Input Shaper を実施する — blocked-by: U10
3. 実機で 07 章のイメージ複製手順を検証する — blocked-by: U9
4. `git remote add upstream` して上流差分を確認する — blocked-by: U4
5. `CB2-1017.img` を展開し can0 同梱の有無を 04 章へ反映する — blocked-by: U2

## Paths

- C: `Firmware_Setup/` — 主成果物。手順書・ナレッジ・参考資料
- C: `Configure/Printer.cfg/` — 機種別 Klipper 設定 8 種。`[scanner]` 形式
- C: `docs/update-plan.md` — 更新の順序とリスク
- C: `docs/repository-overview.md` — 構成と上流関係

## Resume protocol

1. Read `AGENTS.md`, `HANDOFF.agent.md`, and linked procedures.
2. Recheck branch, HEAD, worktree, upstream, remote state, and named tests.
3. Replace stale `A` and `U` entries only with current evidence.
