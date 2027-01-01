# AETHER Observatory • Explorer 2.3-preview

A Godot 4.8 Solar System explorer with two clocks. The sandbox starts at Jupiter with four moons and a synthetic transit search. The observatory uses a day of NASA/JPL Horizons positions. Both work offline without an account, API key or Python installation.

## Beyond Neptune

Press **B → Outer**. Select Pluto, Haumea, Makemake or Eris, then **Fly**. Watch for the cool blue band on the way out. Open **M → Pluto** for Charon, Styx, Nix, Kerberos and Hydra. In JPL mode, try **/** and ask ATLAS “Explore the Kuiper Belt”, “Compare Pluto and Charon” or “Fly to the smaller one” after the comparison.

The [outer map](docs/map.md) uses a sample of 2,476 trans-Neptunian objects. The flight view exaggerates object sizes for visibility. The bundled JPL positions cover one day. The map time lapse and sandbox use orbital estimates.

## Explorer controls

**Esc** reveals the controls in JPL orbit view. In free flight it releases the cursor. Right-click empty space to resume mouse look. **X** brakes immediately. The progress line during cinematic travel shows elapsed flight time. The orbit readout measures height above the selected target’s reference sphere. Free flight identifies the nearest surface. The JPL sidebar shows center-to-center distances, catalog orbital periods and a shortcut to the relevant moon directory or system map. The separate Jupiter shadow search uses two-minute samples. Press **F3** for diagnostics.

The observatory pauses at the end of the bundled day. **Replay** restarts that day at your current destination. **Reset** goes back to Earth. Switch to the sandbox with **N**.

## Ask ATLAS • 2.3 preview

Press **/** or choose **Ask ATLAS** in the JPL observatory. The chat holds the clock and stops manual motion while you type. Press **Enter** to send and **Esc** to close. Try these conversations.

- **Compare Ceres and Vesta** → **Fly to the smaller one**. ATLAS compares catalog radii, measures the distance between centers at the current JPL time and remembers the pair. Vesta shows false-color topography. Both bodies now approach on the day side.
- **Find eclipses around Jupiter** → **Show it**. Reopen ATLAS and type **Return** to restore your previous destination, camera angle, zoom, time and playback speed. Free flight resumes at rest. The Moon Directory shares this return point. Leaving JPL mode clears it.
- **Show me the best eclipse** scans all flyable moons, ranks the results and pauses at the best sampled peak automatically. Use **Cancel** during the scan or close the panel to stop it.
- **Where am I?** reports the nearest body and selected destination. **Fly to Titan** uses the existing camera controls. **X** still stops a flight.

### Use Tools and combine actions

Open **Tools** for camera controls, time, maps, star labels, the solar disk and eclipse searches. The same controls work through chat. Try **Show me what’s beyond Neptune**, **Slow everything down**, or **Show me the sunny side**. Zoom and lighting controls require orbit view.

- **Compare Europa and Titan** → **Fly me to the larger one**. “Fly to”, “fly me to” and “take me to” use the same comparison. Or type **Compare Europa and Titan then fly me to the larger one** in one message.
- **Bring me closer to Saturn** previews a flight and zoom. **Take me through the asteroid belt** from Earth plans a crossing toward Jupiter and frames the belt. ATLAS checks that the flight actually crosses the belt.
- **Find an eclipse around Jupiter, slow down time, and return me to Earth when it's over.** Choose **Start plan**. ATLAS searches for a complete event remaining in the JPL day, frames the moon just before the eclipse, plays through the estimated end and flies to Earth. If there is no complete event, ATLAS stays put. Slow playback can take several minutes. Use **]** to speed it up.
- Type **then** between supported actions to preview up to six steps. Combine comparisons, flights, zoom, day side, star labels, belt framing and clock controls. Maps and the moon directory open separately. ATLAS can only perform registered actions. Check the preview and press **Start plan** or type **Cancel**. A failed step cancels the rest. **Activity** records progress.
- Press **X** in the flight view or choose **Stop plan** in chat to take over. **Undo** restores the camera and clock from before a flight, view adjustment, clock change or completed plan. Up to eight views are kept for this JPL session. Stars, saved places and watches are separate.

### Try the copilot

