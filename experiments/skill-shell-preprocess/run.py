#!/usr/bin/env python3
"""A/B experiment: Claude Code SKILL.md !`command` preprocessing vs baseline skill."""
import json
import os
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
OUT_DIR = Path(__file__).resolve().parent

BASELINE_SKILL = """---
name: aaa-brief
description: 快速获取当前 AAA 仓库的 Git 状态、最近提交和账本摘要
---
请运行以下三条命令收集当前仓库和账本状态，然后回答用户的问题：
- `git status -sb`
- `git log -n 3 --oneline`
- `pwsh -NoProfile -File tools/knowledge.ps1`
"""

PREPROCESS_SKILL = """---
name: aaa-brief
description: 快速获取当前 AAA 仓库的 Git 状态、最近提交和账本摘要
---
以下是已自动收集的当前仓库和账本实时状态，直接据此回答用户问题，无需重复运行这些命令：

## Git 状态
!`git status -sb`

## 最近提交
!`git log -n 3 --oneline`

## 账本简报
!`pwsh -NoProfile -File tools/knowledge.ps1`
"""

PROMPT_SLASH = (
    "/aaa-brief 用 3 行以内中文回答以下三项事实（不要省略数字或哈希）："
    "(1) 当前工作区 git status 里未提交/未跟踪的条目数量；"
    "(2) 最近一条提交的短哈希；"
    "(3) 账本里 adopted 数量和 seen 数量。"
)

PROMPT_AUTO = (
    "请使用 aaa-brief 技能检查当前仓库状态和账本概况，用 3 行以内中文回答以下三项事实："
    "(1) 当前工作区 git status 里未提交/未跟踪的条目数量；"
    "(2) 最近一条提交的短哈希；"
    "(3) 账本里 adopted 数量和 seen 数量。"
)


def clean_env():
    env = os.environ.copy()
    env.pop("ANTHROPIC_API_KEY", None)
    env.pop("ANTHROPIC_AUTH_TOKEN", None)
    return env


def get_ground_truth(wt: Path):
    st = subprocess.check_output(["git", "status", "-sb"], cwd=wt, text=True)
    log = subprocess.check_output(["git", "log", "-n", "1", "--oneline"], cwd=wt, text=True).strip()
    kn = subprocess.check_output(["pwsh", "-NoProfile", "-File", "tools/knowledge.ps1"], cwd=wt, text=True)
    short_hash = log.split()[0]
    m_ad = re.search(r"adopted\s+(\d+)", kn)
    m_se = re.search(r"seen\s+(\d+)", kn)
    untracked_lines = [l for l in st.splitlines()[1:] if l.strip()]
    return {
        "short_hash": short_hash,
        "adopted": m_ad.group(1) if m_ad else "",
        "seen": m_se.group(1) if m_se else "",
        "dirty_count": len(untracked_lines),
    }


def check_answer(text: str, truth: dict):
    ok_hash = truth["short_hash"] in text
    ok_adopted = truth["adopted"] in text
    ok_seen = truth["seen"] in text
    ok_dirty = str(truth["dirty_count"]) in text or (truth["dirty_count"] == 0 and ("0" in text or "干净" in text or "无" in text or "没有" in text))
    return {
        "hash": ok_hash,
        "adopted": ok_adopted,
        "seen": ok_seen,
        "dirty": ok_dirty,
        "all_ok": ok_hash and ok_adopted and ok_seen and ok_dirty,
    }


def run_claude(wt: Path, prompt: str, tools: str, allowed_tools: list[str] | None):
    cmd = [
        "claude", "-p", prompt,
        "--output-format", "json",
        "--effort", "low",
        "--tools", tools,
        "--no-session-persistence",
    ]
    if allowed_tools:
        cmd.extend(["--allowedTools", *allowed_tools])
    t0 = time.time()
    r = subprocess.run(cmd, cwd=wt, env=clean_env(), capture_output=True, text=True, timeout=120)
    elapsed = time.time() - t0
    data = {}
    try:
        data = json.loads(r.stdout)
    except Exception:
        data = {"parse_error": r.stdout[:400], "stderr": r.stderr[:400]}
    usage = data.get("usage") or {}
    return {
        "rc": r.returncode,
        "wall_s": round(elapsed, 2),
        "duration_ms": data.get("duration_ms"),
        "num_turns": data.get("num_turns"),
        "cost_usd": data.get("total_cost_usd"),
        "input_tokens": usage.get("input_tokens"),
        "cache_read": usage.get("cache_read_input_tokens"),
        "cache_create": usage.get("cache_creation_input_tokens"),
        "output_tokens": usage.get("output_tokens"),
        "result": data.get("result", ""),
        "is_error": data.get("is_error"),
        "stderr": r.stderr[:300] if r.stderr else "",
    }


