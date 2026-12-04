"""Unblind a 32-lead review: per-source mean score for each judge and agreement.
Run from repo root: python3 experiments/source-review-1204/score.py [subdir, e.g. broad]"""
import json, os, sys
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), *sys.argv[1:2])
key = {x['id']: x for x in json.load(open(os.path.join(d, 'key.json')))}
judges = {}
for j in ('agy', 'claude'):
    p = os.path.join(d, j, 'triage.json')
    if os.path.exists(p):
        judges[j] = {x['id']: x for x in json.load(open(p))}
srcs = sorted({x['Sources'][0] for x in key.values()}, key=lambda s: (s == 'Show HN', s))
print('| source | n | ' + ' | '.join(f'{j} mean / 2s / 0s' for j in judges) + ' |')
print('| --- | ---: | ' + ' | '.join('---' for _ in judges) + ' |')
for s in srcs:
    ids = [i for i, x in key.items() if x['Sources'][0] == s]
    cells = []
    for j, r in judges.items():
        sc = [r[i]['score'] for i in ids if i in r]
        cells.append(f"{sum(sc)/len(sc):.2f} / {sc.count(2)} / {sc.count(0)}" if sc else 'n/a')
    print(f'| {s} | {len(ids)} | ' + ' | '.join(cells) + ' |')
if len(judges) == 2:
    a, b = judges['agy'], judges['claude']
    ids = sorted(set(a) & set(b))
    same = sum(a[i]['score'] == b[i]['score'] for i in ids)
    opp = sum(abs(a[i]['score'] - b[i]['score']) == 2 for i in ids)
    print(f'\nagreement: exact {same}/{len(ids)}, opposite (0 vs 2) {opp}/{len(ids)}')
    for i in ids:
        if a[i]['score'] != b[i]['score']:
            print(f"  {i} [{key[i]['Sources'][0]}] agy {a[i]['score']} claude {b[i]['score']}: {key[i]['Title'][:70]}")
print('\nscore>=1 by either judge:')
for i, x in sorted(key.items()):
    s = [r[i]['score'] for r in judges.values() if i in r]
    if s and max(s) >= 1:
        print(f"  {i} [{x['Sources'][0]}] {s} {x['Title'][:80]}")