- **What is Jupiter’s largest moon?** → **Save it** → **Fly there**. ATLAS checks the moons with usable position data. **Memory** lists saved destinations, stored as IDs in `user://atlas_places.json`. Remove individual places there or type **Forget Ganymede**.
- **Give me a tour of Saturn’s moons** → **Start tour**. Each next stop is the closest remaining eligible body by center distance at planning time, up to four stops. The tour waits eight seconds after each arrival. Open chat to hold at a stop. Press **X** to interrupt. Try **Tour saved**, **Tour outer**, or **Tour Io, Europa and Titan**.
- **Watch eclipses around Jupiter** → **Esc**. The watch runs while the observatory is open. **Activity** records alerts, and **Discoveries** shows the estimated timeline. Choose a peak to inspect it. The watch never jumps the clock itself. Type **Stop watching** to end it. Rewinding recomputes the watch. Leaving JPL or reaching the last sample ends it.
- **Find the next eclipse around Jupiter and take me there** scans in peak-time order and frames the result. **Surprise me** ranks events and waits for you to choose **Show it**. Closing chat cancels an unfinished one-time scan.
- **Why does the Moon have phases?** estimates the fraction of the visible disk lit by the Sun using the phase angle at the Moon. See [NASA’s guide to phases](https://science.nasa.gov/moon/moon-phases/). **What if Earth were where Jupiter is?** estimates sunlight and the length of a circular orbit without changing the simulation.

The observatory tools work offline. Eclipse searches cover the remainder of the bundled UT day at two-minute intervals. Results estimate how much of the Sun a parent blocks at a moon’s center. Short events can be missed. By default, ATLAS ranks coverage first, then duration within the search window. A new search is needed if the clock changes before you view the result.

### Expand the local science library

From the project root, run `python tools/atlas_import.py` with Python 3.10+ and an internet connection. This takes a few minutes. Launch or restart AETHER, open **/** in JPL mode and type **library**. Try **What is an event horizon?**, **What is a neutron star?** or **What is a habitable zone?** The archive works offline after the import. For more flexible wording, install `all-minilm` with Ollama, enable Local AI and run `python tools/atlas_import.py --offline` to fill missing vectors.

For daily checks, run `python tools/atlas_import.py --watch` in a separate terminal. Stop it with Ctrl+C. See [source limits, update options and verification](docs/research.md). The importer never changes the observatory clock.

### Ask a science question

Press **/** in JPL mode and ask **Why does Saturn have rings?** ATLAS searches 38 built-in notes and any NASA Science articles you import. With AI off, it shows the closest notes and links. With Local AI on, Qwen3 can summarize those notes. Click **Read note** to check the wording offline. Clicking the **NASA** title opens the original page in your browser and needs internet access.

- Try **Why is Io so volcanic?**, **What are Titan’s lakes made of?** or **Why is it red?** while looking at Mars.
- **Research why the Moon has phases** searches notes. **Why does the Moon have phases?** still gives the current simulated illumination. The **research** prefix always requests reading, even if the rest of the message resembles a flight command.
- When no note matches, try a narrower topic. **Ask** followed by a question requests an explicitly unsourced answer from Local AI. A generated answer can contain mistakes even with a source link.

For optional semantic search, run `ollama pull all-minilm` once. With Local AI on, **Hybrid search** combines similarity in meaning with keyword relevance. **Keyword search** works with Qwen3 alone. Neither path needs a paid service. See [how retrieval works](docs/research.md).

### Optional local conversation

Install [Ollama for Windows](https://ollama.com/download/windows), start Ollama and run `ollama pull qwen3:1.7b` once. The [model](https://ollama.com/library/qwen3:1.7b) is a separate download. In ATLAS, click **AI off** to enable it for this session. Ask “Why does Saturn have rings?” or “Could you point the ship toward Neptune?”. If Ollama is unavailable the built-in commands still work. Click **Local AI on** to turn it off and clear the model’s short conversation memory.

**Choose a viewpoint.** In orbit, ask for the hemisphere in shadow, a half-lit view, the side that faces a moon’s planet, or a relative turn in degrees. If AI is off and ATLAS cannot parse the request, choose **Enable Local AI and retry** to send it to Ollama on this PC. The model selects a reference and an angle for the current body. Review the proposal, adjust it if needed and choose **Start plan**. Open **Tools → Choose a viewing angle** for the same controls without Ollama.

- **Sun** measures the angle from the direction of the Sun. At 0° the camera faces the illuminated hemisphere, at 90° the terminator crosses the disk and at 180° you see the night side. The displayed fraction assumes a distant observer and a spherical body without eclipses. The night side may appear almost black.
- A **moon’s parent** is a separate reference. For the Moon, 180° from Earth shows the far side regardless of sunlight. **Current view** turns from your current camera position. The move preserves zoom and simulation time. Use **Undo** to restore the original view.
- The proposal is a single viewpoint for the current target at the current simulation time. Check the target in the preview. The camera does not keep tracking the reference as time advances. For another body, fly there first.

Direct commands such as **Fly to Mars** still run immediately. For other wording, the optional model can suggest a single supported action, including camera and time adjustments. The app requires confirmation. It uses a named target or a remembered target for a follow-up such as “it”. Model explanations are labeled and can contain mistakes. They cannot execute commands. Research summaries use a separate read-only channel. Use the built-in tools for measurements and the data window shown in AETHER.

With Local AI enabled, research sends the question and up to two notes to local Ollama. Other AI requests can include selected catalog facts and up to three recent unsourced exchanges. These requests go to `127.0.0.1:11434`. It uses two inference threads and releases its keep-alive after 90 seconds. Closing chat cancels a pending request. Chat history and activity stay in memory for the current JPL session. Only explicitly saved places persist across launches. The app does not run a background service after exit.

After importing in Godot, run `python tools/verify.py` for offline tests. With Ollama running, `godot --headless --script tools/atlas_smoke.gd` runs 13 checks, including a flight and a clock change that must wait for confirmation. Use the Godot console executable in place of `godot` if needed.

## Fly through the main belt

The main belt is always present in the 3D explorer. Look along the plane of the planets for an amber band, or press **L** in orbit to frame it above the planet. From Jupiter and beyond, look back toward the Sun. Press **V** in JPL mode for a day-side view.

Fly from Earth to Jupiter in the main explorer. The crossing happens automatically. When **Main belt** appears, press **F** to take control, use **WASD** to pass between rocks, scroll to change speed and press **X** to brake. Press **G** to resume the trip to your selected destination. **H** hides the controls for an uninterrupted view. The **F4** fine detail setting adjusts how far the rocks are drawn.

The distant band is an enhanced visualization with illustrative grains between catalog objects. The larger rocks follow estimated orbits from the same offline JPL sample as the map. Their sizes are exaggerated, their shapes are illustrative and they do not collide with the camera. Ceres and Vesta retain their separate destination models. See [the belt notes](docs/map.md) for the scale and time conventions.

## System map preview

Press **B** to open the solar system map; its independent orbital estimate starts automatically at five simulated days per second. Press **R** for a 58° tilt or right-drag to rotate. Press **Space** to pause or resume, and **Reset** to return to the original instant. Select the Sun, a planet, **Ceres** or **Vesta** and fly there even while the estimate is moving. Choose **Main belt** to inspect a sample of 3,000 JPL objects. **Locate nearest** continuously ranks the sample against the displayed three-dimensional Mars position. Ceres and Vesta use bundled NASA/JPL Horizons states and documented Dawn surface products; the remaining sampled belt objects stay inspection-only. See [map controls and data limits](docs/map.md).

## Moon directory

Press **M** or click **Moons** in the main explorer. Type **Titan** and press **Enter** to fly to the selected result. Try **Saturn** with **Flyable only** or search a designation such as **S/1979 J2**. **Esc** returns without flying. The directory stops manual motion and holds the simulation clock while open.

The offline snapshot lists 461 moons, including Earth’s Moon and the Pluto system. You can fly to 31. The remaining 430 entries provide discovery information. See [data and artwork credits](docs/moons.md).

## Developing with Codex

Open **AETHER.code-workspace** in VS Code. Choose **Tasks → Run Task → AETHER verify**, or run `python tools/verify.py` from the project root using Python 3.10+ and Godot 4.8. Set `GODOT4` to the full path of the Godot console executable if automatic detection fails. Windows launch and benchmark tasks are included. [AGENTS.md](AGENTS.md) describes the coding workflow and [the map guide](docs/map.md) explains the two clocks and data sources.

## Flight and performance

Use **F4** to set the 3D resolution from 70% to 100%. The HUD retains its original resolution. For a lighter preset, try 80% with **Fine terrain & solar effects** off. The Windows build keeps the 1.3 settings directory. **F3** now reads engine FPS even when parked in orbit.

Short movement taps integrate acceleration and braking over each frame. The wheel respects fractional trackpad events when provided by the device. Mouse and scroll sensitivity now apply to orbit and free flight. Opening F4 stops manual movement. Close it with **F4** or **Esc**, then release any held movement keys before flying. **X** still stops instantly.

Very small objects skip mesh and lighting updates once their projected diameter falls below about 0.3 pixels. The selected destination remains active. The simulation still tracks every object for navigation and eclipse geometry.

### Adaptive graphics

Try `.\Start-AETHER.cmd adaptive` for one launch. To make it the default, start normally and turn on **Adaptive graphics** in **F4**. Turn it off to restore your saved manual settings, or launch once with `.\Start-AETHER.cmd manual`.

Adaptive mode draws the interface at window resolution and starts the 3D view near 1200 × 750. It aims for 60 FPS. Each step up takes about seven seconds of smooth frames. Slower frames reduce the resolution and can disable extra shading. After a drop, the controller waits at least 40 seconds before trying to increase quality again. The nominal 3D range is 840 × 525 to 2400 × 1500, subject to window size and engine limits. At 100% and above, look for cloud shadows on Earth and smoother ring detail on Saturn.

Use **F3** to watch the current 3D resolution, FPS and p95 frame time during flight or in orbit. Check performance with the window maximized and ATLAS in use. Sampling pauses while settings are open or the window loses focus. The standard benchmark still compares the original fixed presets.

### Cinema lighting

Run `.\Start-AETHER.cmd cinema` to try Cinema for one session. In a normal launch, turn on **Adaptive graphics** and then **Cinema** in **F4** to save your choice. Use `.\Start-AETHER.cmd adaptive` to try the previous adaptive setting for one session. The manual and benchmark launches do not activate Cinema.

In the JPL explorer, orbit Earth until you can see the boundary between day and night. Look for illuminated cities behind clouds and a thin rim of daylight over the horizon. Try the Moon at a low sun angle for crater shadows, Saturn for ring transparency, and the Sun for coronal streamers. Press **H** to hide the controls. **F3** shows the active quality. If sustained slow frames push the resolution below 100%, the controller sets Cinema on hold and restores the normal maps and lighter shaders. It can resume Cinema automatically as frame times improve. The first use loads the extra maps, which stay cached until exit to avoid repeated loading during flight.

The extra textures ship in the patch. The source images are composites from different dates. Clouds drift for illustration and do not represent current weather. Shading, city glow, lunar terrain self-shadowing, ring transmission and solar streamers are visual approximations. They do not change the orbit or eclipse calculations.

- **Daylight** · NASA Earth Observatory, Reto Stöckli, NASA GSFC. [Blue Marble Next Generation, December 2004 with topography](https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-topography/), resized from 5400 × 2700 to 4096 × 2048.
- **Clouds** · NASA Earth Observatory, Reto Stöckli, NASA GSFC. [The Blue Marble (2002)](https://science.nasa.gov/earth/earth-observatory/the-blue-marble-true-color-global-imagery-at-1km-resolution/), 2048 × 1024 cloud composite.
- **Night lights** · NASA Earth Observatory, [Black Marble 2016](https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/), 3600 × 1800 color composite from Suomi NPP VIIRS.

### Weather in Cinema

Fly to Jupiter in the JPL explorer and zoom toward the Great Red Spot. Look for rotating filaments inside the oval and opposing drift in adjacent bands. On Venus, Saturn, Uranus and Neptune, the existing maps carry progressively different amounts of fine cloud texture. Fly to the Sun and orbit around its edge to see arches above the surface. **Space** freezes the motion and the speed controls change its pace.

These are accelerated illustrations tied to the simulation clock. Local winds and plasma are synthetic. JPL positions, eclipse estimates and the separately dated solar imager are unchanged. The Sun uses one observed disk folded over both hemispheres. Motion and color do not reconstruct current conditions or the invisible hemisphere.

- **Jupiter** · [Cassini cylindrical mosaic, PIA07782](https://science.nasa.gov/photojournal/cassinis-best-maps-of-jupiter-cylindrical-map/), NASA/JPL/Space Science Institute. The map is cropped to 3600 × 1800. The storm rotates in a local ellipse. Staggered backtraces move cloud structure through a velocity field of zonal jets and smaller eddies.
- **Sun** · [The Active Region Trio, October 2011](https://svs.gsfc.nasa.gov/3923/), NASA Goddard Scientific Visualization Studio, Tom Bridgman, SDO/AIA 171 Å. The 4096 × 4096 red channel of frame SDO_SDO3energized.02500.jpg drives false-color emission. Animated cells and 210 arches in one mesh illustrate plasma motion. The loops are anchored to the model and hidden behind the solar disk by depth testing.
- **Procedural textures** · The offline generator in `art/weather.cpp` builds periodic wind, tracer and cell maps. It transports dye for 56 steps along a prescribed flow. The game samples the saved maps with mipmaps and needs no C++ toolchain. It does not run a fluid or magnetic field solver.

Use **F3** during ordinary exploration to assess the new effects. The regular flight benchmark runs with Cinema disabled. Adaptive quality hides the arches and restores the original Jupiter and Sun textures below 100%. The extra textures remain cached for the session. Launch with `adaptive` to avoid loading them entirely.

### Compare settings on your laptop

Run this from the project folder in PowerShell.

```powershell
.\Start-AETHER.cmd benchmark
```

Keep the window in the foreground. Each pass warms up for two seconds, then orbits Earth, flies to Saturn, orbits Saturn, flies to Jupiter and orbits Jupiter. The same route runs at full resolution with detail, then 80% with fine effects off. The two passes take about 52 seconds plus startup. Press **Esc** to cancel. Launching without the benchmark argument opens normal exploration.

**Copy results** copies the JSON summary. The latest completed report is also saved to `user://flight_benchmark.json`. The test leaves F4 settings alone. Average FPS includes time between frames. Lower p95 frame times indicate smoother motion near the slow end of the distribution. The report counts frames taking over 50 ms. These are wall-clock measurements and include the 60 FPS cap, display synchronization and any interruptions. Keep the laptop plugged in for repeatable comparisons. In headless mode the test exercises the route without saving a hardware score.

## First flight

Launch **Start-AETHER.cmd**, then click **Saturn** on the left and let the flight finish. Press **H** to hide the interface. Right-drag to bring the rings edge-on, then press **V** to return to the sunlit view. The rings follow Saturn’s tilted equator and cast shadows in both directions.

The main view has 46 destinations across both clocks. Fourteen have direct shortcuts, all 31 flyable moons are available through the directory, and the system map enables flights to Ceres, Vesta and four outer dwarf planets. New planet and asteroid flights curve into view on the sunlit side. Saturn gets a wider frame for its rings. The **T** lesson remains a separate Earth, Moon and Sun simulation.

## Observatory controls

After arrival, try **V** to frame the day side. Your simulation time and pause state stay the same. Eclipses still block sunlight. Io starts in Jupiter’s shadow on the bundled day and is in sunlight by 01:00 UT. The eclipse indicator uses approximate spherical geometry.

| In the observatory | Action |
|---|---|
| **V** or **Day side** | Reframe the selected object after arrival in orbit mode |
| **K** or **Star names** | Toggle labels for bright stars, with up to nine names in the open center of the view |
| **F4** | Open camera and graphics settings. Turn off **Fine terrain & solar effects** to reduce shading work on integrated graphics |
| **H** | Hide or restore the interface |
| **Space** | Freeze or resume orbital motion and surface animation |

Small disks skip fine terrain shading. Mipmaps reduce fine texture detail with distance. The Windows launcher uses the source in the current folder.

## Try the observatory

1. Run **Start-AETHER.cmd** on Windows or open this checkout’s project in Godot 4.8 and press **F5**. Earth opens at 00:00 UT on 27 December 2026. Right-drag to orbit and scroll to zoom. Press **H** for an unobstructed view.
2. Select **Io shadow** in ATLAS. The camera frames Jupiter and pauses at 20:08 UT. Look for the small dark spot left of center. Press **Space** to watch the shadow travel across the disk. The clock stops at the end of the available day.
3. Choose **View solar disk** for a separate 171 Å ultraviolet image. The bundled frame was captured on 28 December 2026 at 02:46:58 UT. **Fetch latest image** requests a new frame from NASA SDO, with a one-minute cooldown. The old image stays visible on failure. The capture time is printed on the image. This optional action is the only in-game network request.
4. Press **Esc** to close the image. Press **N** to return to the Jupiter sandbox with its previous clock, speed and pause state. If you are in the local Earth/Moon lesson, press **T** first to return to Jupiter.

Earth blends day and night composites, drifting clouds, ocean highlights and a thin atmospheric glow. The ocean mask estimates water from the color of the day map. Saturn’s shadow on the rings uses the Sun’s apparent size and a screen-space filter. The warm light within that shadow is illustrative. Cloud movement, surface orientation, shadows and color are illustrative. The 3D Sun uses a stylized projection of the bundled SDO image and procedural granulation. Its far side repeats the visible hemisphere. Updating the separate solar viewer leaves this texture unchanged. The solar image and the orbital playback use independent timestamps.

### Data and reproducibility

The [Horizons API](https://ssd-api.jpl.nasa.gov/doc/horizons.html) supplied heliocentric position and velocity samples for all eight planets, 31 moons, Ceres, Vesta, Pluto, Haumea, Makemake and Eris. The Sun is the origin. The answers are interpolated between hourly samples. ATLAS compares the four moon shadow axes every two minutes and chooses the one closest to Jupiter's center among samples that intersect its sphere. The reported time is an estimate from this search. Precise contact times and visibility from a particular location on Earth require additional calculations.

To replace the bundled day, close the project and run `python tools/download_horizons.py 2026-12-27` with your preferred date, or omit the date for the current UTC day. This optional step needs Python 3.10+ and internet. The downloader records each query and replaces `assets/nasa/horizons.json` after validating all 45 responses. Reopen the project. Some days have no crossing. When exporting, include `assets/nasa/*.json` in the export preset's non-resource file filter.

## First run on Windows

1. Open the folder containing this branch’s `project.godot` and `observatory.tscn`. If you downloaded the repository ZIP, extract it first.
2. Use [Godot 4.8 for Windows x86_64](https://godotengine.org/download/windows/). Double-click **Start-AETHER.cmd** to import and run the source in this folder. It checks the `GODOT4` environment variable for the full executable path and then tries the standard extracted 4.8 folder in Downloads. It does not require a packaged game.
3. Alternatively, import this folder’s `project.godot` in Godot, open **AETHER Observatory - Solar System 2.3-preview** and press **F5**. Running the individual `main.tscn` scene with F6 opens the legacy sandbox.
4. Check for **OBSERVATORY 2.3-preview** under the logo and Earth in the center. Click the game window for keyboard control.
5. Press **N** to enter the Jupiter sandbox. Look for **7 matches / 30 days**. Press **1** for Io and Callisto on simulation day 1 at 19:30. Press **P** to replay their crossing from the beginning. It stops automatically. Use **Home** at any time to restart.

The default viewport is 1200 × 750 and uses Compatibility rendering. For a smaller window without changing the HUD use the window override settings. To monitor performance, open the Godot debugger's Monitors tab while running.

## Sandbox Earth and Moon

From the Jupiter sandbox, press **T** to switch to the Earth/Moon lesson, then **P** to watch a 24-second lunar cycle from the direction of Earth. ATLAS computes the next occurrence of each principal phase. Select one to advance the clock and pause. The four times always refer to the *next* occurrence.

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

The Sun direction follows a circular yearly model. The Moon orbits in the same plane every 27.32 days, yielding a 29.53-day phase cycle. The day-zero positions are illustrative. The local shader can show illustrative shadows. This sandbox omits orbital inclination, light travel time and gravitational interactions. Times are relative, with no connection to a real calendar. A bright disk directly behind a new Moon is an artifact of the coplanar model.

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
| Orbit Jupiter or a centered destination | Right-drag. Move the mouse freely in flight to look around |
| Zoom in observer view or adjust flight speed | Mouse wheel |
| Travel to a body | Fly to buttons. The clock keeps its current play or pause state |
| Reset the Jupiter observer | O. Escape releases the cursor in free flight |
| Hide or show interface | H |
| Reset timeline and run the initial mission | Home |

## Universal free flight

Phase 3B.1 uses one physical-unit navigation controller in both environments.
Press **F** to toggle orbit/free flight. In free flight, **W/S** move forward
and backward, **A/D** strafe, **Q/E** descend and ascend, and the captured mouse
looks around. The mouse wheel changes the selected speed exponentially. **Shift**
provides a temporary 10x boost, **Ctrl** enables precision movement, **X**
stops immediately, **Escape** releases the mouse, and **H** toggles the HUD.
Press **F4** to open the collapsible camera settings panel. Its sliders apply
immediately and are persisted in `user://aether_navigation.cfg`.

The navigation readout shows current and selected speed, camera mode, nearest
cataloged body, and surface distance. Speed is stored in km/s and spans 1 m/s
through 1000c; display units switch between m/s, km/s, and c. Distances switch
between km and AU. Navigation uses real elapsed frame time and remains active
while the scientific simulation clock is paused or time-accelerated.
Default forward speed is 100% of selected speed; lateral and vertical movement
are 50%, with 0.15-second acceleration and 0.12-second deceleration.

Press **F3** for an optional diagnostic overlay containing authoritative and
rendered positions, target distances, velocity, frame displacement, projection,
render scale and FPS. Headless tests cover the transition math; use the manual
interactive check below for visual behavior.

## Cinematic interplanetary travel

Use a left panel shortcut or the moon directory to fly. Press **G** to
reframe a selected destination. Travel follows the simulated heliocentric
positions, including moving destinations, and settles at a radius/FOV-derived
viewing distance. **X** cancels travel, while **WASD/QE** interrupt it and return
control to free flight. Travel is independent of the simulation clock, so it
continues while the clock is paused.

The travel duration is logarithmically scaled from physical distance and can be
adjusted in the **F4** panel. The panel's travel settings apply immediately;
free-flight sensitivity, acceleration, deceleration, and speed controls are
preserved. The progress HUD reports destination, remaining distance, speed, and
ETA. The existing **T** Earth/Moon view remains as a compatibility route for
the original lunar-phase interface; it is not required for interplanetary
travel.

### Repeatable camera check

Open `tools/camera_check.tscn` in Godot and press **F6**. The camera orbits
Jupiter and visits Earth, the Moon, Io and Jupiter. At each stop it measures
on-screen drift for three seconds. Watch for sudden turns or stuttering and
move your cursor during the holds. Press **Enter** for the standard controls
or **R** at the end to replay. **F5** runs the regular explorer.

In Jupiter observer mode, right-drag to orbit. **F** enters free flight and
a second **F** restores the previous angle and zoom. **O** restores the ATLAS
view. After completing a trip, free flight remains relative to the destination.
**X** stops there even as the clock advances. If you look away and press **F**,
the camera holds the view. Press **G** to reframe the selected body.
The separate Earth and Moon view also follows its target in free flight.

### Manual cinematic travel check

1. Start in the Jupiter observer view and press **Io**. Confirm that the
   camera moves continuously and that Io grows into the arrival view without a
   teleport or fade.
2. Select **Earth**, press **G**, and watch the progress HUD. Repeat with **Sun**
   and **Moon**. Pause the simulation with **Space** during a trip; travel should
   continue while the orbital clock remains paused.
3. Press **X** during travel and verify the camera stops. Press **W**, **A**, or
   **D** to interrupt travel and resume manual flight.
4. Use **F4** to change travel duration limits and free-flight controls while
   the application is running. Changes should take effect immediately.
5. Judge cinematic smoothness, apparent growth, arrival angle, clipping, and
   collision avoidance interactively. Headless tests verify continuity and
   numerical behavior but cannot verify visual quality.

The sandbox observer looks toward Jupiter from the positive Z axis. The camera uses parallel lines of sight to make the visual transit geometry match the search. Switching to perspective flight moves the eye closer to Jupiter. You can fly through objects. Press O to recover.

### Manual navigation check

1. Run the project in Godot 4.8 with the Compatibility renderer.
2. In Jupiter observer view, press **F**. Jupiter should retain its apparent
   size and screen position instead of becoming a distant point.
3. Hold **W** for several seconds, then pause with **Space** and continue
   holding **W**; navigation should remain active while simulation time is
   paused.
4. Use the mouse wheel, **Shift**, **Ctrl**, and **X** to verify speed control
   and emergency stopping. Press **F3** and confirm the diagnostic values move.
5. Press **T**, select Earth, Moon or Sun, and repeat. Press **F** to return to
   orbit mode and verify there is no unexpected target jump.
6. Press **Escape** to release mouse capture. Headless tests do not replace
   this interactive visual verification.

## Inside ATLAS

1. The scout computes each moon's full-disk crossing intervals analytically, then intersects every pair.
2. It evaluates 23 candidate times inside each overlap, rejects poorly separated silhouettes and ranks views using separation, clearance from Jupiter's edge and duration.
3. If fewer than three useful events turn up in 30 days, it tries 60 days, then 120. It stops even if no event meets the criteria.
4. The screen shows up to three results. Each scan replaces the local `user://latest_scan.json` report. Replays use the same position calculations as the search. Ranking scores express viewing preferences, not probabilities.

This is a bounded, rule-based search. It runs once on launch and when requested. There is no persistent scheduler or language model. The optional command below runs the same mission without graphics and then exits.

## Phase 3A architecture

The project now includes a centralized catalog and unified scientific
simulation in `world/celestial_catalog.gd`, `world/orbital_math.gd`,
`world/precision.gd`, and `world/simulation.gd`. The catalog contains the
current 35 flyable bodies, parent relationships, physical data, orbital elements,
textures, and provenance/approximation metadata. Canonical simulation units
are kilometres and seconds. Keplerian positions are calculated in scalar
double precision and converted to camera-relative `Vector3` values only at
the rendering boundary.

The initial conditions are explicitly synthetic. The legacy Jovian ATLAS and
Earth/Moon phase fixtures remain unchanged for regression compatibility and
must not be interpreted as real astronomical event predictions. See
[`docs/architecture.md`](docs/architecture.md) for the data contract,
coordinate strategy, assumptions, limitations, and Phase 3B extension points.

Phase 3A also defines offline-safe `LIVE`, `HISTORICAL`, and `SANDBOX` mode
contracts. UTC epochs, freshness, provenance categories, independent physical
and visual providers, asynchronous retrieval callbacks, local cache fallback,
and replaceable texture layers are established in `world/`. The observatory adds an optional SDO image request and local historical playback.

## Optional developer commands

Open the extracted folder containing project.godot in VS Code. In PowerShell, replace the first line with the location of your extracted Godot console executable. No virtual environment is required.

```powershell
$godot = "C:\path\to\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --import
& $godot --headless --script tests/run.gd
& $godot --headless --script tests/orbits.gd
& $godot --headless --script tests/observatory.gd
& $godot --headless --script tests/earth_start.gd
& $godot --headless --script tests/worlds.gd
& $godot --headless --script tests/planets.gd
& $godot --headless --script tests/performance.gd
& $godot --headless --script atlas/run.gd -- 0
```

The final number is the starting simulation day. Try 60 to change the window. The command prints the location of its JSON report. Tests also write the default example report. Copy any report worth keeping before a new scan.

To create a local game pack that includes the JPL data, run these commands from the project root. The generated pack stays out of Git.

```powershell
New-Item -ItemType Directory -Force build | Out-Null
& $godot --headless --export-pack Observatory build/Aether-Earth.pck
& $godot --main-pack build/Aether-Earth.pck
```

## Sandbox Jupiter model

Distances use Jupiter's equatorial radius as one scene unit. The clock counts simulated days from a fictional starting alignment. The moons follow circular, coplanar paths at approximately constant sidereal rates. Jupiter is slightly flattened. The sandbox shares the observatory’s surface maps and star field, with a fixed illustrative Sun direction. The model ignores light time, mutual gravity, observer motion and orbital perturbations. ATLAS detects the moons themselves crossing the disk. It does not calculate their shadows. Do not use this build to predict real observations.

Reference values for [Jupiter's radius](https://ssd.jpl.nasa.gov/planets/phys_par.html), [satellite orbital sizes](https://ssd.jpl.nasa.gov/sats/elem/sep.html) and [moon radii](https://ssd.jpl.nasa.gov/sats/phys_par/) come from JPL. The approximate sidereal periods are sandbox constants. The textures are included. Optional art/bake.py regenerates them with NumPy, SciPy and Pillow.

## Where to develop next

- world/jovian.gd contains the four-moon catalog and orbital math. The broader catalog lives in world/celestial_catalog.gd.
- world/explorer.gd builds the scene, camera and clock. world/hud.gd owns the controls.
- atlas/scout.gd contains the autonomous search. atlas/run.gd is its command-line entry point.
- tests/run.gd checks orbital and search invariants, saved results, camera changes and replay timing.

The Earth-centered view is in world/solar_view.gd. The orbital model lives in world/solar.gd. Next, expand the satellite catalog and add dwarf planets and small bodies. For observer-specific predictions, validate light-time corrections and topocentric viewing geometry. An observation planner can then choose search tools, keep mission history and revise a plan when the available data are insufficient.

## Solar System 1.3 sources and limits

- NASA 3D models for [Mercury](https://science.nasa.gov/resource/mercury-3d-model/), [Venus](https://science.nasa.gov/resource/venus-3d-model/), [Mars](https://science.nasa.gov/resource/planet-mars-3d-model/), [Saturn](https://science.nasa.gov/resource/saturn-3d-model/), [Uranus](https://science.nasa.gov/resource/uranus-3d-model/) and [Neptune](https://science.nasa.gov/resource/neptune-3d-model/). The glTF base color images were converted to JPEG. Mercury, Mars and Saturn use cylindrical maps resampled from the original mesh texture coordinates. These are static illustrations with simulated illumination, haze, rock relief and cloud drift.
- Saturn uses the model’s radial RGBA texture on a two-sided annulus from 1.2323 to 2.3309 equatorial radii. The shader emphasizes the Cassini Division and approximates mutual shadows with a ray-plane and ray-ellipsoid test. The other giants’ faint rings and particle scattering remain future work. Navigation distances use equatorial spheres.
- The six additional planets use fixed [JPL approximate J2000 orbital elements](https://ssd.jpl.nasa.gov/planets/approx_pos.html) in the sandbox. The observatory uses the downloaded Horizons vectors. Spin axes use the constant terms in the [NAIF planetary constants kernel](https://naif.jpl.nasa.gov/pub/naif/generic_kernels/pck/pck00011.tpc). Venus and Uranus rotate retrograde. Initial map longitudes are illustrative. The Sun is always the light source.

## Worlds 1.2 sources and limits

- [Cassini PIA07782](https://science.nasa.gov/photojournal/cassinis-best-maps-of-jupiter-cylindrical-map/), NASA/JPL/Space Science Institute. Resampled cylindrical color mosaic. The animation adds slight band drift around the Great Red Spot. Its position and weather are illustrative.
- [Io](https://science.nasa.gov/resource/io-3d-model/), [Europa](https://science.nasa.gov/resource/europa-3d-model/), [Ganymede](https://science.nasa.gov/resource/ganymede-3d-model/) and [Callisto](https://science.nasa.gov/resource/callisto-3d-model/), NASA Visualization Technology Applications and Development (VTAD). The 2K JPEGs use the base color images from the glTF models. Surface contrast approximates relief, with simulated heat emission in dark areas on Io, ice reflections on Europa, stronger grooves on Ganymede and bright craters on Callisto. Hot spots are artistic, with no eruption monitoring.
- [CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/), Ernie Wright / NASA Goddard, LRO LROC and LOLA science teams. A 4K LROC color map and a reduced 8-bit version of the LOLA 16-pixel-per-degree elevation grid drive the lunar surface shading. Relief affects light, without displacing the mesh or changing collision geometry.
- [Deep Star Maps 2020](https://svs.gsfc.nasa.gov/4851/), Ernie Wright / NASA Goddard. The celestial J2000 EXR map was tone-adjusted and converted to a 4K JPEG. The optional labels use 148 named entries brighter than magnitude 3 from the [IAU WGSN Naked Eye Catalog](https://exopla.net/star-names/database/naked-eye-catalog/), with J2000 right ascension, declination and visual magnitude. The sky uses a fixed obliquity transformation. Proper motion and precession are omitted.
- The Sun’s glow, streamers and loops are simulated. Solar and Jovian motion is tied to playback time. The original seven orbital tracks are preserved in the expanded data set.

## Data and imagery credits

- Daylight map from [Blue Marble Next Generation, December](https://assets.science.nasa.gov/content/dam/science/esd/eo/images/bmng/bmng-topography-bathymetry/december/world.topo.bathy.200412.3x5400x2700.jpg), Reto Stöckli, NASA GSFC. Resampled to 2048 × 1024.
- Night lights from [NASA Black Marble 2016](https://science.nasa.gov/svs/black-marble-2016/), NASA/NOAA. The 7 km global map was cropped to its map area and resampled to 2048 × 1024.
- Cloud mask derived from the alpha channel of the [Three.js example texture](https://raw.githubusercontent.com/mrdoob/three.js/dev/examples/textures/planets/earth_clouds_1024.png). See [license](art/three-license.txt).
- [AIA 171 Å solar image](https://sdo.gsfc.nasa.gov/assets/img/latest/latest_1024_0171.jpg) courtesy of NASA/SDO and the AIA, EVE, and HMI science teams. The link updates over time.
- [JPL Horizons](https://ssd.jpl.nasa.gov/horizons/) provides the historical states. Query URLs are in the bundled JSON.


- Legacy Earth surface map from [Three.js examples](https://threejs.org/examples/textures/planets/earth_atmos_2048.jpg). The Three.js license is in art/three-license.txt.
- Legacy 2K Moon surface map from [NASA Scientific Visualization Studio, CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/), Ernie Wright, NASA Goddard, LRO/LROC, Arizona State University. [Source texture](https://svs.gsfc.nasa.gov/vis/a000000/a004700/a004720/lroc_color_2k.jpg).
- Legacy solar granulation comes from art/sun.py.
- See [NASA on lunar phases](https://science.nasa.gov/moon/top-moon-questions/), [Moon facts](https://science.nasa.gov/moon/facts/) and [JPL planetary parameters](https://ssd.jpl.nasa.gov/planets/phys_par.html).
