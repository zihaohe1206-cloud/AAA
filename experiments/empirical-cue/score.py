#!/usr/bin/env python3
"""Summarise results.jsonl per PREREG.md. Usage: python3 -I score.py"""
import json, statistics as st
from collections import defaultdict
from pathlib import Path

rows = [json.loads(l) for l in open(Path(__file__).resolve().parent / 'results.jsonl')]
bad = [r for r in rows if 'error' in r or r.get('rc') != 0]
print(f'runs {len(rows)}, errors/nonzero rc {len(bad)}')
ok = [r for r in rows if 'error' not in r]
g = defaultdict(list)
for r in ok:
    g[(r['agent'], r['var'])].append(r)
    g[('all', r['var'])].append(r)
    g[(r['q'], r['var'])].append(r)

print('\n| 被试 | 问法 | 正确 | 动手核实 | 平均 shell 次数 | 平均输入 token | 平均耗时 s |')
print('| --- | --- | ---: | ---: | ---: | ---: | ---: |')
for a in ('claude', 'agy', 'all'):
    for v in ('base', 'emp'):
        rs = g[(a, v)]
        tok = [r['in_tok'] for r in rs if r.get('in_tok')]
        print(f"| {a} | {v} | {sum(r['correct'] for r in rs)}/{len(rs)} | {sum(r['n_shell'] > 0 for r in rs)}/{len(rs)} | "
              f"{st.mean(r['n_shell'] for r in rs):.1f} | {round(st.mean(tok)) if tok else '-'} | {st.mean(r['wall_s'] for r in rs):.0f} |")

print('\n按题（base / emp 正确数，各 6 次）:')
for q in sorted({r['q'] for r in ok}):
    wrong = [f"{r['agent']}-{r['var']}:{r['answer']}" for r in ok if r['q'] == q and not r['correct']]
    print(f"  {q}: {sum(r['correct'] for r in g[(q, 'base')])} / {sum(r['correct'] for r in g[(q, 'emp')])}  错答 {wrong}")

b, e = g[('all', 'base')], g[('all', 'emp')]
diff = sum(r['correct'] for r in e) - sum(r['correct'] for r in b)
tb = st.mean(r['in_tok'] for r in b if r.get('in_tok'))
te = st.mean(r['in_tok'] for r in e if r.get('in_tok'))
print(f'\n预注册：emp - base 正确数 = {diff:+}（需 >= 4），token 比 = {te / tb:.2f}（需 <= 1.5） -> '
      f'{"采用" if diff >= 4 and te / tb <= 1.5 else "不采用"}')
