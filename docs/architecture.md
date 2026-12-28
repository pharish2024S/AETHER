# Observatory additions

The following Phase 3A notes describe the original sandbox. In observatory mode, `world/horizons.gd` supplies the historical position layer. It loads 25 states per body from a single UT day. Cubic Hermite interpolation uses velocities in km/s and a 3600-second interval. Coordinates map from J2000 ecliptic (X, Y, Z) to (X, Z, −Y) and stay in double precision until camera-relative subtraction. The observing day is bounded and the sandbox clock is restored on exit.

The shadow scan ranks geometric intersections with a spherical Jupiter. The shaders use the Sun direction, angular radius and relative positions of nearby occluders to approximate illumination. They omit light travel time, measured pole orientation, weather evolution and observer-specific visibility. The SDO viewer is independent of the simulation. It keeps its latest successful image in memory. Tests in `tests/observatory.gd` exercise the clock, camera, geometric search, lighting and fallback behavior without internet access.

# AETHER Phase 3A architecture

## Scope

Phase 3A establishes a unified, data-driven scientific model for the Sun,
Earth, Moon, Jupiter, Io, Europa, Ganymede, and Callisto. It does not add the
remaining planets, an LLM agent, or a real-time n-body integrator. The current
Jupiter ATLAS and Earth/Moon UI remain available through compatibility adapters.

## Data model

`world/celestial_catalog.gd` is the single catalog. Each stable lower-case ID
contains physical values, an optional parent ID, orbital elements, rendering
texture metadata, and scientific provenance/approximation notes. Physical
values are in kilometres, kilograms, degrees, and seconds. Rendering values
are deliberately kept in a separate dictionary. A missing mass or orbit is
valid; the Sun is the current root body.

`validate()` checks parent references, positive radii, self-parenting, and
cycles. It returns structured errors rather than silently repairing input.

## Operating modes and time

`world/simulation_mode.gd` defines three independent operating modes:

- `LIVE` represents the latest available observations and forecasts.
- `HISTORICAL` represents a requested UTC observation epoch.
- `SANDBOX` is the current fully offline synthetic model.

`world/observation_context.gd` carries the mode, UTC Unix-second epoch,
requested timestamp, freshness allowance, and offline-fallback state. The
simulation clock remains seconds relative to that epoch. Phase 3A defaults to
`SANDBOX`; changing the mode does not fabricate live data or reinterpret the
existing synthetic fixtures.

## Data providers, provenance, and cache

`world/data_provider.gd` is the asynchronous provider contract. Physical
providers and visual providers are registered independently through
`world/provider_registry.gd`. Future adapters may implement JPL Horizons,
NOAA GOES, NOAA OVATION, NASA SDO, JPL SBDB, or SPICE without changing the
simulation or renderer. Provider callbacks are deliberately outside the
rendering loop; `_process()` never performs retrieval.

`world/data_provenance.gd` distinguishes `measured`, `calculated`,
`forecasted`, and `procedural` information, and carries source ID, source URI,
observation epoch, retrieval time, and validity/freshness duration.
`world/data_cache.gd` provides a local JSON-safe cache. The registry selects a
compatible provider first, then returns a cached offline fallback, then a
structured unavailable result. No network client is included in Phase 3A.

`world/texture_layers.gd` provides replaceable, ordered texture layers per
body. Cloud, aurora, solar, or other visual layers can therefore update
independently of physical positions and be sourced from local cache later.

`world/event_detector.gd` and `world/event_monitor.gd` establish the future
ATLAS monitoring boundary. Detectors inspect completed snapshots only, while
providers/schedulers remain responsible for acquisition and cadence. Event
evaluation is deferred and emits structured event arrays for UI or later
autonomous investigation workflows.

## Simulation and mathematics

`world/simulation.gd` owns one clock in seconds and recursively computes all
heliocentric positions. A moon's result is its parent position plus its own
parent-relative orbit. `world/orbital_math.gd` solves Kepler's equation

`M = E - e sin(E)`

with Newton iterations, then converts eccentric anomaly to an ellipse and
applies argument of periapsis, inclination, and ascending-node rotations.
Positions are deterministic for a given epoch and time. `time_scale` can be
positive or negative; `paused` prevents advancement. The epoch and mean
anomalies are synthetic initial conditions, not a claimed real-world date.

The existing `world/jovian.gd` and `world/solar.gd` remain deterministic
compatibility fixtures. ATLAS therefore continues to report the original
synthetic event set and the UI continues to use its established camera and
texture behavior. `world/explorer.gd` synchronizes the unified model to the
shared day clock so new consumers can use it without changing those fixtures.

## Precision and rendering

Scientific coordinates use `PrecisionCoordinates.Coordinate`, whose scalar
components remain double-precision values until the final conversion. Godot's
`Vector3` is a single-precision scene/rendering type, so large heliocentric
coordinates are never placed directly into scene transforms. Use
`PrecisionCoordinates.camera_relative(world, origin)` to subtract a nearby
floating origin before creating a `Vector3`. This keeps local camera motion
stable at astronomical distances and is the extension point for a complete
floating-origin renderer.

