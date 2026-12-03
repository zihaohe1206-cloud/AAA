---
name: xhs-reader
description: "Search Xiaohongshu (小红书/RED) notes and read a note's full text through a local read-only xiaohongshu-mcp service with the user's own login, shared by every agent on this machine (Claude, Codex, agy, heartbeat). Returns note id, title, author, likes, collects and link; detail returns the body. macOS arm64 only for now. Use when the user asks to search or read 小红书 notes, wants word-of-mouth or experience posts (travel, food, products), or another skill needs Xiaohongshu as a source."
---

# Xiaohongshu reader

One script: `pwsh tools/xhs/xhs.ps1`. Run it from the repo root. Each query starts the local server on 127.0.0.1:18060 if it is not running (about 8 s cold, about 5 s warm).

The server runs xpzouying/xiaohongshu-mcp v2.8.0. Its binaries, the bundled browser (367 MB), the login cookies and the API token all stay in `tools/xhs/{bin,home,data}`, which is git-ignored. Setup history: [RESULT](../../../experiments/travel-planner/RESULT.md).

## Use

```bash
pwsh tools/xhs/xhs.ps1 -Status                          # logged in? prints the account name
pwsh tools/xhs/xhs.ps1 -Search '深圳 糖水' -Limit 6       # JSON: id, xsec_token, title, author, likes, collects, url
pwsh tools/xhs/xhs.ps1 -FeedId <id> -XsecToken <token>  # note body, publish date, comments
```

- Read the body before quoting a note. Titles and likes alone are not evidence.
- Notes carry a date; check the date before treating a shop or price as current.
- Separate first-hand experience from ads and outdated posts.
- One search returns about 20 notes. The script trims them to `-Limit`.
- Run searches one at a time: they share one browser.
- Inside Claude Code's sandboxed Bash, the server dies when the command ends. Put several queries in one script or one command when you need speed.
- Quote at most short phrases from notes in anything published. Never write the user's account name, cookies or the token into the repo.

## Errors (first word of the message)

| Code | Meaning | What to do |
|---|---|---|
| `NETWORK_DOWN` | Xiaohongshu unreachable (TLS reset or connection closed) | The user's proxy or VPN mode changed. Tell them, and stop retrying. |
| `NOT_LOGGED_IN` | No cookies, or they expired | Ask the user to run `pwsh tools/xhs/xhs.ps1 -Login` in their own terminal and scan the QR code. Never handle the QR code or cookies yourself. |
| `SERVER_FAILED` | Server would not start, or a tool returned an error | Read `tools/xhs/data/server.err`, then `-Stop` and retry once. |
| `UNSUPPORTED_PLATFORM` | Not on macOS | Windows needs the windows-amd64 release; see [DEPENDENCIES](../../../DEPENDENCIES.md). |

## Limits

- Read-only by design. Only `check_login_status`, `search_feeds` and `get_feed_detail` are wrapped.
  - The server also exposes publish, comment and like endpoints on 127.0.0.1. They are guarded only by the token and the localhost bind.
  - Never call those endpoints.
- `-Stop` stops the server. It holds about 300 MB of RAM while it runs.
