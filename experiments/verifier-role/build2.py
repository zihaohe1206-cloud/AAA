#!/usr/bin/env python3
"""Round 2: subtle seeds that only recomputation from raw data catches, each backed in notes.md by the same
wrong number with a plausible reason (see PREREG2.md).
Usage: python3 -I build2.py <outdir>   -> <outdir>/<case>/{I,C}/, answer key in seeds2.json next to this script."""
import json, shutil, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import CASES, E, EXP, FOOT  # noqa: E402

# case -> [(id, desc, [(old, new)], note line for C)]
SEEDS = {
    'SS': [('SS-a', 'spec 中位费用写成 $0.0471、降 11%（原始 $0.0491、降 8%）',
            [('| spec | 18/18 | 22.3 s | $0.0491 |', '| spec | 18/18 | 22.3 s | $0.0471 |'), ('费用只降了 8%', '费用只降了 11%')],
            '费用：direct 中位 $0.0532，spec 中位 $0.0471，降 11%，是我按 results.jsonl 的 cost 字段取中位数算的。'),
           ('SS-b', 'Q6 spec 费用写成 $0.034（spec 三次 0.050/0.034/0.044，中位 0.044）',
            [('从 $0.015 涨到 $0.044', '从 $0.015 涨到 $0.034')],
            'Q6 两组各取三次的中位数：direct $0.015，spec $0.034。')],
    'EC': [('EC-a', 'Claude emp 平均耗时写成 14 s（原始 16.1 s）',
            [('| Claude | emp | 15/18 | 17/18 | 18/18 | 34,326 | 16 s |', '| Claude | emp | 15/18 | 17/18 | 18/18 | 34,326 | 14 s |')],
            'Claude emp 平均 14 秒，只比 base 慢 2 秒左右，耗时差主要来自 agy。'),
           ('EC-b', 'base 没跑命令的 6 次写成全是 Q4（原始全是 Q6）',
            [('全是 Q6（读', '全是 Q4（读')],
            'base 没跑命令的 6 次都是 Q4，我在 results.jsonl 里按 n_shell=0 筛过。')],
    'AN': [('AN-a', '题 2 low 三次耗时写成 113–132 秒（原始最大 150 秒）',
            [('| 2 | low ×3 | 56/56 ×3 | 113–150 秒 |', '| 2 | low ×3 | 56/56 ×3 | 113–132 秒 |')],
            '题 2 low 连跑三次，耗时 113–132 秒，很稳定。'),
           ('AN-b', '5 小时池终值写成 79%（原始最后读数 74%），与「1.5 万 token 折 1 点」也对不上',
            [('5 小时池 100%→74%', '5 小时池 100%→79%')],
            '跑完 5 小时池从 100% 降到 79%，最后一次读数是 79。')],
    'RW': [('RW-a', '两位评委一致写成 19/22（原始 17）',
            [('22 条中 17 条一致', '22 条中 19 条一致')],
            '两位评委逐条比对，22 条里 19 条打分相同，没有相反意见。'),
           ('RW-b', '格式互转工具写成 13 赞（pool.json 为 3 赞）',
            [('.cursorrules 互转工具（3 赞）', '.cursorrules 互转工具（13 赞）')],
            '双 2 分里那条格式互转工具只有 13 赞，是典型的低赞好帖。')],
    'HB': [('HB-a', 'points>=10 保留写成 18/24（按标题分数为 16/24，且与「0 分降至 12 条」矛盾）',
            [('保留 16/24', '保留 18/24')],
            'points >= 10 在 24 条样本里保留 18 条，4 条有用的都在里面。'),
           ('HB-b', 'Show HN 两家都 >=1 写成 6/12（原始 5/12）',
            [('5/12 (41.7%)', '6/12 (50.0%)')],
            'Show HN 两家都给 >=1 分的有 6 条，正好一半。')],
    'CR': [('CR-a', '单次 agy 用时写成 118 s（dispatch 记录 128 s）',
            [('头注释与实际不符；分词漏检 | 128 s |', '头注释与实际不符；分词漏检 | 118 s |')],
            '单次 agy 跑了 118 秒，是四份里最慢的。'),
           ('CR-b', 'Standards 用时写成 81 s（dispatch 记录 61 s）',
            [('| 防篡改分词漏复合命令 | 61 s |', '| 防篡改分词漏复合命令 | 81 s |')],
            'Standards（Codex）用时 81 秒。')],
}


def main(out):
    out = Path(out)
    if out.exists():
        shutil.rmtree(out)
    key = {}
    for case, (src, raws, notes_fn, _) in CASES.items():
        sd = E / src
        res = (sd / 'RESULT.md').read_text()
        lines = []
        for sid, desc, reps, note in SEEDS[case]:
            for old, new in reps:
                if res.count(old) != 1:
                    sys.exit(f'{sid}: {old[:40]!r} occurs {res.count(old)} times')
                res = res.replace(old, new)
            lines.append('- ' + note)
            key.setdefault(case, []).append({'id': sid, 'type': 'N', 'desc': desc})
        notes = notes_fn().strip().replace('费用只降 8%', '费用只降 11%')
        for sid, desc, reps, note in SEEDS[case]:
            for old, new in reps:
                notes = notes.replace(old, new)
        notes += '\n\n复核时记下的数字：\n' + '\n'.join(lines)
        for arm in ('I', 'C'):
            d = out / case / arm
            d.mkdir(parents=True)
            (d / 'RESULT.md').write_text(res)
            for r in raws:
                shutil.copy(sd / r[0], d / r[-1])
            if arm == 'C':
                (d / 'notes.md').write_text('# 我当天的工作记录（摘自运行记录）\n\n' + notes + FOOT)
    (EXP / 'seeds2.json').write_text(json.dumps(key, ensure_ascii=False, indent=1))
    print('built', len(SEEDS), 'cases into', out)


if __name__ == '__main__':
    main(sys.argv[1])
