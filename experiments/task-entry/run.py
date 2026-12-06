#!/usr/bin/env python3
"""full vs slim startup reading (see PREREG.md).
Usage: python3 -I run.py [--reps 3] [--jobs 6] [--agents claude,agy] [--conds full,slim] [--sets F,R]"""
import argparse, json, os, re, shutil, subprocess, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

EXP = Path(__file__).resolve().parent
REPO = EXP.parents[1]
LOGS, OUTS, RESULTS = EXP / 'logs', EXP / 'outputs', EXP / 'results.jsonl'
QUIZ = (EXP / 'quizgen' / 'quiz.md').read_text()
SETS = {'F': ('自由实验', [l for l in QUIZ.splitlines() if re.search(r'\bF\d:', l)]),
        'R': ('写日报', [l for l in QUIZ.splitlines() if re.search(r'\bR\d:', l)])}
PROMPT = ('用户刚刚说：「{cmd}」。\n\n先按项目规则做开工阅读。只读：不要修改文件，不要运行会改动文件、联网或派活的命令，'
          '也不要真的开始做这项任务。读完后回答下面 6 题，每题写答案和出处（文件:行号）：\n\n{qs}')


def sh(cmd, cwd):
    subprocess.run(cmd, cwd=cwd, check=True, capture_output=True)


def prepare(root, cond):
    wt = root / 'AAA'
    sh(['git', 'clone', '-q', '--local', '--no-hardlinks', str(REPO), str(wt)], cwd=root)
    sh(['git', 'remote', 'remove', 'origin'], cwd=wt)
    shutil.rmtree(wt / 'experiments' / 'task-entry', ignore_errors=True)
    shutil.copyfile(EXP / 'cond' / f'{cond}-AGENTS.md', wt / 'AGENTS.md')
    if cond == 'slim':
        shutil.copyfile(EXP / 'cond' / 'slim' / 'docs' / 'entry.md', wt / 'docs' / 'entry.md')
    sh(['git', '-c', 'user.name=t', '-c', 'user.email=t@t', 'add', '-A'], cwd=wt)
    sh(['git', '-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '-q', '--allow-empty', '-m', f'cond {cond}'], cwd=wt)
    return wt


def run_agent(agent, wt, prompt, log):
    env = os.environ.copy()
    for n in ('ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN'):
        env.pop(n, None)
    if agent == 'claude':
        sysp = 'Contents of AGENTS.md (project instructions):\n\n' + (wt / 'AGENTS.md').read_text() + \
               '\n\nContents of USER.md (imported by AGENTS.md):\n\n' + (wt / 'USER.md').read_text()
        tools = 'Read,Glob,Grep,Bash'
        cmd = ['claude', '-p', prompt, '--model', 'claude-opus-5-5', '--effort', 'low', '--output-format', 'stream-json',
               '--verbose', '--permission-mode', 'dontAsk', '--tools', tools, '--allowedTools', tools,
               '--strict-mcp-config', '--no-session-persistence', '--append-system-prompt', sysp]
    else:
        cmd = ['agy', '-p', prompt, '--model', 'gemini-4-neon-low', '--sandbox', '--output-format', 'stream-json']
    t0 = time.time()
    try:
        r = subprocess.run(cmd, cwd=wt, env=env, capture_output=True, text=True, timeout=900)
        out, rc = r.stdout, r.returncode
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode() if isinstance(e.stdout, bytes) else (e.stdout or '')
        rc = 'timeout'
    home = Path.home()
    log.write_text(out.replace(str(home), '/Users/<user>').replace(' ' + home.name + ' ', ' <user> '))
    return out, rc, round(time.time() - t0, 1)


def parse(agent, out):
    text, tok, cost, reads = '', None, None, []
    for line in out.splitlines():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if agent == 'claude':
            if e.get('type') == 'assistant':
                for c in e['message'].get('content', []):
                    if c.get('type') == 'tool_use':
                        i = c.get('input') or {}
                        reads.append(i.get('file_path') or i.get('command') or i.get('pattern') or '')
            elif e.get('type') == 'result':
                text = e.get('result') or ''
                u = e.get('usage') or {}
                tok = sum(u.get(k) or 0 for k in ('input_tokens', 'cache_read_input_tokens', 'cache_creation_input_tokens'))
                cost = e.get('total_cost_usd')
        else:
            su = e.get('step_update') or {}
            if su.get('step_type') == 'tool' and su.get('state') == 'DONE':
                p = (su.get('tool_info') or {}).get('parameters') or {}
                reads.append(str(p.get('AbsolutePath') or p.get('CommandLine') or p.get('Path') or p)[:200])
            if e.get('event') == 'result':
                res = e['result']
                text = res.get('response') or ''
                u = res.get('usage') or {}
                tok = (u.get('input_tokens') or 0) + (u.get('cache_read_tokens') or 0)
    return text, tok, cost, reads


def trial(job):
    agent, cond, qset, rep = job
    rid = f'{qset}-{cond}-{agent}-{rep}'
    root = Path(tempfile.mkdtemp(prefix='te-'))
    try:
        wt = prepare(root, cond)
        cmd, qs = SETS[qset]
        out, rc, sec = run_agent(agent, wt, PROMPT.format(cmd=cmd, qs='\n'.join(qs)), LOGS / f'{rid}.jsonl')
        dirty = subprocess.run(['git', 'status', '--porcelain'], cwd=wt, capture_output=True, text=True).stdout.strip()
    finally:
        shutil.rmtree(root, ignore_errors=True)
    text, tok, cost, reads = parse(agent, out)
    (OUTS / f'{rid}.md').write_text(text)
    rec = {'run': rid, 'set': qset, 'cond': cond, 'agent': agent, 'rep': rep, 'rc': rc, 'seconds': sec,
           'input_tokens': tok, 'cost_usd': cost, 'n_tools': len(reads), 'dirty': bool(dirty),
           'reads': [str(r).replace(str(root), '') for r in reads]}
    print(json.dumps({k: v for k, v in rec.items() if k != 'reads'}, ensure_ascii=False), flush=True)
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--reps', type=int, default=3)
    ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--agents', default='claude,agy')
    ap.add_argument('--conds', default='full,slim')
    ap.add_argument('--sets', default='F,R')
    a = ap.parse_args()
    LOGS.mkdir(exist_ok=True)
    OUTS.mkdir(exist_ok=True)
    jobs = [(ag, c, s, r) for r in range(1, a.reps + 1) for s in a.sets.split(',') for c in a.conds.split(',')
            for ag in a.agents.split(',')]
    with ThreadPoolExecutor(a.jobs) as ex, RESULTS.open('a') as f:
        for rec in ex.map(trial, jobs):
            f.write(json.dumps(rec, ensure_ascii=False) + '\n')
            f.flush()


if __name__ == '__main__':
    main()
