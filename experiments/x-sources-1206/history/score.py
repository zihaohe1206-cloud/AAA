"""Unblind the history comparison. Run from repo root: python3 -I experiments/x-sources-1206/history/score.py"""
import json, os
D = os.path.dirname(os.path.abspath(__file__))
key = {x['id']: x for x in json.load(open(os.path.join(D, 'key.json'), encoding='utf8'))}
judges = {}
for j in ('agy', 'claude', 'sonnet'):
    p = os.path.join(D, j, 'triage.json')
    if os.path.exists(p):
        judges[j] = {x['id']: x for x in json.load(open(p, encoding='utf8'))}
print('| 来源 | 抽样 | ' + ' | '.join(f'{j} 均分 / 2 分 / 0 分' for j in judges) + ' | 两家都 ≥1 | 两家都 2 |')
print('| --- | ---: | ' + ' | '.join('---' for _ in judges) + ' | ---: | ---: |')
for pool in ('现有流程前12', 'AIHOT', 'xfeed'):
    ids = [i for i, x in key.items() if x['pool'] == pool]
    cells = []
    for j, r in judges.items():
        sc = [r[i]['score'] for i in ids if i in r]
        cells.append(f"{sum(sc)/len(sc):.2f} / {sc.count(2)} / {sc.count(0)}" if sc else 'n/a')
    both1 = sum(all(r.get(i, {}).get('score', 0) >= 1 for r in judges.values()) for i in ids)
    both2 = sum(all(r.get(i, {}).get('score', 0) == 2 for r in judges.values()) for i in ids)
    print(f'| {pool} | {len(ids)} | ' + ' | '.join(cells) + f' | {both1} | {both2} |')
if len(judges) == 2:
    (na, a), (nb, b) = judges.items()
    ids = sorted(set(a) & set(b))
    print(f"\n一致 {sum(a[i]['score'] == b[i]['score'] for i in ids)}/{len(ids)}，相反 {sum(abs(a[i]['score'] - b[i]['score']) == 2 for i in ids)}；缺 id：{na} {len(key)-len(a)}，{nb} {len(key)-len(b)}")
print('\n任一家 2 分：')
for i, x in sorted(key.items()):
    s = {j: r[i]['score'] for j, r in judges.items() if i in r}
    if s and max(s.values()) == 2:
        print(f"  {i} [{x['pool']}] {s} {x['url'][:70]}")
        for j, r in judges.items():
            print(f"      {j}: {r[i]['note'][:120]}")
