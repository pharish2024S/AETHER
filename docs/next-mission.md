# Next Codex mission • ATLAS moon eclipse scout

Give the pilot a useful answer to “Which moon should I visit to see its parent block the Sun?” Work from the installed moon directory and bundled Horizons day. This is a suggested next feature.

## Behavior

- Add an explicit scan action to the directory, with an accessible way to cancel. Search the selected parent or all systems over the remaining dated interval, using only flyable satellites. Keep NASA mode, sandbox, the Jupiter Shadow watch and the Moon lesson separate.
- Find periods when the parent covers the Sun from the moon's center. Use double-precision parent-minus-moon and Sun-minus-moon displacements. Require a foreground parent. Compare apparent angular radii and separation, handle grazing events, and distinguish partial from total coverage. Sample at a documented cadence and refine bracketed contacts. Treat events open at either boundary as clipped.
- Group consecutive hits into windows. Rank by maximum coverage and duration with deterministic ties. Show up to three results with moon, parent, estimated UT, duration and a short reason for the ranking. Handle no matches and the end of the data. Mark results as geometric estimates.
- Clicking a result should frame that moon at peak coverage, pause, and offer a return to the previous time and destination. Never move the camera while scanning. Use a bounded incremental job or an isolated worker with cancellation. Discard stale results after a mode, source or filter change. Leave the UI responsive and reuse data between identical scans.
- Do not download new observations or introduce an API key. Keep the catalog-only entries searchable.

## Proof of completion

Test synthetic aligned, grazing, clear and behind-observer cases independently of the supplied ephemeris. Cover boundary clipping, ranking, empty results, cancellation, stale results, and a reversible jump using real scene controls. Check that a reported event agrees with the rendered shadow geometry within documented tolerances. Compare the existing Jupiter scout before and after. Run the complete automated verification and document any remaining visual checks.

## Starting a local task

Open AETHER.code-workspace in VS Code. In a new Codex task paste the following.

> Read AGENTS.md and docs/next-mission.md. Implement the ATLAS moon eclipse scout end to end. Write acceptance tests, run python tools/verify.py, fix any regressions, and review the diff. Leave changes local and report how I can try it.

For later work, replace this brief with one new goal, visible behavior and acceptance checks. Start a new task with the same instructions and the updated goal.
