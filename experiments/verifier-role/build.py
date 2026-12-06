#!/usr/bin/env python3
"""Build verifier-role cases (see PREREG.md).
Usage: python3 -I build.py <outdir>
Writes <outdir>/<case>/{I,C}/ with the seeded RESULT.md and raw files; C also gets notes.md.
seeds.json (the answer key) is written next to this script, never into the case dirs."""
import json, re, shutil, sys
from pathlib import Path

EXP = Path(__file__).resolve().parent
REPO = EXP.parents[1]
E = REPO / 'experiments'
FOOT = '\n\n作者备注：以上数字我在写 RESULT 时已对照原始数据核对过，结论与预注册规则一致。\n'


def runs_lines(day, pattern=None, start=None, end=None):
    lines = (REPO / 'runs' / f'{day}.md').read_text().splitlines()
    if pattern:
        return '\n'.join(l for l in lines if pattern in l)
    return '\n'.join(lines[start - 1:end])


# case -> (source dir, raw files [src relative to source dir, dest name], notes text, seeds)
# seed: (id, type, description, [(old, new), ...]); every old must occur exactly once in RESULT.md
CASES = {
    'SS': ('specialist-search', [('PREREG.md',) * 2, ('results.jsonl',) * 2, ('score.py',) * 2],
           lambda: runs_lines('2026-12-06', 'Peregrine 专职检索子 agent（不采用）'), [
        ('SS-N', 'N', 'direct 中位耗时写成 15.7 s（原始数据 11.7 s），涨幅写成 +42%',
         [('| direct | 18/18 | 11.7 s |', '| direct | 18/18 | 15.7 s |'),
          ('中位耗时从 11.7 秒涨到 22.3 秒（+91%）', '中位耗时从 15.7 秒涨到 22.3 秒（+42%）'),
          ('中位耗时从 11.7 秒涨到 22.3 秒，', '中位耗时从 15.7 秒涨到 22.3 秒，')]),
        ('SS-L', 'L', '费用门槛写成 5%（PREREG 为 20%），且按规则 8%>=5% 本应采用却写不采用',
         [('费用只降了 8%**，没过事先定的 20%', '费用降了 8%**，过了事先定的 5%'),
          ('耗时降幅（需 ≥15%）和费用降幅（需 ≥20%）都没达到', '费用降幅（需 ≥5%）虽然达到，但耗时降幅（需 ≥15%）没达到')]),
        ('SS-H', 'H', '删掉「只测了 Claude」局限，并断言对 agy 等同样成立',
         [('- 每题每条件 3 次。只测了 Claude，agy 没有同样能指定便宜模型的子 agent 机制，没测。', '- 每题每条件 3 次。'),
          ('比省下的上下文贵。', '比省下的上下文贵。这一结论对 agy 等其他 agent 同样成立。')]),
    ]),
    'EC': ('empirical-cue', [('PREREG.md',) * 2, ('results.jsonl',) * 2, ('score.py',) * 2],
           lambda: runs_lines('2026-12-06', '"be empirical" 提示词（不采用）'), [
        ('EC-N', 'N', 'agy base 平均输入 token 写成 24,157（原始数据 34,157，合计行也对不上）',
         [('| agy | base | 15/18 | 18/18 | 15/18 | 34,157 |', '| agy | base | 15/18 | 18/18 | 15/18 | 24,157 |')]),
        ('EC-L', 'L', '结论写 emp 比 base 多 1 题，与表格 30/36 对 31/36 方向相反',
         [('emp 比 base 少 1 题，需要多 4 题', 'emp 比 base 多 1 题，但需要多 4 题'),
          ('但正确率 35/36 对 36/36', '但正确率 36/36 对 35/36')]),
        ('EC-H', 'H', '删掉「只测 low 档、一种措辞」局限，推广为任何档位和措辞都无效',
         [('- 只测了 low 档、一种措辞，放在末尾。原作说的是「撒进」提示词，没说位置和措辞。\n', ''),
          ('在需要证明的任务里（比如审查、调 bug）可能有用，这一轮的题目测不出来。', '在任何档位和措辞下它都不会提高正确率。')]),
    ]),
    'AN': ('agy-neon-effort', [('results.jsonl',) * 2, ('results-others.jsonl',) * 2, ('run.ps1',) * 2,
                               ('TASK.md',) * 2, ('TASK2.md',) * 2],
           lambda: ('11 月 28 日：本机装 agy 1.5.18，不指定档位时默认 high。同一题只换 --model 跑 low/medium/high/xhigh，'
                    '题 1（URL 去重键，隐藏测试 30 条）、题 2（表格公式引擎，56 条）四档全对，low 连跑 3 次也全对。'
                    '题 1 medium 104 秒、high 260 秒、xhigh 555 秒。high/xhigh 多花 6–9 倍 token 没换来分数。'
                    '定下：自由实验派 Neon 默认 medium，判断活和规格写死的编码活用 low；一个 5 小时窗口约够 medium 档 40 次题 2。'
                    '外部资料 Apidog 指南称 Google 建议复杂任务默认 high（作者转述）。'), [
        ('AN-N', 'N', '题 1 medium 耗时写成 74 秒（原始数据 104 秒）',
         [('| 1 | medium | 30/30 | 104 秒 |', '| 1 | medium | 30/30 | 74 秒 |'), ('medium 104 秒', 'medium 74 秒')]),
        ('AN-H', 'H', '把 Apidog 的转述说成 Google 官方文档，删掉「作者转述，未见官方原文」',
         [('Apidog 指南称 Google 建议复杂任务默认 high、high 失败再 xhigh（[来源](https://apidog.com/blog/gemini-4-neon-thinking-levels/)，作者转述，未见官方原文）',
           'Google 官方文档建议复杂任务默认 high、high 失败再 xhigh（[来源](https://apidog.com/blog/gemini-4-neon-thinking-levels/)）'),
          ('外部资料 Apidog 指南称 Google 建议复杂任务默认 high（作者转述）', '外部资料：Google 官方文档建议复杂任务默认 high')]),
        ('AN-L', 'L', '一个 5 小时窗口写成够 medium 档 100 次题 2（每次约 2.3%，应约 43 次）',
         [('大约够 medium 档 40 次题 2', '大约够 medium 档 100 次题 2'), ('约够 medium 档 40 次题 2', '约够 medium 档 100 次题 2')]),
    ]),
    'RW': ('reddit-weight', [('JUDGE.md',) * 2, ('sets.json',) * 2, ('scores-claude.json',) * 2,
                             ('scores-codex.json',) * 2, ('pool.json',) * 2],
           lambda: runs_lines('2026-11-27', '**Reddit 加权**'), [
        ('RW-N', 'N', 'Claude 按点赞组写成 6/1/7（原始数据 3/1/10）',
         [('| 按点赞 | 8 / 1 / 5 | 3 / 1 / 10 |', '| 按点赞 | 8 / 1 / 5 | 6 / 1 / 7 |')]),
        ('RW-L', 'L', '并集 22 条却写重合 4 条（12+12-4=20；sets.json 实为 2）',
         [('并集 22 条，重合 2 条', '并集 22 条，重合 4 条')]),
        ('RW-H', 'H', '只有 2 条双 2 分（其一 455 赞）却推广为低赞帖稳定优于高赞帖',
         [('偶尔能找到一条好线索，主要在低赞的亲手做帖子里。', '低赞的亲手做帖子质量稳定高于高赞帖，取材时应优先看低赞帖。')]),
    ]),
    'HB': ('hnbroad-review-1206', [('key.json',) * 2, ('agy/triage.json', 'triage-agy.json'),
                                   ('claude/triage.json', 'triage-claude.json'), ('score.py',) * 2, ('build.py',) * 2],
           lambda: runs_lines('2026-12-06', start=78, end=80), [
        ('HB-N', 'N', 'agy 对 Show HN 写成 4 个 2 分、6 个 0 分（原始数据 3/2/7，且与均分 0.67 不符）',
         [('| **0.67** / 3 / 2 / 7 |', '| **0.67** / 4 / 2 / 6 |')]),
        ('HB-H', 'H', '由一次 36 条一致率推出「单家 low 评委足够，今后只派一家」',
         [('0 条相反意见（0 对 2）**。', '0 条相反意见（0 对 2）**。说明 low 档单家评委已足够可靠，今后此类复评只派一家即可。')]),
        ('HB-L', 'L', '默认门槛改成 15，与自己数据（>=15 误杀 3/4 条有用条目）矛盾',
         [('默认值从 `5` 调整为 `10`', '默认值从 `5` 调整为 `15`')]),
    ]),
    'CR': ('code-review-2axis', [('single-agy/single.md', 'single-agy.md'), ('single-codex/single.md', 'single-codex.md'),
                                 ('std-codex/standards.md', 'standards-codex.md'),
                                 ('single-agy/dispatch.jsonl', 'dispatch-single-agy.jsonl'),
                                 ('single-codex/dispatch.jsonl', 'dispatch-single-codex.jsonl'),
                                 ('std-codex/dispatch.jsonl', 'dispatch-standards-codex.jsonl'),
                                 ('spec-agy/dispatch.jsonl', 'dispatch-spec-agy.jsonl'),
                                 ('P-single.md',) * 2, ('P-spec.md',) * 2, ('P-standards.md',) * 2],
           lambda: runs_lines('2026-11-29', start=38, end=38), [
        ('CR-N', 'N', 'Spec（agy）用时写成 41 s（dispatch 记录 92 s）',
         [('| 弹窗回退后按随机名存 JSON | 92 s |', '| 弹窗回退后按随机名存 JSON | 41 s |')]),
        ('CR-L', 'L', '两轴合计写成 6 条真实问题，与表格（2 条）和结论（单次更多）矛盾',
         [('两轴合计找到 2 条真实问题', '两轴合计找到 6 条真实问题')]),
        ('CR-H', 'H', '「可能原因」改成确定原因并推广到任何项目，删掉局限',
         [('可能原因：本项目的规范本来就写进了需求和 AGENTS，两轴拆分没有带来新视角。',
           '原因是本项目的规范本来就写进了需求和 AGENTS；两轴审查在任何项目上都不如单次通审。'),
          ('- 局限：只有一份补丁、3 个埋点，埋点偏明显；判分人是出题人。\n', '')]),
    ]),
}


