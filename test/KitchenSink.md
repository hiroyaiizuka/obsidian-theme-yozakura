---
tags: [kitchen-sink, テスト/検証, theme]
aliases: [KitchenSink, 全部入り検証ノート]
created: 2026-12-10
reviewed: false
priority: 3
rating: 4.5
---
# H1 見出し Heading 1 — 全部入り検証 Kitchen Sink
## H2 見出し Heading 2 ／ 日本語と English の混植
### H3 見出し Heading 3 — 数字 1234567890
#### H4 見出し Heading 4 — ABCdef あいう
##### H5 見出し Heading 5
###### H6 見出し Heading 6
本文です。日本語と English と 123 を混植し、**太字 Bold**、*斜体 Italic*、~~取消線 Strike~~、==ハイライト Highlight==、`インラインコード code()` を 1 行に収めます。内部リンク [[SPEC]] と [[KitchenSink|別名リンク]]、外部リンク [Obsidian](https://obsidian.md)、タグ #tag #日本語タグ #nested/子タグ も同じ段落に置き、行間と太字の潰れを見ます。

> 引用 Blockquote。日本語の行間と **強調** が潰れないか、左の帯の色が背景と区別できるか。

> [!note] ノート Note
> コールアウト本文。`code` と [[SPEC|リンク]] と **太字** の表示を確認。

> [!tip] ヒント Tip
> アイコン色・背景色が本文背景と区別できるか。

> [!warning] 警告 Warning
> テキスト選択範囲（ドラッグして確認）と検索ハイライトが背景に埋もれないか。

```css
body { --accent-h: 25; }
.theme-dark { --background-primary: #1b1a17; }
.theme-light { --background-primary: #f7f3ea; }
```

| 項目 Item | 値 Value | 備考 Note |
|---|---:|---|
| 背景 Background | `#1b1a17` | ダーク Dark |
| 本文 Text | `#e8e2d2` | コントラスト比 4.5:1 以上 |
| アクセント Accent | `#d9793a` | リンク・ボタン共通 |

- [ ] 未完了タスク Todo（チェックボックスの枠線と余白）
- [x] 完了タスク Done（取消線と色）
- 箇条書き Bullet 日本語 English 123
	- ネスト Nested **太字** と `code` と [[SPEC]]
1. 番号リスト Ordered 一番目
2. 二番目 Second — 数字の幅と行頭揃え
---
最終行 End. 水平線の上下余白と、ノート下端までの距離を見る。
