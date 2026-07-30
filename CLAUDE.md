@AGENTS.md

<!-- CLAUDE-SPECIFIC:START -->

## Claude Code 固有の運用

- 環境は Windows 11 / PowerShell が主。Bash ツールも使えるが構文を混ぜない。
- Python は Windows 側のものが動くため、Bash ツールから渡すパスは `C:/...` 形式にする
  （`/c/...` 形式は Python に渡すと解決できない）。
- SIBOOR ドキュメントは URL 末尾に `.md` を付けると Markdown 版が取れる。
  WebFetch は要約されるため、原文が必要なときは `curl -sL <url>.md` でファイルに落として Read する。
- 大きな画像（配線図）は Read ツールで直接読める。BOM や部品構成の確認に使う。
- コミット・push はユーザーの明示指示があるまで実行しない。

<!-- CLAUDE-SPECIFIC:END -->
