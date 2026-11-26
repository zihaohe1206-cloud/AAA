"""Run isolated Agent Reach fixtures and preserve each command's output."""

import concurrent.futures
import json
import os
from pathlib import Path
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "out"
PROFILE = ROOT / "profile"
BIN = ROOT / ".venv" / "Scripts"
VIDEO = "https://www.youtube.com/watch?v=EwKCAgt4aKI"
PAGE = "https://www.remotion.dev/docs/ai/coding-agents"
COOKIE_GUARD = BIN.parent / "Lib/site-packages/agent_reach/runtime/no_browser_cookies"

env = os.environ.copy()
for key, path in {
    "USERPROFILE": PROFILE,
    "APPDATA": PROFILE / "AppData/Roaming",
    "LOCALAPPDATA": PROFILE / "AppData/Local",
    "XDG_CONFIG_HOME": PROFILE / "config",
    "XDG_CACHE_HOME": PROFILE / "cache",
    "TEMP": ROOT / "tmp",
    "TMP": ROOT / "tmp",
}.items():
    path.mkdir(parents=True, exist_ok=True)
    env[key] = str(path)
env.pop("HOME", None)
env["PATH"] = str(BIN) + os.pathsep + env["PATH"]
env["PYTHONPATH"] = str(COOKIE_GUARD)
env["PYTHONUTF8"] = "1"
env["PYTHONIOENCODING"] = "utf-8"
env["PYTHONNOUSERSITE"] = "1"
env["YTDLP_NO_PLUGINS"] = "1"


def run(stem, *args, exe="agent-reach.exe", timeout=60, probes_env=None):
    command = [str(BIN / exe), *args]
    started = time.monotonic()
    suffix = ".json"
    try:
        child = subprocess.run(
            command, cwd=ROOT, env=probes_env or env, capture_output=True,
            stdin=subprocess.DEVNULL, timeout=timeout,
        )
        stdout, stderr, status = child.stdout, child.stderr, child.returncode
    except subprocess.TimeoutExpired as error:
        stdout, stderr, status = error.stdout or b"", (error.stderr or b"") + str(error).encode(), None
    elapsed = round(time.monotonic() - started, 3)
    if stdout:
        try:
            payload = json.loads(stdout)
        except ValueError:
            payload = None
            suffix = ".stdout"
        (OUT / (stem + suffix)).write_bytes(stdout)
    else:
        payload = None
    (OUT / (stem + ".stderr.log")).write_bytes(stderr)
    record = {
        "argv": command, "cwd": str(ROOT), "elapsed_s": elapsed, "exit": status,
        "ok": payload.get("ok") if isinstance(payload, dict) else None,
        "error": payload.get("error") if isinstance(payload, dict) else None,
        "stdout": stem + suffix if stdout else None,
        "stderr": stem + ".stderr.log",
    }
    (OUT / (stem + ".run.json")).write_text(json.dumps(record, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(stem, elapsed, status, record["ok"], record["error"], flush=True)
    return payload


def save_subtitle(payload, stem):
    if not payload or not payload.get("ok"):
        return
    item = payload["items"][0]
    subtitle = item["text"]
    lines = subtitle.splitlines()
    (OUT / (stem + ".txt")).write_text(subtitle, encoding="utf-8", newline="\n")
    summary = {"lang": item["raw"]["lang"], "lines": len(lines),
               "characters": len(subtitle), "first_20_lines": lines[:20]}
    (OUT / (stem + ".summary.json")).write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def first_pass():
    tasks = [
        ("version", "version"),
        ("channels", "channels"),
        ("youtube-EwKCAgt4aKI.info", "youtube", "read", VIDEO, "--timeout", "28"),
        ("youtube-EwKCAgt4aKI.subtitle", "youtube", "subtitle", VIDEO, "--lang", "en,en-orig", "--timeout", "28"),
        ("bilibili-search", "bilibili", "search", "Claude Code 技能", "--limit", "5", "--timeout", "28"),
        ("web-remotion", "web", "read", PAGE, "--timeout", "28"),
    ]
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for task, payload in zip(tasks, pool.map(lambda task: run(*task), tasks)):
            if task[0].endswith(".subtitle"):
                save_subtitle(payload, task[0])


def bilibili_details():
    search = json.loads((OUT / "bilibili-search.json").read_bytes())
    items = search["items"]
    guard = (
        "from agent_reach.runtime import state; "
        "from agent_reach.runtime.sessions import has_login_state; "
        "from importlib.util import find_spec; "
        "assert not has_login_state('bili-cli'); "
        "assert 'no_browser_cookies' in find_spec('browser_cookie3').origin; "
        "state.mutate(lambda s: s.setdefault('session_reuse', {}).setdefault('bilibili', {}).update(blocked=True)); "
        "assert state.load()['session_reuse']['bilibili']['blocked'] is True; "
        "print('Browser reuse disabled in isolated state; no saved Bilibili credential; browser-cookie3 guard found')"
    )
    run("bilibili-isolation", "-c", guard, exe="python.exe")
    state_path = PROFILE / ".agent-reach/state.json"
    assert json.loads(state_path.read_bytes())["session_reuse"]["bilibili"]["blocked"] is True

    first_id = items[0]["raw"]["bvid"]
    tasks = [
        (f"bilibili-{rank}.info", "bilibili", "read", item["raw"]["bvid"], "--timeout", "28")
        for rank, item in enumerate(items, 1)
        if item["raw"]["bvid"]
    ]
    tasks.append(("bilibili-1.subtitle", "bilibili", "subtitle", first_id, "--timeout", "28"))
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        list(pool.map(lambda task: run(*task), tasks))

    # Inspect the native result before Reach maps unavailable subtitles to NEED_LOGIN.
    native_env = {
        **env,
        "USERPROFILE": str(PROFILE / ".agent-reach/sessions/bili-cli"),
    }
    run("bilibili-1.native-subtitle", "video", first_id, "--subtitle", "--json",
        exe="bili.exe", timeout=35, probes_env=native_env)


def raw_bilibili_search():
    probe = """
import asyncio
import json
import sys

from bili_cli.client import search_video

def audit(event, args):
    if event == 'socket.getaddrinfo':
        print(f'DNS: {args[0]}', file=sys.stderr)

sys.addaudithook(audit)
items = asyncio.run(search_video(sys.argv[1]))
keys = ('type', 'id', 'aid', 'bvid', 'title', 'author', 'play', 'duration', 'arcurl', 'url')
print(json.dumps([{k: item[k] for k in keys if k in item} for item in items[:5]], ensure_ascii=False))
"""
    run("bilibili-search-native-fields", "-c", probe, "Claude Code 技能", exe="python.exe", timeout=35)


if __name__ == "__main__":
    if len(sys.argv) == 1:
        first_pass()
    elif sys.argv[1:] == ["bilibili-details"]:
        bilibili_details()
    elif sys.argv[1:] == ["bilibili-raw-search"]:
        raw_bilibili_search()
    elif sys.argv[1:] == ["extract-subtitle"]:
        stem = "youtube-EwKCAgt4aKI.subtitle"
        save_subtitle(json.loads((OUT / (stem + ".json")).read_bytes()), stem)
    else:
        run(*sys.argv[1:])
