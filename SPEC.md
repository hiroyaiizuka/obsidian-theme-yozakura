# テーマ仕様書（SPEC）— 注文書

AI はこのファイルを読んでから `theme.css` を書く。人間は **右側の列だけ** を書き換えれば開発を始められる（Yozakura / 夜桜 仕様）。

## 1. 基本

| 項目 | 値（ここを書く） |
|---|---|
| テーマ名 | Yozakura <!-- "Obsidian" / "Theme" を含めない。公式一覧と重複不可。manifest.json の name と同じにする --> |
| 用途・世界観 | 深い夜色・深紫の静寂に浮かぶ桜色のアクセント（ライトは淡い桜霞の白地に紅梅色のアクセント）。背景柄は敷かず、明朝体の見出しと月明かりの青（H2）・桜色の対比で美しく長文を読める画面。 |
| 対応モード | dark and light <!-- 原則 dark and light。片方のみにする時は理由を添える --> |
| 作者 | Hiroya Iizuka <!-- manifest.json の author と同じにする --> |

## 2. 主要カラー（HEX）

| 役割 | 変数 | ダーク | ライト |
|---|---|---|---|
| 背景（ノート本文） | `--background-primary` | `#1d1720` | `#fbf6f7` |
| 背景（サイドバー・設定） | `--background-secondary` | `#171219` | `#f3eaed` |
| 本文テキスト | `--text-normal` | `#f1e9ed` | `#2b2227` |
| 補助テキスト | `--text-muted` | `#b4a3af` | `#6e5f67` |
| アクセント | `--interactive-accent` / `--text-accent` | `#f4aac6` | `#a8325f` |
| テキスト選択範囲 | `--text-selection` | `#f4aac640` | `#a8325f33` |
| 検索ハイライト | `--text-highlight-bg` | `#f4aac640` | `#f6b8cf80` |

本文のコントラスト比（本文テキスト × 背景）は WCAG 4.5:1 以上を保つ。

### 拡張カラー（詳細トークン）

| 役割 | 変数 | ダーク（`.theme-dark`） | ライト（`.theme-light`） |
|---|---|---|---|
| 背景（本文・補助面） | `--background-primary-alt` | `#171219` | `#f3eaed` |
| 背景（サイドバー・補助面） | `--background-secondary-alt` | `#171219` | `#f3eaed` |
| 罫線・ボーダー | `--background-modifier-border` | `#34293a` | `#e2d3d8` |
| 見出し H1 色 | `--h1-color` | `#f8d9e5` | `#2b2227` |
| 見出し H2 色（月明かりの青） | `--h2-color` | `#a3caf2` | `#2a62a0` |
| 内部リンク色 | `--link-color` | `#f4aac6` | `#a8325f` |
| 外部リンク色 | `--link-external-color` | `#f4aac6` | `#a8325f` |
| タグ文字色 | `--tag-color` | `#f4aac6` | `#a8325f` |
| タグ背景色 | `--tag-background` | `#3a2533` | `#f8e1ea` |
| 引用ボーダー色 | `--blockquote-border-color` | `#f4aac6` | `#a8325f` |
| チェックボックス色 | `--checkbox-color` | `#f4aac6` | `#a8325f` |
| コード背景色 | `--code-background` | `#171219` | `#f3eaed` |
| コード：キーワード | `--code-keyword` | `#f291b6` | `#a8325f` |
| コード：文字列 | `--code-string` | `#bbe0a3` | `#43702a` |
| コード：関数 | `--code-function` | `#a3caf2` | `#2a62a0` |
| コード：コメント | `--code-comment` | `#8f7e8b` | `#8a7a82` |

### コールアウト種別カラー

| 種別（`data-callout`） | ダーク（`.theme-dark`） | ライト（`.theme-light`） |
|---|---|---|
| `note` | `--callout-color: #f4aac6` | `--callout-color: #a8325f` / `--callout-title-color: #a0305a` |
| `tip` | `--callout-color: #bbe0a3` | `--callout-color: #43702a` / `--callout-title-color: #3c6526` |
| `warning` | `--callout-color: #f2c27a` | `--callout-color: #955300` / `--callout-title-color: #8e4f00` |
| `question` | `--callout-color: #f291b6` | `--callout-color: #a8325f` / `--callout-title-color: #a0305a` |

## 3. 部位ごとの特徴

| 部位 | 特徴（ここを書く） |
|---|---|
| 見出し | H1・H2 は明朝体（`--h1-font` / `--h2-font`: `"Shippori Mincho", "Hiragino Mincho ProN", serif`、末尾にシステムフォントへ自然にフォールバック）かつ太字（`--h1-weight: 700` / `--h2-weight: 700`）。H1 は淡い桜白（ダーク `#f8d9e5`）／深い墨紫（ライト `#2b2227`）、H2 は月明かりの青（ダーク `#a3caf2`／ライト `#2a62a0`）で桜色アクセントと対比させる |
| コールアウト | 大きめの角丸（`--callout-radius: 14px`）とゆとりのある余白（`--callout-padding: 12px 16px`）。`note` / `tip` / `warning` / `question` ごとに `--callout-color`（ライトは `--callout-title-color` も併用）を割り当てる |
| タグ | ピル型（`--tag-radius: 999px`）。桜色文字＋深紫背景（ダーク: `#f4aac6` / `#3a2533`）、紅梅色文字＋淡桜背景（ライト: `#a8325f` / `#f8e1ea`） |
| 引用・チェックボックス・リンク | アクセント色（ダーク `#f4aac6`／ライト `#a8325f`）で統一し、`--blockquote-border-color`・`--checkbox-color`・`--link-color`・`--link-external-color` に反映する |
| コードブロック | サイドバーと同系色の背景（`--code-background`: ダーク `#171219`／ライト `#f3eaed`）に、桜・若葉・月光青・霞灰のシンタックスカラー（`--code-keyword` / `--code-string` / `--code-function` / `--code-comment`）を配色する |
| 背景（ノート本文領域のみ） | 背景柄・罫線・方眼は敷かず、無地の深い夜色（ダーク `#1d1720`）／淡い桜霞の白地（ライト `#fbf6f7`）で静謐さと長文可読性を保つ |

### 共通タイポグラフィ・形状変数（`body`）

- `--h1-font`: `"Shippori Mincho", "Hiragino Mincho ProN", serif`
- `--h2-font`: `"Shippori Mincho", "Hiragino Mincho ProN", serif`
- `--h1-weight`: `700`
- `--h2-weight`: `700`
- `--callout-radius`: `14px`
- `--callout-padding`: `12px 16px`
- `--tag-radius`: `999px`

## 4. 規約（再掲・変更不可）

- 深い DOM セレクタ・`.svelte-*`、`!important`、`:has()`、色名直書きは禁止（`npm run lint` で止まる）。
- 日本語フォントの Base64 埋め込み禁止。`font-family` の末尾はシステムフォント（`var(--default-font)` 等）に戻す。
- 詳しい約束は `AGENTS.md`、検証ノートは `test/KitchenSink.md`。
