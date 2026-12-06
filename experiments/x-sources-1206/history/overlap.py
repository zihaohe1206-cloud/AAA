"""Overlap between what AIHOT / xfeed collected and what our own sampling saw, same window
(UTC 2026-12-01 13:38 to 2026-12-06 04:04). Run from repo root: python3 -I experiments/x-sources-1206/history/overlap.py
Writes pools.json (the three pools with keys) and prints coverage numbers."""
import json, os, re, glob, collections
from urllib.parse import urlsplit
D = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(D)))

def key(url):
    """Simplified tools/lead-key.ps1: repo, paper, tweet id, else host+path."""
    if not url:
        return None
    u = urlsplit(url.strip())
    host = (u.hostname or '').lower().removeprefix('www.')
    path = u.path.rstrip('/')
    m = re.match(r'/(?:abs|pdf|html|papers)/(\d{4}\.\d{4,5})', path)
    if host in ('arxiv.org', 'huggingface.co') and m:
        return 'paper:' + m.group(1)
    if host == 'github.com':
        parts = [p for p in path.split('/') if p]
        if len(parts) >= 2:
            return 'gh:' + (parts[0] + '/' + parts[1]).lower().removesuffix('.git')
    m = re.search(r'/status/(\d+)', path)
    if host in ('x.com', 'twitter.com', 'mobile.twitter.com') and m:
        return 'tweet:' + m.group(1)
    return host + path.lower()

# Our side: union of three days of merged.json, and the top 12 unseen per day (what the daily report draws from).
ours_all, ours_top = {}, {}
for day in ('2026-12-04', '2026-12-05', '2026-12-06'):
    leads = json.load(open(os.path.join(ROOT, 'runs', day, 'merged.json'), encoding='utf-8-sig'))['leads']
    for rank, l in enumerate(leads):
        ks = {key(l.get('Url')), key(l.get('Project'))} - {None}
        for k in ks:
            ours_all.setdefault(k, l)
    for l in [l for l in leads if not l['Known']][:12]:
        k = key(l.get('Project') or l.get('Url'))
        ours_top.setdefault(k, dict(l, day=day))

aihot = json.load(open(os.path.join(D, 'aihot-window.json'), encoding='utf8'))
aihot_pool = [{'key': key(x['links'].get('original') or x['links']['aihot']), 'url': x['links'].get('original') or x['links']['aihot'],
               'title': x.get('originalTitle') or x['title'], 'zh': x['title'], 'source': x['source']['name'], 'time': x['publishedAt']} for x in aihot]
t = open(os.path.join(D, 'xfeed-feed.xml'), encoding='utf8').read()
xfeed_pool = []
for it in re.findall(r'<item>(.*?)</item>', t, re.S):
    g = lambda tag: (re.search(f'<{tag}>(.*?)</{tag}>', it, re.S) or [None, ''])[1]
    xfeed_pool.append({'key': key(g('link')), 'url': g('link'), 'title': g('title'), 'desc': g('description'), 'time': g('pubDate')})

def cover(pool, name):
    ks = [p['key'] for p in pool]
    in_all = [k for k in ks if k in ours_all]
    in_top = [k for k in ks if k in ours_top]
    tw = sum(k.startswith('tweet:') for k in ks)
    print(f'{name}: {len(ks)} items ({tw} X posts); seen anywhere in our 3 days: {len(in_all)}; in our daily top-12s: {len(in_top)}')
    return set(in_all)
a_seen = cover(aihot_pool, 'AIHOT')
x_seen = cover(xfeed_pool, 'xfeed')
ax = {p['key'] for p in aihot_pool} & {p['key'] for p in xfeed_pool}
print(f'AIHOT and xfeed share {len(ax)} items')
tk = set(ours_top)
print(f'our top-12 union: {len(tk)}; also in AIHOT: {len(tk & {p["key"] for p in aihot_pool})}; also in xfeed: {len(tk & {p["key"] for p in xfeed_pool})}')
print('our sources for AIHOT items we also saw:', collections.Counter(s for k in a_seen for s in ours_all[k]['Sources']).most_common())
print('AIHOT original hosts:', collections.Counter(p['key'].split(':')[0] if ':' in p['key'] else p['key'].split('/')[0] for p in aihot_pool).most_common(8))
json.dump({'aihot': aihot_pool, 'xfeed': xfeed_pool,
           'ours_top': [{'key': k, 'url': v.get('Project') or v['Url'], 'title': v['Title'], 'sources': v['Sources'], 'day': v['day']} for k, v in ours_top.items()],
           'aihot_seen_by_us': sorted(a_seen), 'xfeed_seen_by_us': sorted(x_seen)},
          open(os.path.join(D, 'pools.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=1)
