#!/usr/bin/env python3
"""Summarise results.jsonl per PREREG.md, re-judging answers with run.py's current patterns. Usage: python3 -I score.py"""
import importlib.util, json, re, statistics as st
from pathlib import Path

EXP = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('run', EXP / 'run.py')
run = importlib.util.module_from_spec(spec); spec.loader.exec_module(run)
rows = [json.loads(l) for l in open(EXP / 'results.jsonl')]
for r in rows:
    r['correct'] = bool(re.search(run.QS[r['q']][1], r['answer'], re.I))
print(f"runs {len(rows)}, nonzero rc {sum(r['rc'] != 0 for r in rows)}")
med = lambda xs: st.median(xs) if xs else float('nan')
print('\n| 条件 | 正确 | 中位耗时 s | 中位费用 $ | 中位主 agent 上下文增长 | 中位主 agent 末次输入 | 平均子 agent 调用 | 平均子 agent 工具调用 |')
print('| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
g = {c: [r for r in rows if r['cond'] == c] for c in ('direct', 'spec')}
for c, rs in g.items():
    print(f"| {c} | {sum(r['correct'] for r in rs)}/{len(rs)} | {med([r['wall_s'] for r in rs]):.1f} | "
          f"{med([r['cost'] for r in rs]):.4f} | {med([r['main_growth'] for r in rs]):.0f} | "
          f"{med([r['main_last_in'] for r in rs]):.0f} | {st.mean(r['n_agent'] for r in rs):.1f} | "
          f"{st.mean(r['n_sub_tools'] for r in rs):.1f} |")
print('\n按题中位耗时 / 费用（direct -> spec）:')
for q in sorted(run.QS):
    d = [r for r in g['direct'] if r['q'] == q]; s = [r for r in g['spec'] if r['q'] == q]
    print(f"  {q}: {med([r['wall_s'] for r in d]):.1f} -> {med([r['wall_s'] for r in s]):.1f} s, "
          f"{med([r['cost'] for r in d]):.4f} -> {med([r['cost'] for r in s]):.4f} $, "
          f"正确 {sum(r['correct'] for r in d)}/{len(d)} -> {sum(r['correct'] for r in s)}/{len(s)}")
d, s = g['direct'], g['spec']
dt = 1 - med([r['wall_s'] for r in s]) / med([r['wall_s'] for r in d])
dc = 1 - med([r['cost'] for r in s]) / med([r['cost'] for r in d])
ok = sum(r['correct'] for r in s) >= sum(r['correct'] for r in d) and (dt >= 0.15 or dc >= 0.20)
print(f"\n预注册：耗时降 {dt:+.0%}（需 >= 15%），费用降 {dc:+.0%}（需 >= 20%） -> {'采用' if ok else '不采用'}")
