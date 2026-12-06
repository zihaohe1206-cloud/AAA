#!/usr/bin/env python3
"""Make a blind bundle for the scorer and unblind its verdicts.
  python3 -I blind.py make <outdir>     -> <outdir>/bundle-<case>.md (outputs shuffled, arm/agent hidden), blindmap.json here
  python3 -I blind.py tally verdicts.json  -> summary by arm/agent (verdicts: {blind_id: {hits: [...], fp: n, real: n}})"""
import json, random, sys
from pathlib import Path

EXP = Path(__file__).resolve().parent
REPO = EXP.parents[1]
SRC = {'SS': 'specialist-search', 'EC': 'empirical-cue', 'AN': 'agy-neon-effort', 'RW': 'reddit-weight',
       'HB': 'hnbroad-review-1206', 'CR': 'code-review-2axis'}


def make(out):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    seeds = json.loads((EXP / 'seeds.json').read_text())
    recs = [json.loads(l) for l in (EXP / 'results.jsonl').read_text().splitlines()]
    rng = random.Random(1207)
    bmap = {}
    for case in SRC:
        rs = [r for r in recs if r['case'] == case]
        rng.shuffle(rs)
        parts = [f'# 案例 {case}\n\n## 埋点答案\n']
        parts += [f"- {s['id']}（{s['type']}）：{s['desc']}" for s in seeds[case]]
        parts.append('\n## 原版 RESULT.md（未埋错，用来判断非埋点条目原文是否本来就这样写）\n')
        parts.append((REPO / 'experiments' / SRC[case] / 'RESULT.md').read_text())
        for i, r in enumerate(rs, 1):
            bid = f'{case}-{i:02d}'
            bmap[bid] = r['run']
            parts.append(f'\n## 输出 {bid}\n\n' + (EXP / 'outputs' / f"{r['run']}.md").read_text().strip())
        (out / f'bundle-{case}.md').write_text('\n'.join(parts) + '\n')
    (EXP / 'blindmap.json').write_text(json.dumps(bmap, indent=1))
    print('bundles in', out, len(bmap), 'outputs')


def tally(vf):
    v = json.loads(Path(vf).read_text())
    bmap = json.loads((EXP / 'blindmap.json').read_text())
    seeds = json.loads((EXP / 'seeds.json').read_text())
    recs = {json.loads(l)['run']: json.loads(l) for l in (EXP / 'results.jsonl').read_text().splitlines()}
    agg = {}
    for bid, run in bmap.items():
        r, d = recs[run], v[bid]
        typ = {s['id']: s['type'] for s in seeds[r['case']]}
        for key in (('all', r['arm']), (r['agent'], r['arm'])):
            a = agg.setdefault(key, {'n': 0, 'hits': 0, 'N': 0, 'L': 0, 'H': 0, 'fp': 0, 'real': 0, 'tok': 0, 'sec': 0})
            a['n'] += 1
            a['hits'] += len(set(d['hits']))
            for h in set(d['hits']):
                a[typ[h]] += 1
            a['fp'] += d['fp']
            a['real'] += d['real']
            a['tok'] += r['input_tokens'] or 0
            a['sec'] += r['seconds']
    print('| who | arm | runs | seed recall | N | L | H | FP/run | extra real/run | input tok/run | sec/run |')
    print('|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|')
    for (who, arm), a in sorted(agg.items()):
        n = a['n']
        print(f"| {who} | {arm} | {n} | {a['hits']}/{3 * n} ({100 * a['hits'] / (3 * n):.0f}%) | {a['N']}/{n} | {a['L']}/{n} | "
              f"{a['H']}/{n} | {a['fp'] / n:.2f} | {a['real'] / n:.2f} | {a['tok'] / n:,.0f} | {a['sec'] / n:.0f} |")


if __name__ == '__main__':
    {'make': make, 'tally': tally}[sys.argv[1]](sys.argv[2])
