#!/usr/bin/env python3
"""direct vs specialist-subagent retrieval (see PREREG.md).
Usage: python3 -I run.py [--reps 3] [--jobs 4] [--only Q1,Q2] [--conds direct,spec]
One shared read-only local clone; one JSON line per run in results.jsonl, raw streams in logs/."""
import argparse, json, os, re, shutil, subprocess, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

EXP = Path(__file__).resolve().parent
REPO = EXP.parents[1]
LOGS = EXP / 'logs'
RESULTS = EXP / 'results.jsonl'

QS = {
    'Q1': ('本项目曾做实验决定要不要给 Reddit 帖加权。那次实验的候选池里一共有多少条 Reddit 帖？', r'\b84\b'),
    'Q2': ('本项目第一次在本机装 Antigravity CLI（agy）时测过 Gemini 推理档位，当时装的 agy 版本号是多少？', r'1\.5\.18'),
    'Q3': ('本项目做过一次"同源上限"盲评，看新来源会不会挤占前 12。那次实采合并后一共多少条线索？', r'\b75\b'),
    'Q4': ('本项目做过一次交接测验，让无历史会话只读仓库作答。其中无头 Claude 那次花了多少美元？', r'0\.399'),
    'Q5': ('本项目试跑过阿里巴巴一个代码审查 CLI 的委托模式。记录里写的那个仓库有多少星？', r'57\s?k|57,?0\d\d|5\.7\s?万'),
    'Q6': ('本项目查过 claude -p 平时要不要传 --tools。记录里引用的第三方文章说，一次健康检查的 token 从 2.8K 涨到了多少？',
           r'43\s?万|430\s?K|430,?000'),
}
TAIL = '\n\n只读，不要改任何文件。最后一行只写：答案：<值>'

SEARCHER = {'searcher': {
    'description': 'Fast repository search specialist. Give it an explicit scope (folders, file patterns, keywords) and '
                   'the exact fact you need; it returns the fact with file:line evidence.',
    'model': 'haiku',
    'tools': ['Read', 'Glob', 'Grep', 'Bash'],
    'prompt': 'You are a search specialist working for a lead agent. Search only inside the scope you are given. '
              'Stop as soon as you find one match you have verified by reading the line; do not search exhaustively. '
              'Reply in at most 8 lines: the fact, the file path and line number, the quoted line, and anything still '
              'uncertain. Never edit files.'}}
LEAD = ('Delegate repository searching to the searcher subagent (Agent tool, subagent_type "searcher"). Before you '
        'delegate, decide the scope yourself and pass it explicitly: likely folders (this repo keeps one folder per '
        'experiment under experiments/, each with RESULT.md; ledger.jsonl and runs/ hold history), file patterns and '
        'Chinese plus English keywords. You may run several searchers in parallel. When a searcher answers, you may '
        'check the cited line with one Read before you answer. Do not run broad searches yourself.')


def run(cond, wt, prompt, log):
    env = os.environ.copy()
    for n in ('ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN'):
        env.pop(n, None)
    tools = 'Read,Glob,Grep,Bash' + (',Agent' if cond == 'spec' else '')
    cmd = ['claude', '-p', prompt, '--model', 'claude-opus-5-5', '--effort', 'low', '--output-format', 'stream-json',
           '--verbose', '--permission-mode', 'dontAsk', '--tools', tools, '--allowedTools', tools,
           '--strict-mcp-config', '--no-session-persistence']
    if cond == 'spec':
        cmd += ['--agents', json.dumps(SEARCHER), '--append-system-prompt', LEAD]
    t0 = time.time()
    try:
        r = subprocess.run(cmd, cwd=wt, env=env, capture_output=True, text=True, timeout=600)
        out, rc = r.stdout, r.returncode
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode() if isinstance(e.stdout, bytes) else (e.stdout or '')
        rc = 'timeout'
    log.write_text(out.replace(str(Path.home()), '/Users/<user>'))
    return out, rc, round(time.time() - t0, 1)


def parse(out):
    main_in, n_main_tools, n_sub_calls, n_agent, text, cost = [], 0, 0, 0, '', None
    for line in out.splitlines():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if e.get('type') == 'assistant':
            sub = e.get('parent_tool_use_id')
            m = e['message']
            uses = [c for c in m.get('content', []) if c.get('type') == 'tool_use']
            if sub:
                n_sub_calls += len(uses)
            else:
                u = m.get('usage') or {}
                main_in.append(sum(u.get(k) or 0 for k in ('input_tokens', 'cache_read_input_tokens',
                                                            'cache_creation_input_tokens')))
                n_main_tools += len(uses)
                n_agent += sum(c['name'] in ('Agent', 'Task') for c in uses)
        elif e.get('type') == 'result':
            text, cost = e.get('result') or '', e.get('total_cost_usd')
    growth = (main_in[-1] - main_in[0]) if main_in else None
    return dict(main_calls=len(main_in), main_growth=growth, main_last_in=main_in[-1] if main_in else None,
                n_main_tools=n_main_tools, n_agent=n_agent, n_sub_tools=n_sub_calls, cost=cost, text=text)


def one(args):
    cond, q, rep, wt = args
    prompt, pat = QS[q]
    out, rc, wall = run(cond, wt, prompt + TAIL, LOGS / f'{cond}-{q}-{rep}.jsonl')
    p = parse(out)
    lines = [l for l in p['text'].strip().splitlines() if l.strip()]
    ans = next((l for l in reversed(lines) if '答案' in l), lines[-1] if lines else '')
    row = {'cond': cond, 'q': q, 'rep': rep, 'rc': rc, 'wall_s': wall, 'answer': ans.strip()[:120],
           'correct': bool(re.search(pat, ans, re.I)), **{k: v for k, v in p.items() if k != 'text'}}
    with open(RESULTS, 'a') as fh:
        fh.write(json.dumps(row, ensure_ascii=False) + '\n')
    print(cond, q, rep, row['correct'], wall, row['cost'], flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--reps', type=int, default=3)
    ap.add_argument('--jobs', type=int, default=4)
    ap.add_argument('--only', default=','.join(QS))
    ap.add_argument('--conds', default='direct,spec')
    a = ap.parse_args()
    LOGS.mkdir(exist_ok=True)
    root = Path(tempfile.mkdtemp(prefix='spec-search-', dir=os.environ.get('ABL_TMP')))
    wt = root / 'repo'
    subprocess.run(['git', 'clone', '-q', '--local', '--no-hardlinks', str(REPO), str(wt)], check=True)
    subprocess.run(['git', 'remote', 'remove', 'origin'], cwd=wt, check=True)
    jobs = [(c, q, r, wt) for r in range(1, a.reps + 1) for q in a.only.split(',') for c in a.conds.split(',')]
    try:
        with ThreadPoolExecutor(a.jobs) as ex:
            list(ex.map(one, jobs))
        dirty = subprocess.run(['git', 'status', '--porcelain'], cwd=wt, capture_output=True, text=True).stdout
        print('clone modified:' if dirty.strip() else 'clone untouched', dirty[:300])
    finally:
        shutil.rmtree(root, ignore_errors=True)


if __name__ == '__main__':
    main()
