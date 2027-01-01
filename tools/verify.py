"""Run AETHER's offline Godot checks from a terminal or a coding agent."""
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def find_engine():
    folder = Path.home() / "Downloads"
    name = "Godot_v4.8-stable_win64"
    candidates = [
        folder / (name + ".exe") / (name + "_console.exe"),
        folder / (name + "_console.exe"),
        shutil.which("godot4"),
        shutil.which("godot"),
    ]
    if os.environ.get("GODOT4"):
        candidates = [os.environ["GODOT4"]]
    for exe in candidates:
        if exe and Path(exe).is_file():
            return str(Path(exe).resolve())
    raise SystemExit("Set GODOT4 to your Godot 4.8 console executable.")


def execute(args, env):
    print(">", *args, flush=True)
    try:
        result = subprocess.run(args, cwd=ROOT, env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, timeout=180,
                                encoding="utf-8", errors="replace")
    except (OSError, subprocess.TimeoutExpired) as exc:
        raise SystemExit(str(exc)) from exc
    if result.returncode or re.search(r"ERROR:|^FAIL\b", result.stdout, re.M):
        print(result.stdout)
        raise SystemExit("Check failed. Fix the error and rerun verification.")
    return result.stdout


def main():
    exe = find_engine()
    # Keep the pilot's settings and reports out of test runs.
    with tempfile.TemporaryDirectory(prefix="aether-tests-") as folder:
        env = dict(os.environ, APPDATA=folder, XDG_DATA_HOME=folder)
        version = execute([exe, "--version"], env).strip()
        print(version)
        if not version.startswith("4.8."):
            raise SystemExit("Use Godot 4.8 for this checkout.")
        print(execute([sys.executable, "tools/test_atlas_import.py"], env).strip())
        command = [exe, "--headless", "--path", str(ROOT)]
        execute(command + ["--import"], env)
        execute(command + ["--quit-after", "5"], env)
        suites = sorted((ROOT / "tests").glob("*.gd"))
        if not suites:
            raise SystemExit("Missing test scripts.")
        total = 0
        for suite in suites:
            path = suite.relative_to(ROOT).as_posix()
            log = execute(command + ["--script", path], env)
            summary = re.search(r"^([1-9]\d*) [^\n]*?checks(?: passed)?, 0 failures.*$", log, re.M)
            if not summary:
                print(log)
                raise SystemExit("Missing success summary in " + path)
            print(summary[0])
            total += int(summary[1])
        if (ROOT / ".git").exists():
            # The checkout may be owned by the host account while verification
            # runs under a sandbox account. Scope the exception to these exact
            # checks; never weaken Git's global ownership protection.
            safe_directory = ROOT.as_posix()
            git = ["git", "-c", f"safe.directory={safe_directory}"]
            execute(git + ["diff", "--check"], env)
            execute(git + ["diff", "--cached", "--check"], env)
        print(f"PASS  {total} checks across {len(suites)} suites. Headless only.")


if __name__ == "__main__":
    main()
