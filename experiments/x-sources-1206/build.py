"""Build the blind sample for the X-aggregator source review (2026-12-06).
Run from repo root: python3 -I experiments/x-sources-1206/build.py
Reads raw/*.txt (post links copied from each site with the built-in browser), raw/aihot-p*.json (AIHOT open API),
raw/hn-xcom-7d.json (HN Algolia, url contains x.com), runs/2026-12-06/merged.json (control).
Fetches post text from api.fxtwitter.com (public, no login) and writes sample.json, key.json, prompt.md, stats.json."""
import json, os, random, re, time, urllib.request, collections

D = os.path.dirname(os.path.abspath(__file__))
R = os.path.join(D, 'raw')
ROOT = os.path.dirname(os.path.dirname(D))
PER_SOURCE = 8
SEED = 1206
WINDOW_START = '2026-12-04T00:00:00Z'   # AIHOT items before this are out of window

def tid(url):
    m = re.search(r'(?:x|twitter)\.com/[^/]+/status/(\d+)', url or '')
    return m.group(1) if m else None

# Ledger: every tweet id and key already recorded counts as seen.
seen_keys, seen_tids = set(), set()
for line in open(os.path.join(ROOT, 'ledger.jsonl'), encoding='utf8'):
    if not line.strip():
        continue
    row = json.loads(line)
    seen_keys.add(row.get('key', ''))
    t = tid(row.get('url', '')) or tid('https://' + row.get('key', ''))
    if t:
        seen_tids.add(t)

pools = collections.OrderedDict()
def txt(name):
    return [{'url': u.strip()} for u in open(os.path.join(R, name), encoding='utf8') if u.strip()]
pools['SoPilot AI 7d'] = txt('sopilot-7d-ai.txt')
pools['xfeed hot'] = txt('xfeed-hot.txt')
pools['X榜单 AI 12h'] = txt('xbangdan-ai-12h.txt')
pools['XHunt cn AI 24h'] = txt('xhunt-cn-24h-ai.txt')
pools['推楼1号 home'] = txt('tl1-home.txt')

aihot = []
for p in ('aihot-p1.json', 'aihot-p2.json'):
    for x in json.load(open(os.path.join(R, p), encoding='utf8'))['items']:
        if x['publishedAt'] >= WINDOW_START:
            aihot.append({'url': x['links'].get('original') or x['links']['aihot'], 'title': x.get('originalTitle') or x['title']})
pools['AIHOT'] = aihot

hn = [h for h in json.load(open(os.path.join(R, 'hn-xcom-7d.json'), encoding='utf8'))['hits'] if tid(h.get('url'))]
pools['HN x.com 7d'] = [{'url': h['url'].split('?')[0], 'title': h['title']} for h in hn]

merged = json.load(open(os.path.join(ROOT, 'runs/2026-12-06/merged.json'), encoding='utf8'))['leads']
top = [l for l in merged if not l['Known']][:12]
pools['现有流程前12'] = [{'url': l['Project'] or l['Url'], 'title': re.sub(r'^Show HN:\s*|\s*\[\d+[^\]]*\]$', '', l['Title']), 'key': l['Key']} for l in top]

for items in pools.values():
    for it in items:
        it['tid'] = tid(it['url'])

# Stats on full pools.
stats = {}
tid_sources = collections.defaultdict(set)
for s, items in pools.items():
    for it in items:
        if it['tid']:
            tid_sources[it['tid']].add(s)
for s, items in pools.items():
    tids = [it['tid'] for it in items if it['tid']]
    stats[s] = {
        'pool': len(items),
        'x_posts': len(tids),
        'seen_in_ledger': sum(t in seen_tids for t in tids) + sum(it.get('key') in seen_keys for it in items if not it['tid']),
        'shared_with_other_sources': sum(len(tid_sources[t]) > 1 for t in tids),
    }

rng = random.Random(SEED)
sample = []
by_tid = {}
for s, items in pools.items():
    fresh = [it for it in items if not (it['tid'] and it['tid'] in seen_tids) and it.get('key') not in seen_keys]
    pick = rng.sample(fresh, min(PER_SOURCE, len(fresh)))
    for it in pick:
        if it['tid'] and it['tid'] in by_tid:
            by_tid[it['tid']]['sources'].append(s)
            continue
        row = dict(it, sources=[s])
        sample.append(row)
        if it['tid']:
            by_tid[it['tid']] = row

def fx(t):
    for attempt in range(3):
        try:
            req = urllib.request.Request(f'https://api.fxtwitter.com/status/{t}', headers={'User-Agent': 'aaa-source-review'})
            return json.load(urllib.request.urlopen(req, timeout=20)).get('tweet')
        except Exception as e:
            err = str(e)
            time.sleep(2)
    return {'error': err}

for row in sample:
    if row['tid']:
        tw = fx(row['tid'])
        if tw and 'error' not in tw:
            text = tw.get('text') or ''
            if tw.get('article'):
                text = (tw['article'].get('title') or '') + '\n' + text
            if tw.get('quote'):
                text += '\n[引用] ' + (tw['quote'].get('text') or '')[:300]
            row.update(author=tw['author']['screen_name'], created=tw.get('created_at'), text=text,
                       views=tw.get('views'), likes=tw.get('likes'))
        else:
            row['text'] = '(正文取不到：' + str((tw or {}).get('error')) + ')'
        time.sleep(0.4)

rng.shuffle(sample)
for i, row in enumerate(sample, 1):
    row['id'] = f'X{i:02d}'
json.dump(sample, open(os.path.join(D, 'key.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=1)
json.dump(stats, open(os.path.join(D, 'stats.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=1)

lines = []
for row in sample:
    lines.append(f"- {row['id']}：{row['url']}")
    if row['tid']:
        body = re.sub(r'\s+', ' ', row.get('text', ''))[:700]
        lines.append(f"  X 帖子 @{row.get('author','?')}，{row.get('created','?')}：{body}")
    else:
        lines.append(f"  标题：{row['title']}")
head = open(os.path.join(D, 'prompt-head.md'), encoding='utf8').read().replace('{N}', str(len(sample)))
open(os.path.join(D, 'prompt.md'), 'w', encoding='utf8').write(head + '\n'.join(lines) + '\n')
print(json.dumps(stats, ensure_ascii=False, indent=1))
print('sample', len(sample), collections.Counter(s for r in sample for s in r['sources']))
