# Handoff history

新しいものが上。`HANDOFF.agent.md` を短縮・置換する前に、旧内容の要点をここへ退避すること。

---

## 2026-08-08 — bootstrap 提唱ルールの合成判断

対話型プロジェクト・ブートストラップ（新規立ち上げ用プロンプト）が提唱する運用ルールを、
運用中の本リポジトリへ後から取り込むかどうかを 1 件ずつ判断した。原文は既存文書から
何も削らず、追記のみで合成した。

### 採用（適合して追記）

| 要素 | 反映先 | 適合内容 |
| --- | --- | --- |
| `Project contract` | `AGENTS.md` | 利用者と公開契約をユーザー確認で C として確定。`Configure/Printer.cfg/*.cfg` のファイル名・8 バリアント構成・`[scanner]` 形式・公開マクロ名、`Firmware_Setup/` の章番号・ファイル名・見出しアンカーを公開契約とした。利用者は「第三者も参照する前提」。 |
| `Design priorities` | `AGENTS.md` | ひな形の 4 項目を資産リポ向けに言い換え。1 位は「実機検証済みの設定・手順を無検証で書き換えない」。 |
| `Change scope` | `AGENTS.md` | ほぼ原文どおり。観測上の変化を「実機挙動・手順の順序・リンク先」と具体化。 |
| 委任・検品・並行 worktree | `AGENTS.md`「Review and release boundaries」 | 節名をひな形に合わせ、親セッションの検品責務と並行時の専用 worktree/ブランチ、`subagent-delegation-tiers` Skill 準拠を追記。 |

### 既存で採用済み（変更不要）

5 文書分離（`AGENTS.md` / `CLAUDE.md` / `HANDOFF.agent.md` / 索引のみの `HANDOFF.md` /
本ファイル）、`HANDOFF.agent.md` の固定 schema と `C/A/U`、検証の真実性（skip を PASS に
しない、件数付き報告、compile/runtime/hardware の区別）、IRREV 前の明示承認（commit /
push / Release、外部サービス不変更）、秘密情報の扱い、保護対象パス、authoritative source
の明示。いずれも 2026-07-30 の初回ハンドオフ整備時に導入済み。

### 不採用（理由）

- ひな形の `Design`（抽象化・後方互換レイヤ・モジュール分割）と `Dependencies and prior art`
  （既存ライブラリ優先、型定義の確認）: 本リポジトリにソースコード・依存関係が存在しない。
  文面をそのまま置くと、判断の対象がない規則で `AGENTS.md` の上限を消費する。
  設計思想として意味を持つ部分は `Design priorities` と `Change scope` に集約した。
- `README.md` の要件（名称・setup・dev・test 等の再構成）: `README.md` は上流 Lzhikai 由来の
  資産で、`AGENTS.md`「Protected paths」により無断再生成の対象外。フォーク固有の入口は
  `Firmware_Setup/README.md` と `HANDOFF.md` が既に担っている。
- `LICENSE` / `PRIVACY.md` / `SECURITY.md` / `CREDIT.md` / `.env.example` / CI: 配布物・実行
  コード・秘密の受け渡し・自動テストがいずれも存在しない。儀式的な空ファイルは作らない。
  ライセンスは上流の判断に属し、本フォークからは決めない。
- `codex/project-bootstrap` などのブランチ命名規約: 既存運用は `docs/<topic>` 形式
  （例 `docs/nozzle-z-offset-investigation`）で機能している。提唱に合わせる利益がない。
- 「質問は一度に最大 3 問」「SAFE な仮決定」などのセッション運用方針: エージェントの振る舞い
  規則であり、リポジトリへ永続化すべき事実ではない。
- `.gitignore` 新規作成: 提唱されているが、`Thumbs.db` は既に追跡済みで無視しても外れない。
  かつ `AGENTS.md` で user-owned と宣言している。実施するなら独立した作業として扱う。

**先行ハンドオフ**: なし。本日時点で `AGENTS.md` / `CLAUDE.md` / `HANDOFF*.md` / `docs/` は
いずれも存在せず、退避すべき既存記述はなかった。

### この時点の Git 状態

- branch: `main`（`origin/main` を追跡）
- HEAD: `2dccfff Correction content`
- worktree: `Firmware_Setup/` のみ未追跡。他はクリーン
- remote: `origin` = https://github.com/Kie610/SIBOOR-Voron-Trident-June.git のみ。
  上流 `Lzhikai/...` は未登録

### この時点で行った作業

1. リポジトリ全体を調査し、ビルド系を持たない資産リポジトリであることを確認した。
2. 上流 Release を GitHub API で列挙し、`CB2-1017.img.xz` が
   Release V1.0.2 (`2024-1017`, 2024-10-17, 1.42GB) の添付バイナリであること、
   本リポジトリのファイルからは生成できないことを確認した。
3. 一次情報（SIBOOR docs / BTT Wiki / Cartographer docs / Dr. Klipper Wiki）を収集し、
   `Firmware_Setup/` として手順書・ナレッジ・参考資料を新規作成した。

### 調査で確定した主要事実（当時の根拠つき）

| 事実 | 根拠 |
| --- | --- |
| CB2 は eMMC 32GB を内蔵し、SD と二重に OS が入ると意図しない方が起動する | BTT CB2 Wiki "Precautions" |
| `minimal` イメージは root のみで、初回起動時にコンソールでユーザ作成を促す | BTT CB2 README / Dr. Klipper Wiki |
| RKDevTool は `.xz` を直接書き込めない（`.img` に展開が必要） | BTT CB2 Wiki "Flashing the System" |
| eMMC 直書きすると `system.cfg` を PC から編集できず WiFi 設定手段が無くなる | BTT CB2 Wiki 同上 |
| M8P は `USB to CAN bus bridge` でビルドしないと `can0` が生えない | Dr. Klipper Wiki / printer.cfg の `canbus_interface: can0` |
| CAN ビットレートは 1000000 | Cartographer 公式ファーム名 `Survey_Cartographer_CAN_1000000_8kib_offset.bin` |
| UUID は「未割り当ての CAN デバイス」のみ列挙されるため 1 台ずつ接続して取得する | SIBOOR Initial Startup (Dec/05) |
| 画面は BTT HDMI5（HDMI 接続）。`overlays=hdmi` / `ks_src` で指定 | SIBOOR BOM / BTT CB2 Wiki |

### 未解決のまま引き継いだ事項

- U1: 実機での焼き込み・起動・CAN 通信を一切実行していない（すべて文献調査ベース）
- U2: `CB2-1017.img` を展開していないため、can0 設定の同梱有無が未確認
- U3: `ks_src` の実値（`HDMI-1` / `HDMI-A-1`）が未確認
- U4: 上流リポジトリが git remote 未登録で、上流差分を取得していない

### 補足（当時のユーザー報告）

過去に手順を調べながら自力で焼き込みを試みた際、

- 起動時に Armbian の画面が出てしまった
- CAN の UUID が取得できなかった

という 2 件の不具合に遭遇している。本調査ではこの 2 件について原因候補を整理し、
`Firmware_Setup/02_knowledge/tr_armbian_console.md` と
`Firmware_Setup/02_knowledge/tr_can_uuid.md` に切り分け手順としてまとめた。
**ただし実機での再現・解消は未検証**であり、原因特定は文献に基づく推定である。
