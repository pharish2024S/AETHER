# Working on AETHER

The user sets the goal. Carry one requested change through implementation, verification and review. Resolve routine technical decisions locally. Ask about missing product decisions only if they block progress. The example in docs/next-mission.md is a backlog item until requested.

## Start each mission

1. Check the repository root, branch, git status and diff. Use the open worktree. Preserve unrelated changes. Never reset a dirty worktree or switch to another copy to get past a conflict.
2. Read the relevant parts of README.md and docs/moons.md. Trace the running path from project.godot through observatory.tscn, world/observatory_start.gd and world/explorer.gd. The legacy main.tscn opens the sandbox.
3. Translate the goal into observable acceptance criteria. Inspect existing tests and add a failing check for the requested behavior where possible. Keep independent checks for established features.

## Implement and verify

- Use Godot 4.8, typed GDScript and GL Compatibility. Give dictionary reads explicit types. Keep the 1200 by 750 HUD usable on a Surface Laptop 3. Test finite camera projections, centered arrivals, no passive rotation, F preserving the pose, and X stopping immediately for navigation changes.
- Keep kilometres and seconds in double precision until camera-relative conversion. Preserve the separate sandbox and dated clocks. Identify data sources and limits. Do not silently substitute synthetic events for missing observations. Keep the bundled launch offline.
- Reuse the existing catalog and travel controller. Archive entries have no vectors. Do not enable travel to them without complete data. Keep heavy searches outside frame rendering and bound their work.
- Run the relevant script first, for example `godot --headless --script tests/moons.gd` after import. On Windows use the console executable found by tools/verify.py or the GODOT4 environment variable.
- Finish with `python tools/verify.py` from the repository root. It imports the project, starts it, discovers tests/*.gd, checks success summaries and runs Git whitespace checks. Add new suites with a final line such as `12 navigation checks, 0 failures` and exit nonzero on failure. Diagnose, fix and rerun. Keep failed checks visible.
- Inspect the final diff and new files, including Godot .uid and .import sidecars. Exclude .godot, builds, logs, credentials and private settings. Preserve the settings directory across version bumps.

## Handoff

Report changed behavior, checks actually run, failures or limits and one short in-app verification route. A headless run cannot measure laptop FPS or prove rendered quality. For graphics changes use Start-AETHER.cmd and Start-AETHER.cmd benchmark on the target laptop when available. Keep commits, publishing, merges and pushes under the user's control unless requested.
