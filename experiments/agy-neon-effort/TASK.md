You are in an empty working directory. Write a single file `canon.mjs` (Node.js ESM, no dependencies) that exports a function `canonicalKey(url)` returning a string key so that different links to the same work map to the same key. Rules, applied in this order:

1. Trim whitespace. If there is no scheme, assume `https://`. Treat `http` and `https` as the same; the key never contains the scheme.
2. Lowercase the host and drop a leading `www.` or `m.`. Drop default ports (:80, :443).
3. Drop the fragment (`#...`).
4. Remove query parameters whose name starts with `utm_` (case-insensitive) or is exactly one of `ref`, `ref_src`, `source`, `fbclid`, `gclid`, `si`. Sort the remaining parameters by name (stable for equal names). If none remain, omit the `?`.
5. Remove a trailing `/` from the path (but the root path is the empty string).
6. Site rules (these replace the generic result for matching hosts):
   - `arxiv.org`: `/abs/<id>`, `/pdf/<id>`, `/pdf/<id>.pdf`, `/html/<id>` where id looks like `2511.01234` optionally followed by `v<number>` → key `arxiv:<id without version>`.
   - `github.com`: `/<owner>/<repo>` followed by anything (`/tree/...`, `/blob/...`, `/issues`, `.git` suffix on repo) → key `github:<owner>/<repo>` lowercased, with `.git` removed. But `/<owner>/<repo>/releases/tag/<tag>` → `github:<owner>/<repo>@<tag>` (owner/repo lowercased, tag as-is). Paths with fewer than two segments use the generic rule.
   - `youtube.com/watch?v=<id>`, `youtu.be/<id>`, `youtube.com/shorts/<id>` → `youtube:<id>` (id case preserved, other params ignored).
   - `news.ycombinator.com/item?id=<n>` → `hn:<n>`.
   - `reddit.com` / `old.reddit.com`: `/r/<sub>/comments/<postid>/...` → `reddit:<postid>` (lowercase).
7. Otherwise the key is `<host><path>` plus `?<query>` if any query remains.

Never throw: for input that cannot be parsed as a URL at all, return the trimmed input lowercased.

When done, reply with one line: DONE. Do not write tests to this directory other than canon.mjs; you may test however you like.
