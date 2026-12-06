"""Blind sample for the history comparison: 15 per pool from pools.json (AIHOT, xfeed, our top-12s), seed 1207.
Run from repo root after overlap.py: python3 -I experiments/x-sources-1206/history/build.py
X post text comes from api.fxtwitter.com (public, no login), as in ../build.py."""
import json, os, random, re, time, urllib.request
D = os.path.dirname(os.path.abspath(__file__))
pools = json.load(open(os.path.join(D, 'pools.json'), encoding='utf8'))
rng = random.Random(1207)
names = {'aihot': 'AIHOT', 'xfeed': 'xfeed', 'ours_top': '现有流程前12'}
sample = []
for p, label in names.items():
    for it in rng.sample(pools[p], min(15, len(pools[p]))):
        sample.append(dict(it, pool=label))

def fx(tid):
    for _ in range(3):
        try:
            req = urllib.request.Request(f'https://api.fxtwitter.com/status/{tid}', headers={'User-Agent': 'aaa-source-review'})
            return json.load(urllib.request.urlopen(req, timeout=20)).get('tweet')
        except Exception as e:
            err = str(e); time.sleep(2)
    return {'error': err}

for row in sample:
    if row['key'].startswith('tweet:'):
        tw = fx(row['key'][6:])
        if tw and 'error' not in tw:
            text = (tw.get('article') or {}).get('title', '') + '\n' + (tw.get('text') or '')
            if tw.get('quote'):
                text += '\n[引用] ' + (tw['quote'].get('text') or '')[:300]
            row.update(author=tw['author']['screen_name'], created=tw.get('created_at'), text=text.strip())
        else:
            row['text'] = '(正文取不到)'
        time.sleep(0.4)

rng.shuffle(sample)
lines = []
for i, row in enumerate(sample, 1):
    row['id'] = f'H{i:02d}'
    lines.append(f"- {row['id']}：{row['url']}")
    if row.get('text'):
        lines.append(f"  X 帖子 @{row.get('author', '?')}，{row.get('created', '?')}：" + re.sub(r'\s+', ' ', row['text'])[:700])
    else:
        # Our titles carry HN/Reddit markers like "[12]"; strip them so the pool is not obvious.
        lines.append('  标题：' + re.sub(r'^Show HN:\s*|\s*\[[^\]]*\]\s*$|^\[[^\]]+\]\s*', '', row['title']))
json.dump(sample, open(os.path.join(D, 'key.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=1)
head = open(os.path.join(os.path.dirname(D), 'prompt-head.md'), encoding='utf8').read().replace('{N}', str(len(sample)))
open(os.path.join(D, 'prompt.md'), 'w', encoding='utf8').write(head + '\n'.join(lines) + '\n')
print(len(sample), sum(1 for r in sample if r.get('text')), sum('取不到' in r.get('text', '') for r in sample))
