import json
import os
from pathlib import Path
import subprocess
import sys
import time


root = Path(__file__).resolve().parent
out = root / "out"
profile = root / "profile"
profile.mkdir(exist_ok=True)
temp = root / "tmp"
temp.mkdir(exist_ok=True)
system = Path(os.environ["SystemRoot"])
env = {
    "SystemRoot": str(system),
    "WINDIR": str(system),
    "PATH": str(system / "System32"),
    "USERPROFILE": str(root),
    "APPDATA": str(profile / "roaming"),
    "LOCALAPPDATA": str(profile / "local"),
    "TEMP": str(temp),
    "TMP": str(temp),
    "PYTHONUTF8": "1",
    "PYTHONDONTWRITEBYTECODE": "1",
    "LAST30DAYS_CONFIG_DIR": str(profile / "config"),
    "LAST30DAYS_TRUST_PROJECT_CONFIG": "false",
    "LAST30DAYS_SKIP_KEYCHAIN": "1",
    "FROM_BROWSER": "off",
    "REDDIT_BROWSER_CONSENT": "false",
    "LAST30DAYS_DISCOVERY_QUEUE": "off",
}
if (system / "System32" / "gh.exe").exists():
    raise SystemExit("Unexpected gh.exe on isolated PATH")

name = sys.argv[1]
command = [
    sys.executable,
    str(root / "src/skills/last30days/scripts/last30days.py"),
    "--no-browser-cookies",
    f"--save-dir={out / 'engine'}",
    *sys.argv[2:],
]
started = time.perf_counter()
with (out / f"{name}.stdout").open("wb") as stdout, (out / f"{name}.stderr").open("wb") as stderr:
    try:
        result = subprocess.run(command, env=env, cwd=root, stdout=stdout, stderr=stderr, timeout=600)
        exit_code = result.returncode
    except subprocess.TimeoutExpired:
        exit_code = 124
summary = {"command": command, "seconds": round(time.perf_counter() - started, 3), "exit": exit_code}
(out / f"{name}.run.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
print(json.dumps(summary))
sys.exit(exit_code)
