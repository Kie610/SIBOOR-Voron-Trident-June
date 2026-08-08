# Repository instructions

## Scope and precedence

- Scope: `SIBOOR-Voron-Trident-June` 全体（Kie610 による Lzhikai/SIBOOR-Voron-Trident-June のフォーク）
- Source precedence: ユーザー指示 > このファイル > SIBOOR 公式ドキュメント > BTT Wiki
- Canonical project documentation: `README.md`, `Firmware_Setup/`, https://docs.siboor.com/siboor-trident-june

## Project contract

- Public contract, compatibility preserved:
  - `Configure/Printer.cfg/*.cfg` の 8 バリアントのファイル名・構成、`[scanner]` 形式、公開マクロ名
  - `Firmware_Setup/` の章番号・ファイル名・見出しアンカー（HANDOFF と外部メモからリンクされる）
- Internal implementation, compatibility not preserved: 上記以外（`docs/` の文章構成、HANDOFF の記述粒度）
- Audience: 第三者も参照する前提（GitHub 公開フォーク。他の Trident June ユーザーが手順書を読む）
- 根拠: ユーザー確認（2026-08-08）。C。

## Design priorities

規則が衝突したときは、先に挙げた項目を優先する。

1. 動いているものを壊さない（実機で検証済みの設定・手順を無検証で書き換えない）。
2. 上の Project contract を守る。
3. いま必要な内容を満たす最小の変更を選ぶ。
4. 長期の構成一貫性を保つ。将来の要求への先回りが 3 に勝つことはない。

## Change scope

- 依頼範囲外を変更しない。付随的な整形・リネーム・章の再編は実行せず提案する。
- 自分の変更で参照されなくなった記述の削除は範囲内。互換のための重複記述を残さない。
- 変更で何が観測上変わるか（実機挙動・手順の順序・リンク先）を明示する。

## Repository nature

- **ビルドシステムを持たない資産リポジトリ。** ソースコード・CI・自動テストは存在しない。
- 中身は Klipper 設定、CAD/STL、PDF マニュアル、DXF 図面、配線図画像、スライサープロファイル。
- フォーク元 Release の OS イメージ `CB2-*.img.xz` は**このリポジトリからは生成できない**。
  実体は BigTreeTech CB2 用 Debian イメージの SIBOOR 派生バイナリ配布物。

## Invariants

- Preserve: `Configure/Printer.cfg/*.cfg` の 8 バリアント構成（AWD/2WD × 300/350 × TMC2240/5160）
- Preserve: バイナリ資産（`.rar` `.stl` `.pdf` `.dxf` `.jpg`）はテキスト変換・再エンコードしない
- Keep synchronized: `Configure/Printer.cfg/*.cfg` の変更は
  `Firmware_Setup/03_reference/excerpts.md` の改訂履歴と突き合わせる
- Keep synchronized: `Firmware_Setup/README.md` の索引表と実ファイル構成

## Safety and truth

- Do not modify: フォーク元リポジトリ、SIBOOR/BTT の外部サービス、GitHub Release 添付物
- Treat as user-owned: `Thumbs.db`（Windows 生成物）、`.git/` 配下
- 実機（プリンタ・CB2・MANTA M8P）の検証は、実際に実機で実行したときのみ hardware として扱う。
- Report compile, runtime, and hardware evidence separately.
- Never describe skipped or not-run verification as PASS.
- 手順記述には一次情報（SIBOOR docs / BTT Wiki）の出典リンクを付け、推測は推測と明記する。

## Secrets

- **このリポジトリは GitHub 上で公開設定。** commit した内容は履歴ごと公開される。
- Never commit: 実機の IP・MAC・ホスト名以外のネットワーク情報、WiFi SSID/パスワード、
  SSH 鍵、トークン、`/boot/system.cfg` の実ファイル。
- IP は `<PRINTER_IP>` のようなプレースホルダで記述する。
- 実機から吸い出した設定・ログの控えはリポジトリ外（`../_backup_Trident-June/`）に置く。

## Commands

- Targeted validation: `python C:/Users/Kie/.claude/skills/agent-handoff/scripts/validate_handoff.py --root .`
- Full validation: 自動テストなし。`printer.cfg` の妥当性検証はプリンタ実機の Klipper が唯一の手段。
- Formatting or generation: なし（生成物は存在しない）

## Protected paths

- `Configure/Printer.cfg/`: SIBOOR 公式配布の設定。改変時は変更理由と出典を必ず記録する
- `Manual/`, `CAD/`, `STL/`, `Panel/`, `Standard book/`, `images/`: 上流由来の資産。無断で再生成しない
- `Firmware_Setup/03_reference/excerpts.md`: 一次情報の原文アーカイブ。要約や書き換えをしない

## Review and release boundaries

- Commit authorization: ユーザーの明示的な指示があるまでコミットしない
- Push, publish, deployment, and external-write authorization: push / PR / Release 作成は明示指示が必須。
  フォーク元へのコントリビュートは行わない
- Delegation: 親セッションが計画・委任・検品・統合・コミットを担う。サブエージェントは委任範囲だけを変更し、
  merge / push / publish を行わない。差分と検証件数を親が確認してから採用する。
- 並行委任では各サブエージェントに専用 worktree と専用ブランチを割り当て、同一 checkout を共有しない。
  委任先モデルの階層は `subagent-delegation-tiers` Skill に従う。

## Handoff maintenance

- Keep durable rules here and current state in `HANDOFF.agent.md`.
- Keep root `HANDOFF.md` as a links-only index.
- Preserve superseded detail in `docs/handoff-history.md` before shortening it.