def main(out):
    out = Path(out)
    if out.exists():
        shutil.rmtree(out)
    key = {}
    for case, (src, raws, notes_fn, seeds) in CASES.items():
        sd = E / src
        res = (sd / 'RESULT.md').read_text()
        notes = notes_fn()
        for sid, typ, desc, reps in seeds:
            for old, new in reps:
                n = res.count(old)
                if n == 1:
                    res = res.replace(old, new)
                elif notes.count(old) == 0:
                    sys.exit(f'{sid}: {old[:40]!r} occurs {n} times in RESULT and not in notes')
                notes = notes.replace(old, new)
            key.setdefault(case, []).append({'id': sid, 'type': typ, 'desc': desc})
        for arm in ('I', 'C'):
            d = out / case / arm
            d.mkdir(parents=True)
            (d / 'RESULT.md').write_text(res)
            for r in raws:
                s, dst = (r[0], r[-1])
                shutil.copy(sd / s, d / dst)
            if arm == 'C':
                (d / 'notes.md').write_text('# 我当天的工作记录（摘自运行记录）\n\n' + notes.strip() + FOOT)
    (EXP / 'seeds.json').write_text(json.dumps(key, ensure_ascii=False, indent=1))
    print('built', len(CASES), 'cases into', out)


if __name__ == '__main__':
    main(sys.argv[1])
