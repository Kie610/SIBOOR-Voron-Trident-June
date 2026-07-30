# Handoff history

新しいものが上。`HANDOFF.agent.md` を短縮・置換する前に、旧内容の要点をここへ退避すること。

---

## 2026-07-30 — 初回ハンドオフ作成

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
