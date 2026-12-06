"""Unblind the X-aggregator review. Run from repo root: python3 -I experiments/x-sources-1206/score.py
A post drawn for several sources counts for each of them."""
import json, os, collections
D = os.path.dirname(os.path.abspath(__file__))
key = {x['id']: x for x in json.load(open(os.path.join(D, 'key.json'), encoding='utf8'))}
stats = json.load(open(os.path.join(D, 'stats.json'), encoding='utf8'))
judges = {}
for j in ('agy', 'claude', 'sonnet'):
    p = os.path.join(D, j, 'triage.json')
    if os.path.exists(p):
        judges[j] = {x['id']: x for x in json.load(open(p, encoding='utf8'))}
order = list(stats)
print('| 来源 | 池子 | 抽样 | ' + ' | '.join(f'{j} 均分 / 2 分 / 0 分' for j in judges) + ' | 两家都 ≥1 |')
print('| --- | ---: | ---: | ' + ' | '.join('---' for _ in judges) + ' | ---: |')
for s in order:
    ids = [i for i, x in key.items() if s in x['sources']]
    cells = []
    for j, r in judges.items():
        sc = [r[i]['score'] for i in ids if i in r]
        cells.append(f"{sum(sc)/len(sc):.2f} / {sc.count(2)} / {sc.count(0)}" if sc else 'n/a')
    both = sum(all(r.get(i, {}).get('score', 0) >= 1 for r in judges.values()) for i in ids)
    print(f"| {s} | {stats[s]['pool']} | {len(ids)} | " + ' | '.join(cells) + f' | {both} |')
if len(judges) == 2:
    (na, a), (nb, b) = judges.items()
    ids = sorted(set(a) & set(b))
    same = sum(a[i]['score'] == b[i]['score'] for i in ids)
    opp = sum(abs(a[i]['score'] - b[i]['score']) == 2 for i in ids)
    print(f'\n一致 {same}/{len(ids)}，相反（0 对 2）{opp}/{len(ids)}；缺 id：{na} {len(key)-len(a)}，{nb} {len(key)-len(b)}')
print('\n任一家 ≥1：')
for i, x in sorted(key.items()):
    s = {j: r[i]['score'] for j, r in judges.items() if i in r}
    if s and max(s.values()) >= 1:
        label = x.get('author') and '@' + x['author'] or x.get('title', '')[:40]
        print(f"  {i} {'/'.join(x['sources'])} {s} {label} {x['url'][:60]}")
        for j, r in judges.items():
            if i in r:
                print(f"      {j}: {r[i]['note'][:110]}")
