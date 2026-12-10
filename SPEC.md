# テーマ仕様書（SPEC）— 注文書

AI はこのファイルを読んでから `theme.css` を書く。人間は **右側の列だけ** を書き換えれば開発を始められる（初期値はサンプル記入例）。

## 1. 基本

| 項目 | 値（ここを書く） |
|---|---|
| テーマ名 | Kitsune Ink <!-- "Obsidian" / "Theme" を含めない。公式一覧と重複不可。manifest.json の name と同じにする --> |
| 用途・世界観 | 夜の執筆と読書のための、墨と和紙をイメージした静かな配色。装飾は最小限で、長文の日本語が読みやすいこと。 |
| 対応モード | dark and light <!-- 原則 dark and light。片方のみにする時は理由を添える --> |
| 作者 | Your Name <!-- manifest.json の author と同じにする --> |

## 2. 主要カラー（HEX）

| 役割 | 変数 | ダーク | ライト |
|---|---|---|---|
| 背景（ノート本文） | `--background-primary` | `#1b1a17` | `#f7f3ea` |
| 背景（サイドバー・設定） | `--background-secondary` | `#15140f` | `#efe9dc` |
| 本文テキスト | `--text-normal` | `#e8e2d2` | `#2a2520` |
| 補助テキスト | `--text-muted` | `#a39a86` | `#6b625a` |
| アクセント | `--interactive-accent` / `--text-accent` | `#d9793a` | `#b8561d` |
| テキスト選択範囲 | `--text-selection` | `#d9793a59` | `#b8561d40` |
| 検索ハイライト | `--text-highlight-bg` | `#ffd00059` | `#ffd00073` |

本文のコントラスト比（本文テキスト × 背景）は WCAG 4.5:1 以上を保つ。

## 3. 部位ごとの特徴

| 部位 | 特徴（ここを書く） |
|---|---|
| 見出し | H1 だけ少し大きくセリフ寄り。H2〜H6 は本文フォントのまま、太さと色（`--h2-color` 等）で差を付ける |
| コールアウト | 角丸なし。左の帯だけ色を付け、背景は `--background-secondary` に寄せる |
| タグ | 下線なしの小さなピル型。色はアクセントの薄め |
| 背景（ノート本文領域のみ） | 淡い横罫線。`.markdown-source-view` / `.markdown-preview-view` 限定で、設定・サイドバー・パレットには出さない |

## 4. 規約（再掲・変更不可）

- 深い DOM セレクタ・`.svelte-*`、`!important`、`:has()`、色名直書きは禁止（`npm run lint` で止まる）。
- 日本語フォントの Base64 埋め込み禁止。`font-family` の末尾はシステムフォント（`var(--default-font)` 等）に戻す。
- 詳しい約束は `AGENTS.md`、検証ノートは `test/KitchenSink.md`。
