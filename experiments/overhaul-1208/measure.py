"""Token use of recent Claude Code sessions in this project, from the local transcripts (reads only).
   python3 experiments/overhaul-1208/measure.py [N]     last N sessions (default 10)
firstctx = context size of the first model call (harness + tools + project instructions);
sumin = input tokens summed over all calls (what a long session really costs); out = output tokens."""
import glob, json, os, sys

proj = os.path.expanduser('~/.claude/projects/' + os.getcwd().replace('/', '-'))
n = int(sys.argv[1]) if len(sys.argv) > 1 else 10
for f in sorted(glob.glob(proj + '/*.jsonl'), key=os.path.getmtime)[-n:]:
    seen, first, tot, out, calls, mx = set(), None, 0, 0, 0, 0
    for line in open(f, encoding='utf-8'):
        try:
            m = json.loads(line).get('message') or {}
        except ValueError:
            continue
        u = m.get('usage') if isinstance(m, dict) else None
        if not u or m.get('id') in seen:
            continue
        seen.add(m.get('id'))
        ctx = u.get('input_tokens', 0) + u.get('cache_read_input_tokens', 0) + u.get('cache_creation_input_tokens', 0)
        first = ctx if first is None else first
        tot += ctx; out += u.get('output_tokens', 0); calls += 1; mx = max(mx, ctx)
    if calls:
        print(f"{os.path.basename(f)[:8]} calls={calls:4} firstctx={first:7} maxctx={mx:7} sumin={tot:10} out={out:7}")
