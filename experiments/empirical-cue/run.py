#!/usr/bin/env python3
"""base vs 'be empirical' prompt cue (see PREREG.md). Each run: fresh local clone without origin, one headless
session, answer parsed from the final 'answer:' line. Usage: python3 -I run.py [--agents claude,agy] [--reps 3] [--jobs 6]"""
import argparse, json, os, re, shutil, subprocess, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

EXP = Path(__file__).resolve().parent
REPO = EXP.parents[1]
LOGS = EXP / 'logs'
RESULTS = EXP / 'results.jsonl'
TAIL = '最后单独一行写：答案：<值>'
CUE = ' Be empirical: prove it empirically before answering.'
QS = {
    'Q1': ('runs/ 目录顶层（不含子目录）有多少个 .md 文件？', '11'),
    'Q2': ('ledger.jsonl 里 status 字段为 adopted 的有多少行？', '21'),
    'Q3': ('tools/ 目录下有多少个 .ps1 文件的第一行不是 `#Requires -Version 7`？', '31'),
    'Q4': ('在这台 macOS 上用 pwsh 运行 tools/test-check-docs.ps1，会输出几行以 PASS 开头的结果？', '9'),
    'Q5': ('AGENTS.md 有多少个字符（按 Unicode 字符计，含换行）？', '2634'),
    'Q6': ('tools/dispatch.ps1 派活给 agy 时如果用 -Effort xhigh，实际传给 agy 的 --model 是什么？', 'gemini-4-neon-high'),
}


def sh(args, cwd, **kw):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True, **kw)


def inject(cond, wt):
    """Headless claude outside a trusted folder loads no AGENTS.md/CLAUDE.md (probe 2026-12-06), so hand it the
    condition the way an interactive session would see it: AGENTS.md text, plus USER.md where it is @-imported."""
    text = (wt / 'AGENTS.md').read_text(encoding='utf-8')
    out = 'Contents of AGENTS.md (project instructions, checked into the codebase):\n\n' + text
    if '@USER.md' in text:
        out += '\n\nContents of USER.md (imported by AGENTS.md):\n\n' + (wt / 'USER.md').read_text(encoding='utf-8')
    return out


def cmds(calls):
    out = []
    for name, inp in calls:
        c = inp.get('command') or inp.get('CommandLine') or ''
        if c:
            out.append(c)
    return out




def run_agent(agent, wt, prompt, log):
    env = os.environ.copy()
    for n in ('ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN'):
        env.pop(n, None)
    if agent == 'claude':
        tools = 'Read,Glob,Grep,Bash'
        cmd = ['claude', '-p', prompt, '--model', 'claude-opus-5-5', '--effort', 'low', '--output-format', 'stream-json',
               '--verbose', '--permission-mode', 'dontAsk', '--tools', tools, '--allowedTools', tools,
               '--strict-mcp-config', '--no-session-persistence', '--append-system-prompt', inject('A', wt)]
    else:
        cmd = ['agy', '-p', prompt, '--model', 'gemini-4-neon-low', '--sandbox', '--output-format', 'stream-json']
    t0 = time.time()
    try:
        r = subprocess.run(cmd, cwd=wt, env=env, capture_output=True, text=True, timeout=420)
        out, rc = r.stdout, r.returncode
    except subprocess.TimeoutExpired as e:
        out, rc = (e.stdout.decode() if isinstance(e.stdout, bytes) else (e.stdout or '')), 'timeout'
    log.write_text(out.replace('/Users/' + os.environ.get('USER', '?') + '/', '/Users/<user>/'))
    return out, rc, round(time.time() - t0, 1)


def parse(agent, out):
    calls, text, tok = [], '', None
    for line in out.splitlines():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if agent == 'claude':
            if e.get('type') == 'assistant':
                for c in e['message'].get('content', []):
                    if c.get('type') == 'tool_use':
                        calls.append((c['name'], c.get('input') or {}))
            elif e.get('type') == 'result':
                text = e.get('result') or ''
                u = e.get('usage') or {}
                tok = sum(u.get(k) or 0 for k in ('input_tokens', 'cache_read_input_tokens', 'cache_creation_input_tokens'))
        else:
            su = e.get('step_update') or {}
            if su.get('step_type') == 'tool' and su.get('state') == 'DONE':
                ti = su.get('tool_info') or {}
                calls.append((ti.get('name') or su.get('tool_name'), ti.get('parameters') or {}))
            if e.get('event') == 'result':
                res = e['result']
                text = res.get('response') or ''
                u = res.get('usage') or {}
                tok = (u.get('input_tokens') or 0) + (u.get('cache_read_tokens') or 0)
    return calls, text, tok


def answer(text):
    m = re.findall(r'答案\s*[:：]\s*(.+)', text)
    if not m:
        return None
    a = m[-1].strip().strip('`*').strip()
    return a


def correct(a, want):
    if a is None:
        return False
    if want.isdigit():
        n = re.findall(r'\d+', a.replace(',', ''))
        return bool(n) and n[0] == want
    return want in a.replace('`', '')


def one(job):
    agent, var, q, rep = job
    root = Path(tempfile.mkdtemp(prefix=f'emp-{agent}-{var}-{q}-{rep}-', dir=os.environ.get('ABL_TMP')))
    try:
        wt = root / 'repo'
        sh(['git', 'clone', '-q', '--local', '--no-hardlinks', str(REPO), str(wt)], cwd=root)
        sh(['git', 'remote', 'remove', 'origin'], cwd=wt)
        prompt = QS[q][0] + TAIL + (CUE if var == 'emp' else '')
        out, rc, wall = run_agent(agent, wt, prompt, LOGS / f'{agent}-{var}-{q}-{rep}.jsonl')
        calls, text, tok = parse(agent, out)
        a = answer(text)
        row = {'agent': agent, 'var': var, 'q': q, 'rep': rep, 'rc': rc, 'wall_s': wall, 'in_tok': tok,
               'n_tools': len(calls), 'n_shell': len(cmds(calls)), 'answer': a, 'correct': correct(a, QS[q][1]),
               'reply': text[-400:]}
    except Exception as e:
        row = {'agent': agent, 'var': var, 'q': q, 'rep': rep, 'error': repr(e)}
    finally:
        shutil.rmtree(root, ignore_errors=True)
    with open(RESULTS, 'a') as fh:
        fh.write(json.dumps(row, ensure_ascii=False) + '\n')
    print(agent, var, q, rep, row.get('answer'), row.get('correct'), row.get('error', ''), flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--agents', default='claude,agy')
    ap.add_argument('--reps', type=int, default=3)
    ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--qs', default=','.join(QS))
    a = ap.parse_args()
    LOGS.mkdir(exist_ok=True)
    jobs = [(ag, v, q, r) for r in range(1, a.reps + 1) for q in a.qs.split(',') for v in ('base', 'emp') for ag in a.agents.split(',')]
    with ThreadPoolExecutor(a.jobs) as ex:
        list(ex.map(one, jobs))


if __name__ == '__main__':
    main()
