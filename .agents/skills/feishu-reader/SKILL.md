---
name: feishu-reader
description: "Read Feishu/Lark cloud docs and wiki pages (feishu.cn, larksuite.com, larkoffice.com links) as Markdown through the user's own Feishu Open Platform app, recursively following linked docs, or mirror a wiki subtree into an Obsidian vault with images, whiteboards and [[wikilinks]]. Python stdlib only, read-only scopes. Use when the user shares a Feishu or Lark link, asks to read, summarize, export or archive 飞书文档/飞书知识库/云文档, or wants a Feishu wiki in Obsidian."
---

# Feishu reader

Scripts live in `tools/feishu/` (moved in from the user's desktop on 2026-12-02; see `tools/feishu/README.md`). Run from the repo root with `python3 -I`.

## 1. Check login (never type credentials yourself)

```bash
test -f ~/.feishu_reader/token.json && echo logged-in
```

- Missing, or the export exits with `尚未登录` / `刷新令牌失败` / `令牌已过期`: ask the user to run `python3 tools/feishu/feishu_export.py login` themselves (it asks for the App ID/Secret of their Feishu Open Platform app and opens a browser for consent on `localhost:8765`). Do not read, print or copy files in `~/.feishu_reader/`.
- An access token lasts about 2 h; the script refreshes it automatically with the saved refresh token.

## 2. Read docs (the usual case)

```bash
python3 -I tools/feishu/feishu_export.py export "<link>" --depth 0 --out <scratchpad>/feishu
```

- Write output to your scratchpad, not the repo: the content is the user's or a third party's, and this repo is public. If the user wants to keep it, ask where.
- `--depth 0` reads just that page; raise it (default 2) to follow linked Feishu docs breadth-first. Each level can multiply pages, so start shallow and look at the link counts it prints.
- Output: one `<title>_<token8>.md` per doc, starting with `> 来源：<url>`, plus `_index.json` (url, title, file, depth, parent, links, status). Read `_index.json` first to see what was fetched and what failed.
- Converted: headings, lists, todos, code, quotes, tables, callouts (`> [!note]`), equations, doc mentions. Not converted: images and whiteboards stay as `<<IMG:token>>` / `<<BOARD:token>>` placeholders; sheets, bitable, mindnotes and files are listed with status `跳过` and their link only. Mentioned users become `@用户`.
- Failures per page are recorded as `失败：<path> -> code=... msg=...` and the run continues. A permission code usually means the user's account cannot open that doc, or the app lacks a scope; report it, do not retry blindly.

## 3. Mirror a wiki subtree into Obsidian (only when asked)

```bash
python3 -I tools/feishu/obsidian_export.py --vault <vault> --parent <parent node token> --roots <node token> [...] --domain <tenant>.feishu.cn
```

- Node tokens are the last path segment of `/wiki/<token>` links. `--parent` becomes the top folder; `--roots` are the child subtrees to include (kept in Feishu sidebar order as `NN 标题`).
- Downloads images and whiteboards to `<top>/assets/`, rewrites links between exported pages to `[[note|text]]`, and adds `aliases` + `feishu:` frontmatter. Always pass `--domain` for the wiki you export; the default is the one the user first used.
- It writes `tools/feishu/obsidian_report.json` (git-ignored) with page, image, board and link counts and errors. Check `errors` before telling the user it is done.
- The vault is outside this project: confirm the path with the user before writing there.

## Verified

2026-12-02, macOS, Python 3.9.6: one wiki page exported with `--depth 0` in 1.3 s using the saved token; the user's earlier desktop runs exported 25 docs recursively and 29 wiki pages / 48 whiteboards / 134 internal links to Obsidian with no errors. Not tested on Windows, Codex or agy.
