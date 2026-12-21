# AETHER • Orbits

A Windows-friendly Godot starter for a Solar System explorer. The first playable scene is Jupiter with Io, Europa, Ganymede and Callisto. ATLAS finds the best views of simultaneous moon transits in this fictional timeline. Everything runs locally. No account, Python installation, network, language model or API key is needed to play.

## First run on Windows

1. Extract the project ZIP into a fresh folder separate from Followthrough.
2. Get the standard [Godot 4.8 Windows x86_64 editor](https://godotengine.org/download/windows/) and extract its ZIP. Open the editor.
3. In Project Manager, click **Import** and choose the extracted `project.godot`. Import and edit. Wait for the textures to load.
4. Press **F5** to run the project. The scene is built at runtime, so the editor can appear empty until you press Play. Click inside the running game for keyboard control.
5. Look for **7 matches / 30 days**. Press **1** for Io and Callisto on simulation day 1 at 19:30. Press **P** to replay their crossing from the beginning. It stops automatically. Use **Home** at any time to restart.

The default viewport is 1200 × 750 and uses Compatibility rendering. For a smaller window without changing the HUD use the window override settings. To monitor performance, open the Godot debugger's Monitors tab while running.

## Try the new system

The app starts at Jupiter as before. Press **T** to switch to Earth, then **P** to watch a 24-second lunar cycle from the direction of Earth. ATLAS computes the next occurrence of each principal phase. Select one to advance the clock and pause. The four times always refer to the *next* occurrence.

| Earth system controls | Action |
|---|---|
| 1, 2, 3 | Track Earth, Moon or Sun |
| Right drag and wheel | Orbit your target and zoom |
| Escape | Restore the default viewing angle |
| Space | Pause or resume |
| P | Track the Moon for one phase cycle and pause |
| [ or ] | Leave cycle playback and adjust the speed |
| Home | Return to Earth on day zero |
| H | Toggle the controls |
| T | Return to Jupiter at the current simulation time and scan again |

This is an Earth-centered frame with a common simulation clock. The systems have separate local cameras. Switching views stops the active replay and keeps the current time. The default Moon camera follows the Earth-facing side. The illumination fraction always refers to that view, even when you orbit the Moon manually. A new Moon is mostly dark and the full Moon is bright.

The Sun direction follows a circular yearly model. The Moon orbits in the same plane every 27.32 days, yielding a 29.53-day phase cycle. The day-zero positions are illustrative. Eclipses, shadows, orbital inclination, light travel time and gravitational interactions are omitted. Times are relative, with no connection to a real calendar. A bright disk directly behind a new Moon is an artifact of the coplanar model.

## Jupiter controls

| Action | Input |
|---|---|
| Inspect the three best matches | 1, 2 or 3 |
| Replay selected crossing | P |
| Run ATLAS from current simulated time | R |
| Pause or resume | Space |
| Slow down or speed up | [ or ] |
| Switch between telescope and flight | F |
| Move in flight | WASD, Q down, E up, Shift for faster flight |
| Look around | Hold the right mouse button and drag |
| Zoom in observer view or adjust flight speed | Mouse wheel |
| Jump to a close-up | Fly to buttons. Moon visits pause time |
| Return to observer | O or Esc |
| Hide or show interface | H |
| Reset timeline and run the initial mission | Home |

The observer looks down the positive Z axis toward Jupiter. The camera uses parallel lines of sight to make the visual transit geometry match the search. Switching to perspective flight moves the eye closer to Jupiter. You can fly through objects. Press O to recover.

## Inside ATLAS

1. The scout computes each moon's full-disk crossing intervals analytically, then intersects every pair.
2. It evaluates 23 candidate times inside each overlap, rejects poorly separated silhouettes and ranks views using separation, clearance from Jupiter's edge and duration.
3. If fewer than three useful events turn up in 30 days, it tries 60 days, then 120. It stops even if no event meets the criteria.
4. The screen shows up to three results. Each scan replaces the local `user://latest_scan.json` report. Replays use the same position calculations as the search. Ranking scores express viewing preferences, not probabilities.

This is a bounded, rule-based search. It runs once on launch and when requested. There is no persistent scheduler or language model. The optional command below runs the same mission without graphics and then exits.

## Optional developer commands

Open the extracted folder containing project.godot in VS Code. In PowerShell, replace the first line with the location of your extracted Godot console executable. No virtual environment is required.

```powershell
$godot = "C:\path\to\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --import
& $godot --headless --script tests/run.gd
& $godot --headless --script tests/orbits.gd
& $godot --headless --script atlas/run.gd -- 0
```

The final number is the starting simulation day. Try 60 to change the window. The command prints the location of its JSON report. Tests also write the default example report. Copy any report worth keeping before a new scan.

## Jupiter model

Distances use Jupiter's equatorial radius as one scene unit. The clock counts simulated days from a fictional starting alignment. The moons follow circular, coplanar paths at approximately constant sidereal rates. Jupiter is slightly flattened. Surface art and the background sky are generated illustrations. The model ignores light time, mutual gravity, observer motion and orbital perturbations. ATLAS detects the moons themselves crossing the disk. It does not calculate their shadows. Do not use this build to predict real observations.

Reference values for [Jupiter's radius](https://ssd.jpl.nasa.gov/planets/phys_par.html), [satellite orbital sizes](https://ssd.jpl.nasa.gov/sats/elem/sep.html) and [moon radii](https://ssd.jpl.nasa.gov/sats/phys_par/) come from JPL. The approximate sidereal periods are sandbox constants. The textures are included. Optional art/bake.py regenerates them with NumPy, SciPy and Pillow.

## Where to develop next

- world/jovian.gd contains the four-moon catalog and orbital math. Keep this deterministic fixture, then add a separate catalog keyed by body ID and parent ID.
- world/explorer.gd builds the scene, camera and clock. world/hud.gd owns the controls.
- atlas/scout.gd contains the autonomous search. atlas/run.gd is its command-line entry point.
- tests/run.gd checks orbital and search invariants, saved results, camera changes and replay timing.

The Earth-centered view is in world/solar_view.gd. The orbital model lives in world/solar.gd. Next, bring in the remaining planets, dwarf planets, satellite and small-body catalogs. For a real observing mode, validate a dated transit against [JPL Horizons](https://ssd.jpl.nasa.gov/horizons/) before presenting calendar dates. An observation planner can then choose search tools, keep mission history and revise a plan when the available data are insufficient.

## Earth system credits

- Earth surface map from [Three.js examples](https://threejs.org/examples/textures/planets/earth_atmos_2048.jpg). The Three.js license is in art/three-license.txt.
- Moon surface map from [NASA Scientific Visualization Studio, CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/), Ernie Wright, NASA Goddard, LRO/LROC, Arizona State University. [Source texture](https://svs.gsfc.nasa.gov/vis/a000000/a004700/a004720/lroc_color_2k.jpg).
- The Sun is a stylized procedural texture generated with art/sun.py.
- See [NASA on lunar phases](https://science.nasa.gov/moon/top-moon-questions/), [Moon facts](https://science.nasa.gov/moon/facts/) and [JPL planetary parameters](https://ssd.jpl.nasa.gov/planets/phys_par.html).