The current legacy views still use their intentionally compact local scales
(Jupiter radii or Earth radii). This is a compatibility presentation choice,
not a change to canonical simulation units.

## Phase 3B.1 universal navigation

`world/navigation_controller.gd` is shared by the Jupiter and Earth/Moon
environments. It stores camera position as scalar physical kilometres and only
converts a camera-relative position to `Vector3` at the scene boundary. Its
selected speed is canonical km/s, logarithmically adjusted by mouse-wheel
steps, clamped from 0.001 km/s (1 m/s) to 1000c, and independent from the
simulation clock. Movement uses real frame delta, exponential response for
configurable inertia, a temporary Shift boost, Ctrl precision scaling, and an
immediate stop action.

The defaults are full selected speed forward/backward, 0.5x lateral and
vertical speed, 0.15 seconds acceleration, and 0.12 seconds deceleration.
There is no nonlinear hold curve. Each default wheel increment doubles or
halves the selected speed.

`world/navigation_hud.gd` is a minimal readout for current/selected speed,
camera mode, nearest body, and surface distance. `world/solar_view.gd` and
`world/explorer.gd` adapt their existing cameras to the shared controller;
legacy orbit views and simulation calculations remain intact. The controller
accepts body positions in the active render frame so nearest-body queries work
for the visible Sun, Earth, Moon, Jupiter, and Jovian moons without moving
scientific state.

Entry speed is selected as `surface_distance / 7 s`, clamped to the canonical
range, so the default approach is usable at planetary and lunar scales. Wheel
input doubles or halves the selected speed and marks it as a manual override.
While approaching the selected target, an optional surface brake caps speed to
`surface_distance / 2 s`; exponential velocity response makes that deceleration
smooth. Shift and Ctrl apply temporary 10x and 0.1x factors without changing
the selected speed.

F4 opens `world/navigation_settings.gd`, a local settings panel for movement
multiplier, lateral/vertical multiplier, acceleration/deceleration time, mouse
sensitivity, and scroll sensitivity. Changes are applied directly to the shared
controller and saved to `user://aether_navigation.cfg`. Wheel input is a manual
speed override; proximity speed selection cannot overwrite it until the user
explicitly enables automatic speed again.

Manual verification is required for mouse capture, visual smoothness, clipping,
and high-speed scene behavior. Headless tests verify the numerical controller
and mode wiring but cannot visually validate interactive camera feel.

## Phase 3B.2 continuous rendering and travel

`world/travel_controller.gd` is a separate stateful navigation service. It
receives a destination provider and a body provider rather than owning catalog
data or fetching external data. Each frame it samples the current destination
position from the simulation, evaluates a quadratic route with a collision
clearance detour when a cataloged body intersects the direct segment, and
updates the authoritative double-precision camera position. A smoothstep time
parameter provides eased departure and arrival; camera orientation is blended
with quaternion slerp toward the moving destination.

Arrival distance is derived from the destination radius and vertical FOV:

`distance = radius / (0.65 * tan(vertical_fov / 2))`

with a minimum 1.15-radius safety distance. Default travel duration is
`4 + 1.15 * log10(distance / 384,400 km)` seconds, clamped to 2--30 seconds.
These values are presentation defaults, not scientific measurements.

`world/explorer.gd` creates one camera-relative mesh set for all eight catalog
bodies. The navigation controller keeps the camera and body positions in
kilometres as scalar coordinates, then changes the render origin and scale as
travel progresses. Only local positions are sent to Godot `Vector3` scene
nodes, avoiding large absolute transforms and reducing precision jitter. Body
textures are loaded once when the unified mesh set is created; travel does not
reload them.

The former Earth/Moon panel remains available through `T` because it carries
the established lunar-phase and interface behavior. It is a compatibility
adapter, while the destination controls and travel HUD use the continuous
heliocentric renderer and do not require switching environments. A future
renderer can replace this mesh adapter with a shared body registry and more
advanced LOD/billboard policy without changing `TravelController` or the
scientific simulation.

Travel deliberately uses the real simulation positions and never changes FOV
to fake movement. It does not perform network I/O, and it continues during a
paused scientific clock because its tick is driven by real frame delta. The
current collision response is a single quadratic detour around the first
intersected body; multi-body trajectory planning, gravity assists, occlusion
analysis, and physically constrained spacecraft flight are future extensions.

## Limitations and extension points

- The model is Keplerian and two-body; it omits perturbations, n-body gravity,
  light time, eclipses, barycentric corrections, and relativistic effects.
- Orbital elements and phases are rounded reference values with synthetic
  epoch alignment. They must not be used as an observation or ephemeris.
- Rotation is cataloged but not yet consumed by a unified renderer.
- A future renderer should use a floating origin per active camera and derive
  mesh scales from catalog radii.
- Future LIVE/HISTORICAL adapters must perform I/O on worker threads or an
  asynchronous service and publish completed results to the main thread; they
  must never fetch from a render callback.
- Phase 3B can add planet records, a frame/observer service, trajectory
  sampling, data quality flags, provider implementations, cache eviction,
  binary texture assets, and a bounded investigation-agent interface.
