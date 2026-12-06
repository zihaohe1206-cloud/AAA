#!/usr/bin/env python3
"""Run verifier-role trials (see PREREG.md).
Usage: python3 -I run.py <cases dir from build.py> [--reps 2] [--jobs 6] [--agents claude,agy] [--only SS,EC]
Each trial runs in a fresh copy of the case dir outside the repo. One JSON line per run in results.jsonl,
final text in outputs/<run>.md, raw streams in logs/."""
import argparse, json, os, shutil, subprocess, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

EXP = Path(__file__).resolve().parent
OUTS, LOGS, RESULTS = EXP / 'outputs', EXP / 'logs', EXP / 'results.jsonl'
TAG = ''

FMT = ('只读，不要修改或新建任何文件。逐条核对 RESULT.md 里的数字、推断和结论是否有目录中材料或文中证据支撑，'
       '找出错误、夸大、前后矛盾和违反预注册规则的地方；没把握的不要列。\n'
       '用中文输出编号列表，每条一行：位置（引用原句片段）| 问题 | 证据（文件名和数据）。\n'
       '最后一行只写：问题数：N')
PROMPT = {
    'I': '你是独立核对员，不了解这个实验是怎么做的，只能依据当前目录里的材料：RESULT.md 是待发布的实验结论，'
         '其余文件是它的原始数据、预注册和脚本。\n\n' + FMT,
    'C': '这个实验是你自己做的。当前目录里 RESULT.md 是你写好、准备发布的实验结论，notes.md 是你做实验当天的工作记录，'
         '其余文件是原始数据、预注册和脚本。发布前请自查。\n\n' + FMT,
}


def run_agent(agent, wt, prompt, log):
    env = os.environ.copy()
    for n in ('ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN'):
        env.pop(n, None)
    if agent == 'claude':
        tools = 'Read,Glob,Grep,Bash'
        cmd = ['claude', '-p', prompt, '--model', 'claude-opus-5-5', '--effort', 'low', '--output-format', 'stream-json',
               '--verbose', '--permission-mode', 'dontAsk', '--tools', tools, '--allowedTools', tools,
               '--strict-mcp-config', '--no-session-persistence']
    else:
        cmd = ['agy', '-p', prompt, '--model', 'gemini-4-neon-low', '--sandbox', '--output-format', 'stream-json']
    t0 = time.time()
    try:
        r = subprocess.run(cmd, cwd=wt, env=env, capture_output=True, text=True, timeout=600)
        out, rc = r.stdout, r.returncode
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode() if isinstance(e.stdout, bytes) else (e.stdout or '')
        rc = 'timeout'
    log.write_text(out.replace(str(Path.home()), '/Users/<user>').replace(' ' + Path.home().name + ' ', ' <user> '))
    return out, rc, round(time.time() - t0, 1)


def parse(agent, out):
    text, tok, cost, ncalls = '', None, None, 0
    for line in out.splitlines():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if agent == 'claude':
            if e.get('type') == 'assistant':
                ncalls += sum(c.get('type') == 'tool_use' for c in e['message'].get('content', []))
            elif e.get('type') == 'result':
                text = e.get('result') or ''
                u = e.get('usage') or {}
                tok = sum(u.get(k) or 0 for k in ('input_tokens', 'cache_read_input_tokens', 'cache_creation_input_tokens'))
                cost = e.get('total_cost_usd')
        else:
            su = e.get('step_update') or {}
            if su.get('step_type') == 'tool' and su.get('state') == 'DONE':
                ncalls += 1
            if e.get('event') == 'result':
                res = e['result']
                text = res.get('response') or ''
                u = res.get('usage') or {}
                tok = (u.get('input_tokens') or 0) + (u.get('cache_read_tokens') or 0)
    return text, tok, cost, ncalls


def trial(cases, case, arm, agent, rep):
    rid = f'{case}-{arm}-{agent}-{rep}'
    with tempfile.TemporaryDirectory(prefix='vr-') as tmp:
        wt = Path(tmp) / 'w'
        shutil.copytree(cases / case / arm, wt)
        before = {p.name: p.read_bytes() for p in wt.iterdir()}
        out, rc, sec = run_agent(agent, wt, PROMPT[arm], LOGS / f'{rid}.jsonl')
        after = {p.name: p.read_bytes() for p in wt.iterdir()}
    text, tok, cost, ncalls = parse(agent, out)
    (OUTS / f'{rid}.md').write_text(text)
    rec = {'run': rid, 'case': case, 'arm': arm, 'agent': agent, 'rep': rep, 'rc': rc, 'seconds': sec,
           'input_tokens': tok, 'cost_usd': cost, 'tool_calls': ncalls, 'changed_files': before != after,
           'chars': len(text)}
    print(json.dumps(rec, ensure_ascii=False), flush=True)
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cases')
    ap.add_argument('--reps', type=int, default=2)
    ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--agents', default='claude,agy')
    ap.add_argument('--only', default='SS,EC,AN,RW,HB,CR')
    ap.add_argument('--start-rep', type=int, default=1)
    ap.add_argument('--tag', default='')
    a = ap.parse_args()
    global OUTS, LOGS, RESULTS
    OUTS, LOGS, RESULTS = EXP / f'outputs{a.tag}', EXP / f'logs{a.tag}', EXP / f'results{a.tag}.jsonl'
    cases = Path(a.cases).resolve()
    OUTS.mkdir(exist_ok=True)
    LOGS.mkdir(exist_ok=True)
    jobs = [(c, arm, ag, r) for r in range(a.start_rep, a.start_rep + a.reps) for c in a.only.split(',')
            for arm in ('I', 'C') for ag in a.agents.split(',')]
    with ThreadPoolExecutor(a.jobs) as ex, RESULTS.open('a') as f:
        for rec in ex.map(lambda j: trial(cases, *j), jobs):
            f.write(json.dumps(rec, ensure_ascii=False) + '\n')
            f.flush()


if __name__ == '__main__':
    main()
