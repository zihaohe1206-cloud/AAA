#!/usr/bin/env python3
"""Summarise results.jsonl per PREREG.md: per-task medians (both agents pooled), the pre-registered
comparisons, check pass rates, tokens, and which files were read. Usage: python3 -I score.py"""
import json, statistics as st
from collections import defaultdict, Counter
from pathlib import Path

EXP = Path(__file__).resolve().parent
rows = [json.loads(l) for l in open(EXP / 'results.jsonl')]
bad = [r for r in rows if 'error' in r or r.get('rc') not in (0,)]
ok = [r for r in rows if 'error' not in r]
print(f'runs {len(rows)}, errors/nonzero rc {len(bad)}')
for r in bad:
    print('  ', r['agent'], r['cond'], r['task'], r['rep'], r.get('rc'), r.get('error', ''))

by = defaultdict(list)
for r in ok:
    by[(r['task'], r['cond'])].append(r)
    by[(r['task'], r['cond'], r['agent'])].append(r)

print('\n| 题 | 条件 | 两家中位数 | Claude 3 次 | agy 3 次 | 平均输入 token |')
print('| --- | --- | ---: | --- | --- | ---: |')
for t in ('T1', 'T2', 'T3', 'T4'):
    for c in ('A', 'B', 'C'):
        rs = by[(t, c)]
        if not rs:
            continue
        sc = lambda a: ','.join(str(x['score']) for x in sorted(by[(t, c, a)], key=lambda x: x['rep']))
        tok = [x['in_tok'] for x in rs if x.get('in_tok')]
        print(f"| {t} | {c} | {st.median(x['score'] for x in rs)}/{rs[0]['max']} | {sc('claude')} | {sc('agy')} | {round(st.mean(tok)) if tok else '-'} |")

print('\n预注册比较（大组中位数 - 小组中位数，>=1 保留）:')
for t, big, small in (('T1', 'A', 'B'), ('T4', 'A', 'B'), ('T3', 'B', 'C')):
    mb = st.median(x['score'] for x in by[(t, big)])
    ms = st.median(x['score'] for x in by[(t, small)])
    print(f'  {t}: {big} {mb} vs {small} {ms} -> diff {mb - ms:+} -> {"保留" if mb - ms >= 1 else "候选删减"}')

print('\n各检查项通过次数（每格 6 次）:')
for t in ('T1', 'T2', 'T3', 'T4'):
    keys = list(by[(t, 'A')][0]['checks']) if by[(t, 'A')] else []
    for k in keys:
        print(f'  {t} {k}: ' + '  '.join(f"{c} {sum(bool(x['checks'][k]) for x in by[(t, c)])}" for c in 'ABC'))

print('\n读过的文件（次数，按条件）:')
for c in 'ABC':
    cnt = Counter(f for r in ok if r['cond'] == c for f in r.get('read', []))
    print(f'  {c}: ' + ', '.join(f'{f} {n}' for f, n in cnt.most_common(15)))
