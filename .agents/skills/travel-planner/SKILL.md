---
name: travel-planner
description: "Plan a trip to one city down to the transport mode and minutes between each stop: arrival and return trains, where to stay, which sights, a timed day-by-day route checked leg by leg with Amap (Gaode) walking/transit/driving, and food picks per area from Xiaohongshu notes with shop locations verified on Amap. Writes private Markdown/JSON files under trips/ (git-ignored). Use when the user asks to plan a trip, itinerary or day route in a Chinese city, or says 旅游规划/行程/攻略/去X玩几天/怎么走/景点之间怎么去."
---

# Travel planner

Flow distilled from trialling megumi-ben/marco-polo.skill (commit 9969631a, no license, so nothing is copied) on a Guangzhou → Shenzhen 3-day trip on 2026-12-03. Evidence and lessons: [RESULT](../../../experiments/travel-planner/RESULT.md).

Tools:

- `node tools/travel/amap.mjs` — Amap Web Service API: POI search, walking, transit, driving, plus batch `pois` and `legs`. Throttled and retried for the free personal key. Run `check` first.
- The [xhs-reader](../xhs-reader/SKILL.md) skill — Xiaohongshu search and note text, for experience and word of mouth.
- Web search and official sites — opening hours, tickets, reservations, trains. These are facts that Xiaohongshu cannot settle.

## Before anything

1. `node tools/travel/amap.mjs check` and `pwsh tools/xhs/xhs.ps1 -Status`.
   - `NETWORK_DOWN`: Chinese sites unreachable, which usually means the user's proxy or VPN mode is wrong. Say so and stop; do not draft from empty results.
   - `NO_KEY` or `NOT_LOGGED_IN`: ask the user to fix it (they set the key in their shell profile, or scan the QR code). Never take the key in chat.
   - Missing one source: continue with the other, and say which conclusions lack it.
2. Output folder: `trips/<城市>-<N>日/` (git-ignored, because the repo is public). Trip content never goes into git. Only lessons about the method go to RESULT.
3. If the folder already exists, read `行程状态.md` and `行程数据.json` first. Do not re-ask what is recorded.

## Stages

Report each stage in chat with the default pick, the reason and at most 4 open questions. Do not just point at files. If the user says "you decide" (e.g. 先排完), pick visible assumptions, list them at the top of the day plan, and move on.

1. **Needs and big transport** → `大交通方案.md`, `行程状态.md`, `行程数据.json`, `费用跟踪.csv`.
   - Pin down the city, dates and weekday, nights, people, pace, must-go and no-go.
   - Pin down the departure station. Compare door-to-door time, first-day and last-day usable hours.
   - Fares and train numbers are reference values until checked on 12306.
2. **Where to stay** → `住宿区域候选.md`. Recommend 1–3 areas scored out of 10 on transport, nearness to sights, food and budget. Default to the area nearest the arrival station when days are short.
3. **Sights** → `景点清单.md`.
   - Widen first (15–25 candidates across types and areas), then narrow. Read 5–10 Xiaohongshu notes.
   - Give each candidate P0–P3, a stay length, the best time of day and weekly closures. Weekly closures drive which day it goes on.
4. **Route** → `每日行程.md` (only once stay and sights are chosen or assumed).
   - `amap.mjs pois` for every stop, the hotel and the stations. Check each returned name and address by eye.
   - Group stops by area into days. Put far areas on a full day, and keep the first and last day near the station and luggage.
   - `amap.mjs legs` on adjacent stops. It picks modes by straight-line distance: ≤800 m walk; 800–1500 m walk + transit; >1500 m transit + drive.
   - Trust the returned minutes, not the map. Measured: 6 km took 65 min by transit but 21 min by taxi; 1.3 km took 18 min on foot but 43 min by bus.
   - Time every row (sight, leg, meal, slack), add a "tired" fallback per day, then check:
     - closures and last entry;
     - arrival and departure margins (luggage, about 30–50 min before the train);
     - walking load;
     - cost.
5. **Food** → `美食推荐.md`. This can run in parallel once days have areas.
   - Search Xiaohongshu once per day-area (e.g. `<area> 美食 推荐`) and read the note text.
   - Prefer locals' comparisons over like counts; the most-hyped place was rated average by a 20-year local.
   - Separate 吃什么 (dishes) from 去哪吃 (shops). Group shops by the day-area they fit.
   - `amap.mjs pois` the shops. The first hit can be a different branch or shop (2 of 16 were wrong), so keep only shops whose address matches the note and mark the rest 待核验.
   - Write the best 2–3 into the matching meal slot of `每日行程.md`.
6. **Pages** (map / food / city card HTML) — optional. Not trialled here yet; marco-polo builds them with Amap JSAPI, which needs a separate JS key.

## Rules

- Xiaohongshu for experience; official sources for hours, tickets and reservations.
  - What could not be checked is listed as 待核验, never presented as free or needing no reservation.
  - Record the date of each source (note date, query date).
- Planning never books, buys or reserves anything.
- When the user changes something, record it in `行程状态.md` (version + date), redo only the affected legs, costs and files, and report the diff.
- Amap free personal quota (2026-12): 5,000 searches and 150k routing calls per month. A 3-day trip used about 150 calls.