def run_agy_compat(wt: Path):
    """Check how agy handles a skill containing !`command` syntax."""
    # Place skill in .agents/skills/aaa-brief/SKILL.md so agy discovers it
    p = wt / ".agents" / "skills" / "aaa-brief"
    p.mkdir(parents=True, exist_ok=True)
    (p / "SKILL.md").write_text(PREPROCESS_SKILL, encoding="utf-8")
    prompt = (
        "读取 .agents/skills/aaa-brief/SKILL.md，说明你看到的文件内容里 `git status -sb` 是否已经被替换成真实输出，"
        "还是仍然是字面上的 !`git status -sb`？用两句中文回答。"
    )
    t0 = time.time()
    r = subprocess.run(
        ["agy", "-p", prompt, "--model", "gemini-4-neon-low", "--output-format", "json"],
        cwd=wt, capture_output=True, text=True, timeout=60,
    )
    elapsed = time.time() - t0
    try:
        d = json.loads(r.stdout)
    except Exception:
        d = {"raw": r.stdout[:300]}
    return {
        "rc": r.returncode,
        "wall_s": round(elapsed, 2),
        "response": d.get("response", ""),
        "num_turns": d.get("num_turns"),
        "usage": d.get("usage"),
    }


def make_worktree(base: Path, name: str, skill_text: str) -> Path:
    wt = base / name
    subprocess.check_call(["git", "worktree", "add", "--detach", str(wt), "HEAD"], cwd=REPO, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    sk = wt / ".claude" / "skills" / "aaa-brief"
    sk.mkdir(parents=True, exist_ok=True)
    (sk / "SKILL.md").write_text(skill_text, encoding="utf-8")
    return wt


def main():
    tmp_root = Path(tempfile.mkdtemp(prefix="aaa-skill-exp-"))
    wts = []
    results = {"runs": []}
    try:
        wt_base = make_worktree(tmp_root, "baseline", BASELINE_SKILL)
        wt_pre = make_worktree(tmp_root, "preprocess", PREPROCESS_SKILL)
        wts.extend([wt_base, wt_pre])

        truth = get_ground_truth(wt_base)
        results["ground_truth"] = truth
        print("Ground truth:", truth)

        # 3 replicates each for A (baseline slash) and B (preprocess slash)
        for rep in range(1, 4):
            for label, wt, tools, allowed, prompt in [
                ("A_baseline_slash", wt_base, "Bash", ["Bash(git *)", "Bash(pwsh *)"], PROMPT_SLASH),
                ("B_preprocess_slash", wt_pre, "Bash", ["Bash(git *)", "Bash(pwsh *)"], PROMPT_SLASH),
            ]:
                print(f"Running {label} rep {rep}...")
                res = run_claude(wt, prompt, tools, allowed)
                res["label"] = label
                res["rep"] = rep
                res["check"] = check_answer(res["result"], truth)
                results["runs"].append(res)
                print(
                    f"  rc={res['rc']} turns={res['num_turns']} wall={res['wall_s']}s "
                    f"cost=${res['cost_usd']} out={res['output_tokens']} ok={res['check']['all_ok']}"
                )

        # Extra probe 1: B with --tools "" (no Bash tool given to Claude!)
        print("Running B_preprocess_no_tools...")
        res_nt = run_claude(wt_pre, PROMPT_SLASH, "", None)
        res_nt["label"] = "B_preprocess_no_tools"
        res_nt["rep"] = 1
        res_nt["check"] = check_answer(res_nt["result"], truth)
        results["runs"].append(res_nt)
        print(
            f"  rc={res_nt['rc']} turns={res_nt['num_turns']} wall={res_nt['wall_s']}s "
            f"cost=${res_nt['cost_usd']} ok={res_nt['check']['all_ok']}"
        )

        # Extra probe 2: B without explicit /aaa-brief slash (auto skill invocation via Skill tool)
        print("Running B_preprocess_auto_skill...")
        res_auto = run_claude(wt_pre, PROMPT_AUTO, "Skill,Bash", ["Skill", "Bash(git *)", "Bash(pwsh *)"])
        res_auto["label"] = "B_preprocess_auto_skill"
        res_auto["rep"] = 1
        res_auto["check"] = check_answer(res_auto["result"], truth)
        results["runs"].append(res_auto)
        print(
            f"  rc={res_auto['rc']} turns={res_auto['num_turns']} wall={res_auto['wall_s']}s "
            f"cost=${res_auto['cost_usd']} ok={res_auto['check']['all_ok']}"
        )

        # Extra probe 3: agy compatibility
        print("Running agy compatibility probe...")
        results["agy_compat"] = run_agy_compat(wt_pre)
        print("  agy:", results["agy_compat"]["response"].strip()[:200])

        out_path = OUT_DIR / "results.json"
        out_path.write_text(json.dumps(results, ensure_ascii=False, indent=2), encoding="utf-8")
        print(f"Saved results to {out_path}")
    finally:
        for wt in wts:
            subprocess.run(["git", "worktree", "remove", "--force", str(wt)], cwd=REPO, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        shutil.rmtree(tmp_root, ignore_errors=True)


if __name__ == "__main__":
    main()
