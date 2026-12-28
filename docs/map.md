# System map • 1.7

Open the main explorer and press **B**. Esc or B closes the chart without changing the selected destination or clock. Opening it brakes free flight and holds the simulation. The separate Earth lesson, an active flight, solar image, settings and Moon Directory take priority. Outside the map, no belt propagation runs.

1. Try **Inner**. Click Mars, then **Fly to Mars**. This uses the same camera controller as the main view. Wait for arrival.
2. Press **B** again. Choose **Main belt**. Drag to pan, scroll to zoom around the pointer, or choose a preset to reset the view. Some markers overlap at full-system scale. Select any planet in the left rail to bring it into view.
3. Click a gold dot or choose **Ceres**, **Pallas**, **Vesta** or **Hygiea**. The gold line traces its projected orbit. Ceres and Vesta are full flight destinations; Pallas and Hygiea remain map-only because this offline build has no verified body surface assets or navigation catalog entries for them.
4. Click **Locate nearest** to center the closest sampled object to Mars alongside Mars. The line spans the projected separation. The distance shown in AU uses all three spatial coordinates.

5. Use **R** to switch between a 58° tilt and the original top view. Hold the right mouse button and drag horizontally to spin, vertically to tilt up to 84°. Left-drag pans. The camera uses orthographic projection. Depth changes the brightness of the dots, so brightness does not represent measured magnitudes.
6. Choose **Inner** to open the map with automatic orbital motion at five simulated days per second. Tap **Space** to pause or resume; playback has no artificial day cutoff. **Reset** returns to the original instant. ATLAS continuously re-ranks its sample against the displayed three-dimensional Mars and asteroid positions. Closing the map stops its animation and discards the preview. The main exploration clock never advances during playback, and supported flights remain available while the estimate is running.

## Data and limits

Planet markers use AETHER’s active coordinates. In dated mode these come from the bundled Horizons series. In sandbox mode they come from the synthetic simulation. Blue curves trace the estimated orbits in three dimensions. In dated mode AETHER fits a two-body ellipse through each current position, using a 30-second difference step to estimate velocity from the local Horizons interpolant and the [JPL solar gravitational parameter](https://ssd.jpl.nasa.gov/astro_par.html). The fit uses one-sided derivatives near the limits of the bundled day. In sandbox mode the curves and playback use the existing synthetic orbital elements. Icons and dots are enlarged for selection.

Time lapse is a local estimate, including dates outside the bundled day. It does not extend the Horizons series. The model omits mutual perturbations, so the estimates diverge over time. This is a navigation aid. ATLAS calculations use the original flight instant. The chart uses AU-scale display geometry, independent of the full-precision flight state.

The offline sample in assets/nasa/belt.json contains 3,000 objects in the MBA class sorted by SPK ID. The exact full-precision [JPL Small-Body Database query](https://ssd-api.jpl.nasa.gov/sbdb_query.api?fields=spkid,full_name,a,e,i,om,w,ma,epoch,n&sb-class=MBA&sort=spkid&limit=3000&full-prec=true) is also stored in the file. This is a subset of the belt. Its apparent density reflects selection and screen scaling.

Ceres and Vesta use 25 hourly, heliocentric, geometric state vectors from the bundled [JPL Horizons API](https://ssd.jpl.nasa.gov/horizons/) query for 2026-12-27 UT, with the query URL retained in `assets/nasa/horizons.json`. The sandbox uses the same query’s JPL osculating elements as a local two-body approximation. Their rendered bodies use ellipsoid axis ratios documented by NASA’s Dawn material: Ceres is shown with a 481 km reference radius and a 0.927 polar scale; Vesta uses a 285 km reference radius and a 0.8035 polar scale. These are rendering/navigation approximations, not high-resolution shape models.

Surface textures are documented Dawn products: the [NASA/JPL Ceres Mercator map](https://science.nasa.gov/resource/colorized-map-of-ceres-mercator-projection/) (PIA20354) and [NASA/JPL Vesta topography map](https://science.nasa.gov/photojournal/vesta-topography-map/) (PIA17037). Vesta’s texture is a color-coded topography product rather than a natural-color photograph. Both are bundled for offline use and are not presented as live observations.

AETHER advances the mean anomaly using the tabulated mean motion and elapsed days from the osculating epoch, solves Kepler's equation, then rotates into the ecliptic frame. This approximation ignores perturbations and the small TDB–UT difference. The sandbox takes JD 2461200.5 as the initial asteroid epoch. Treat sandbox alignments as synthetic. ATLAS ranks the current snapshot and makes no prediction of a future close approach or collision risk.

## Next local Codex mission

> Read AGENTS.md and docs/map.md. Extend the preview with a 3D Ceres flight. Check the existing catalog, data validation, camera and materials before editing. Use a verified Horizons series for the same bundled day and a documented surface source. Preserve the map-only fallback when data is unavailable. Keep full-precision positions through arrival. Test the actual map button, centered arrival, free flight, X, and a return trip. Run python tools/verify.py, review the diff and leave the changes local. Report visual checks still needed on the laptop.
