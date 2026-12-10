# Obsidian テーマ開発の約束（AI・人間 共通）

## 着手前
- まず `SPEC.md`（注文書）を読み、名前・配色・用途を把握してから書く。検証ノートは `test/KitchenSink.md` を使う。
- 配布物は `theme.css` 単体。他ファイルに CSS を分割しない（`@import` も不可）。

## アプデ崩壊の防止
- 400 種以上ある公式 CSS 変数（`--background-primary`, `--text-normal`, `--interactive-accent` 等のセマンティック変数）の上書きを最優先にする。変数で届かない時だけセレクタを書く。
- 深い DOM セレクタ（`.a > .b > .c > .d`）や `.svelte-*`・`.cm-s-obsidian .cm-line span[class*=...]` 等の自動生成・内部実装クラスへの指定は禁止。

## スコープの統一
- 共通変数は `body { ... }` に置く。配色切替は `.theme-dark { ... }` / `.theme-light { ... }` に置く。`:root` は乱用しない。

## 日本語環境の保護
- 日本語フォントの Base64 埋め込みは禁止（容量肥大化）。ローカルフォントと同名の `@font-face` 定義も禁止。
- 欧文フォントを指定する時も `font-family` の末尾に `var(--font-interface-theme)` や `var(--default-font)`・`system-ui`・`sans-serif` を残し、OS 標準の日本語システムフォントへ自然にフォールバックさせる。日本語の行間（`--line-height-normal`）や太字（`--bold-weight`）が潰れないか必ず見る。

## ビュー間のズレと UI 汚染の防止
- 編集（Live Preview / CM6: `.cm-*`, `--font-text-size` 等）と閲覧（Reading View: `.markdown-preview-view`）の両方で破綻しない変数を使い、片方だけ直さない。
- 方眼・罫線などの背景装飾はノート本文領域（`.markdown-source-view`, `.markdown-preview-view`）のみに限定し、設定モーダル・サイドバー・コマンドパレット・Bases 表に透けさせない。

## 視認性の担保
- ダーク／ライト両対応が原則。本文（`--text-normal` と `--background-primary`）のコントラスト比は WCAG 4.5:1 以上。
- テキスト選択範囲（`--text-selection`）と検索ハイライト（`--text-highlight-bg`）が背景に埋もれない色にする。

## 完了条件
- コードを書いただけで完了としない。`npm run lint` エラー 0 件（warning も 0）と、`npm run check` の Obsidian CLI スクリーンショット目視確認の両方を通してから報告する。
- 並列開発時はスクショのみロックで直列化される（`npm run check` 内部）。lint は並列可。`OBSIDIAN_VAULT` には開発用 Vault 名のみ渡し、本番 Vault 名（`Evergreens` / `株式会社Levers`）は絶対に渡さない。

## ワンコマンド公開準備
- 「リリースして」「公開準備して」と言われたら、人間にコマンドを打たせず AI が `npm run release`（事前テストは `npm run release -- --dry-run`）を実行する。
- `release.sh` は 検査（名前規約・公式一覧重複・lint）→ 512×288 スクショ＆README/LICENSE 整備 → バージョン整合＆タグ push → GitHub Release 本公開化 → 提出用 4 項目コピペシート出力 まで自動で終える。終わったらそのシートを添えて完了報告する。
