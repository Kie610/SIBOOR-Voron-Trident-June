# Agent handoff v1

updated: 2026-08-16T23:50:00+09:00
repo: D:/GitHub_WorkSpace/HardWare/SIBOOR-Voron-Trident-June (fork of Lzhikai/同名)
work_branch: main (origin/main と一致)
upstream: none
base: 20a4bad
goal: CB2 を 1 から焼き直せる手順書を整備し実機検証まで到達する。

## State

complete:
- C: update-plan.md のフェーズ 1〜3 を両機で完了。4 は未実施。
- C: サニタイズ済みイメージを `_backup_Trident-June/images/` に保管。
- C: Windows から実機 2 台へ非対話 SSH 可。鍵と config はリポジトリ外。BatchMode でハングしない。
- C: 両実機ともホスト名が同一。区別は SSH エイリアス（リポジトリ外）で行う。
- C: エイリアスと 1/2 台目の対応を `printer.cfg` の個体差で確認済み。
- C: 2 台目は 2025-06 から稼働中の既設機。較正・PID 済みで ready。履歴 cfg 7 世代あり。
- C: XY ドライバは両機とも TMC5160。cfg が `[tmc5160]` で ready ＝ SPI 検証済み。
- C: 両機を OS ごと更新し状態を揃えた。`Armbian 26.8.1` / パッケージ差 1 件 / 更新残 0。
- C: コンポーネント 9/10 一致。相違は `klipper` (152/154) のみ。
- C: 両機の cartographer を v1.2.5 化。1 台目は `mode: touch` へ変更。
- C: `moonraker-obico` を両機で無効化。実体が無く再起動を繰り返していた。
- C: 両機を v1.2.5 で再較正。閾値→モデル→メッシュを取り直した。

verified:
- C: 2026-08-16 — evidence: status=PASS; kind=hardware; command=CARTO_THRESHOLD_SCAN, CARTO_CALIBRATE, BED_MESH_CALIBRATE; environment=CB2 / Cartographer V3 / carto v1.2.5; scope=較正のみ。試し印刷は未実施。起伏 0.128/0.119mm、警告 0; counts=passed=6, failed=0, skipped=0, not-run=0
- C: 2026-08-16 — evidence: status=PASS; kind=hardware; command=ssh 'hostname; uptime'; environment=Windows OpenSSH 9.5p2 / CB2 2 台; scope=鍵認証の疎通のみ; counts=passed=2, failed=0, skipped=0, not-run=0

not-run:
- U: U1 `CB2-1017.img` の書き込み手順自体は未実行。
- U: U2 同 img 未展開。can0 設定の同梱有無が未確認。
- U: U4 上流 Lzhikai が git remote 未登録で差分未取得。
- U: U5 RKDevTool 接続が未検証。SW1/DIP は文献のみ。
- U: U7 KlipperScreen の venv から psutil が消えた経緯が不明。
- U: U9 07 章の書込・個体設定と SD 起動が未検証。
- U: U10 07 章 F/G を検証できる書き込み対象が無い。2 台目は稼働中の既設機で上書き不可。SSH では解消しない。
- U: U13 再較正後の試し印刷が両機とも未実施。初層の実物確認が無い。
- U: U12 `klipper` の版を揃えるには MCU 3 台の再書込が要る。両機とも内部整合は取れている。

## Decisions

- C: 推奨経路は SD 起動 → WiFi 設定 → `nand-sata-install` → eMMC。
- C: ホストは f54b7b937 に固定（detached HEAD）。更新は update-plan.md 順。
- A: CAN ビットレートは全ノード 1000000。実機で直接は未確認。

## Next

1. 差分ファンとアダプタ基板を取り付ける（New-1231 p.97/p.209/p.221） — blocked-by: none
2. 試し印刷で初層を確認する — blocked-by: U13
3. 07 章 F/G の検証先を決め直す。消してよい microSD 等が要る — blocked-by: U10
4. `git remote add upstream` して上流差分を確認する — blocked-by: U4
5. `CB2-1017.img` を展開し can0 同梱の有無を 04 章へ反映する — blocked-by: U2

## Paths

- C: `Firmware_Setup/` — 主成果物。手順書・ナレッジ・参考資料
- C: `Configure/Printer.cfg/` — 機種別 Klipper 設定 8 種。`[scanner]` 形式
- C: `docs/update-plan.md` — 更新の順序とリスク
- C: `docs/handoff-history.md` — 退避した旧項目と経緯

## Resume protocol

1. Read `AGENTS.md`, `HANDOFF.agent.md`, and linked procedures.
2. Recheck branch, HEAD, worktree, upstream, remote state, and named tests.
3. Replace stale `A` and `U` entries only with current evidence.
