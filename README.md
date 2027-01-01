# AETHER Observatory

**Solar System Explorer | Godot 4.8 | Version 2.3 Preview**

AETHER is an interactive 3D Solar System simulator that combines astronomical data, real-time rendering, autonomous event discovery and locally hosted artificial intelligence.

Explore planetary systems, fly through asteroid belts, observe eclipses and interact with ATLAS, an integrated AI copilot capable of planning and executing exploration tasks.

AETHER is designed to run on consumer hardware without requiring paid APIs or cloud infrastructure.

---

## Table of Contents

- [Features](#features)
- [Quick Start](#quick-start)
- [Solar System Exploration](#solar-system-exploration)
- [ATLAS AI Copilot](#atlas-ai-copilot)
- [Local AI and RAG](#local-ai-and-rag)
- [Graphics and Rendering](#graphics-and-rendering)
- [Simulation Architecture](#simulation-architecture)
- [Controls](#controls)
- [Performance](#performance)
- [Testing](#testing)
- [Project Structure](#project-structure)
- [Roadmap](#roadmap)
- [Data Sources and Credits](#data-sources-and-credits)

---

## Features

### Solar System Simulation

- All eight planets and the Sun
- 46 navigable celestial bodies
- 461 cataloged moons
- 31 individually explorable moons
- 3,000 sampled main-belt objects
- 2,476 sampled trans-Neptunian objects
- Interactive asteroid and Kuiper belts
- Pluto, Haumea, Makemake and Eris
- Ceres and Vesta exploration
- Animated orbital trajectories
- Adjustable simulation speed
- Cinematic interplanetary travel
- Universal free-flight navigation

### Artificial Intelligence

- Conversational AI copilot
- Autonomous astronomical event discovery
- Multi-step mission planning
- Natural-language navigation
- Context-aware follow-up commands
- Retrieval-Augmented Generation (RAG)
- Semantic and keyword search
- Local language model inference
- Persistent destination memory
- Automatic eclipse monitoring
- Guided planetary tours

### Scientific Visualization

- NASA/JPL Horizons orbital data
- NASA planetary surface imagery
- Solar Dynamics Observatory imagery
- Dynamic planetary illumination
- Atmospheric scattering approximations
- Planetary and lunar shadows
- Interactive solar imaging
- Eclipse detection and classification
- Three-dimensional orbital visualization

### Graphics

- High-resolution planetary textures
- Animated atmospheric circulation
- Rotating Jovian storms
- Procedural solar granulation
- Three-dimensional plasma loops
- Dynamic cloud movement
- Earth night-side illumination
- Saturn ring shadows
- Adaptive rendering resolution
- Integrated performance benchmarking

---

## Quick Start

### Requirements

| Component | Requirement |
|---|---|
| Game engine | Godot 4.8 |
| Rendering backend | GL Compatibility |
| Operating system | Windows 11 recommended |
| Python | 3.10+ for development and data tools |
| Local AI | Ollama (optional) |
| Internet | Optional for data updates and model downloads |

The core simulator operates offline without Python, Ollama or an API key.

### Installation

Clone the repository and enter the project directory.

```powershell
git clone https://github.com/pharish2024S/AETHER.git
cd AETHER
```

If the latest preview is on the development branch, switch to it.

```powershell
git switch observatory-2.3
```

Download and install [Godot](https://godotengine.org/download/).

Open the project through `project.godot` and press **F5** to launch.

Alternatively, Windows users can launch the simulator directly.

```powershell
.\Start-AETHER.cmd
```

For enhanced graphics, launch Cinema mode.

```powershell
.\Start-AETHER.cmd cinema
```

The application opens above Earth using the bundled NASA/JPL Horizons dataset.

### First Flight

1. Select Saturn from the destination panel.
2. Allow the cinematic flight to complete.
3. Right-drag to orbit the planet.
4. Scroll to adjust your distance.
5. Press **H** to hide the interface.
6. Press **V** to return to the illuminated hemisphere.
7. Press **F** to enter free flight.
8. Press **X** to stop immediately.

---

## Solar System Exploration

### Planetary Systems

AETHER supports exploration from the Sun through the outer dwarf planets.

| System | Explorable destinations |
|---|---|
| Sun | Sun |
| Mercury | Mercury |
| Venus | Venus |
| Earth | Earth, Moon |
| Mars | Mars, Phobos, Deimos |
| Main asteroid belt | Ceres, Vesta |
| Jupiter | Jupiter, Io, Europa, Ganymede, Callisto, Amalthea, Himalia |
| Saturn | Saturn, Mimas, Enceladus, Tethys, Dione, Rhea, Titan, Hyperion, Iapetus, Phoebe |
| Uranus | Uranus, Ariel, Umbriel, Titania, Oberon, Miranda |
| Neptune | Neptune, Triton, Nereid, Proteus |
| Pluto | Pluto, Charon, Styx, Nix, Kerberos, Hydra |
| Outer dwarf planets | Haumea, Makemake, Eris |

### Interactive System Map

Press **B** to open the Solar System map.

The map provides an interactive overview of planetary positions, orbital trajectories and small-body populations.

Features include:

- Automatic orbital animation
- Five simulated days per second by default
- Interactive zooming and panning
- Three-dimensional orbital inclination
- Adjustable viewing angles
- Inner Solar System view
- Main asteroid belt view
- Outer Solar System view
- Individual object inspection
- Direct flight to supported destinations

The map operates on an independent orbital preview clock. Closing the map preserves the main observatory's simulation time.

### Asteroid Belt

The main asteroid belt uses a sample of 3,000 objects from NASA/JPL's Small-Body Database.

Orbital parameters determine the approximate positions and trajectories of sampled objects.

The exploration view includes:

- A visible distant asteroid population
- Procedurally generated asteroid geometry
- Distance-dependent rendering
- Automatic belt crossings
- Manual free-flight exploration
- Individual exploration of Ceres and Vesta

Asteroid sizes and visual density are exaggerated to make the population visible during exploration.

### Kuiper Belt

The outer Solar System includes a sample of 2,476 trans-Neptunian objects.

Users can explore the distribution of distant objects beyond Neptune and travel to supported dwarf planets.

Open **B → Outer** to explore this region.

### Moon Directory

Press **M** to access the searchable moon directory.

The bundled catalog contains 461 moon records, including 31 navigable moons.

The directory provides:

- Search by name or designation
- Parent-planet filtering
- Discovery information
- Physical properties
- Orbital information
- Direct navigation
- Eclipse discovery

Additional catalog entries remain available for inspection even when complete flight data is unavailable.

See [Moon Documentation](docs/moons.md).

---

## ATLAS AI Copilot

ATLAS is AETHER's integrated astronomical assistant and exploration agent.

It combines natural-language interaction, deterministic simulation tools, astronomical calculations and optional local AI inference.

Press **/** to open ATLAS.

### Agentic Capabilities

ATLAS can interpret supported user goals, construct action sequences, execute simulation tools and monitor their progress.

Its capabilities include:

- Identifying celestial bodies
- Comparing planetary characteristics
- Navigating between destinations
- Adjusting camera positions
- Controlling simulation time
- Discovering astronomical events
- Planning multi-step missions
- Monitoring eclipses
- Remembering previous comparisons
- Saving destinations
- Conducting guided tours
- Retrieving scientific information

### Example Conversations

#### Context-Aware Navigation

```text
User: Compare Europa and Titan.

User: Fly me to the larger one.
```

ATLAS retrieves the relevant physical properties, remembers the comparison and resolves the follow-up destination.

#### Autonomous Event Discovery

```text
User: Find the best eclipse around Jupiter.
```

ATLAS searches the available observation window, evaluates candidate events and ranks them using geometric coverage and duration.

#### Multi-Step Mission Planning

```text
User: Find an eclipse around Jupiter, slow down time,
and return me to Earth when it's over.
```

ATLAS can construct a plan that:

1. Searches for a suitable eclipse.
2. Evaluates whether the event fits within the observation window.
3. Navigates to the selected moon.
4. Positions the camera.
5. Adjusts simulation playback.
6. Observes the event.
7. Returns to Earth.

The user can review the plan before execution and interrupt it at any time.

#### Continuous Monitoring

```text
User: Watch eclipses around Jupiter.
```

ATLAS monitors upcoming events while the user continues exploring.

Discoveries appear in the dedicated Discoveries panel without automatically changing the simulation clock.

#### Guided Exploration

```text
User: Give me a tour of Saturn's moons.
```

ATLAS selects eligible destinations and organizes a guided route based on their relative distances.

### ATLAS Interface

| Panel | Purpose |
|---|---|
| Chat | Natural-language interaction |
| Tools | Available simulation actions |
| Activity | Execution history and progress |
| Discoveries | Detected astronomical events |
| Memory | Saved destinations |

### Execution Safety

ATLAS uses registered simulation tools to perform actions.

AI-generated proposals require confirmation before execution. Direct supported commands can execute immediately.

ATLAS also supports:

- Action validation
- Mission cancellation
- Failure handling
- Previous-view restoration
- Camera and clock recovery
- Bounded execution plans

Press **X** during flight to take control.

---

## Local AI and RAG

AETHER supports local large language model inference through Ollama.

The system is designed to operate without recurring API costs.

### Models

| Model | Purpose |
|---|---|
| Qwen3 1.7B | Conversational reasoning and answer generation |
| All-MiniLM | Semantic embeddings and document retrieval |

### Installation

Install [Ollama](https://ollama.com/download/).

Download the required models.

```powershell
ollama pull qwen3:1.7b
ollama pull all-minilm
```

Launch AETHER and enable Local AI from the ATLAS interface.

### Retrieval-Augmented Generation

ATLAS uses Retrieval-Augmented Generation (RAG) to improve the grounding of scientific answers.

When a user asks a research question, the system retrieves relevant scientific information before requesting a generated response.

The retrieval pipeline combines:

1. Query processing
2. Keyword matching
3. BM25 relevance ranking
4. Semantic embedding generation
5. Cosine similarity comparison
6. Hybrid document ranking
7. Source-grounded response generation
8. Citation presentation

The system includes 38 built-in scientific notes and 29 additional starter summaries.

### Supported Scientific Topics

- Planetary science
- Stellar evolution
- Black holes
- Galaxies
- Exoplanets
- Dark matter
- Dark energy
- Cosmology
- Solar activity
- Orbital mechanics
- Space exploration missions
- Asteroids and comets

Coverage depends on the available knowledge library.

### Example Research Questions

```text
Why is Io so volcanically active?

How do black holes form?

What is an event horizon?

Why does Saturn have rings?

How are exoplanets discovered?

What is the difference between a neutron star and a black hole?
```

### Expanding the Knowledge Library

Import additional scientific material from NASA Science.

```powershell
python tools/atlas_import.py
```

Rebuild missing embeddings from locally cached material.

```powershell
python tools/atlas_import.py --offline
```

Enable periodic source checks.

```powershell
python tools/atlas_import.py --watch
```

Restart AETHER after completing an import.

Type the following into ATLAS to inspect the active knowledge library.

```text
library
```

### Privacy and Reliability

- Local inference uses `127.0.0.1:11434`.
- No paid AI API is required.
- Keyword retrieval remains available without Ollama.
- Failed archive updates preserve previously valid material.
- Generated answers can contain inaccuracies.
- Scientific sources remain available for verification.
- Retrieved documents cannot directly execute simulation commands.

See [ATLAS Research Documentation](docs/research.md).

---

## Graphics and Rendering

AETHER uses Godot's GL Compatibility renderer with custom spatial shaders and procedural rendering techniques.

### Planetary Rendering

The rendering system includes:

- High-resolution planetary surface mapping
- Dynamic solar illumination
- Atmospheric scattering approximations
- Surface relief shading
- Planetary rotation
- Cloud movement
- Eclipse shadows
- Ocean reflections
- Night-side city illumination
- Distance-based mesh optimization

### Jupiter

Jupiter uses NASA Cassini imagery combined with an animated atmospheric velocity field.

The weather system includes:

- Opposing atmospheric jet streams
- Rotating Great Red Spot
- Hundreds of smaller vortices
- Turbulent cloud filaments
- Procedurally advected cloud textures
- Differential atmospheric movement

Cinema mode uses a 3600 × 1800 Cassini surface mosaic.

### Sun

The Sun combines archival Solar Dynamics Observatory imagery with procedural plasma animation.

Features include:

- 4096 × 4096 solar texture
- Animated surface granulation
- Dynamic plasma circulation
- 210 three-dimensional plasma arches
- Coronal streamers
- Animated magnetic-loop visualizations
- Changing surface brightness

The plasma effects are accelerated visual approximations. AETHER does not perform a full magnetohydrodynamic simulation.

### Earth

Earth uses NASA imagery and custom shaders to simulate:

- Day and night transitions
- Atmospheric glow
- Ocean highlights
- Dynamic cloud movement
- Cloud shadows
- City illumination
- Atmospheric scattering

### Saturn

Saturn features:

- Textured ring geometry
- Planetary oblateness
- Ring transparency
- Cassini Division visualization
- Planet-to-ring shadows
- Ring-to-planet shadows
- Animated atmospheric bands

### Procedural Weather Generation

AETHER includes an offline C++ texture generator.

```text
art/weather.cpp
```

The generator produces velocity fields, turbulent tracer maps and cellular granulation textures.

The atmospheric system uses numerical advection to transport procedural dye through a prescribed velocity field.

The resulting textures are sampled by GPU shaders during runtime, reducing the computational burden of creating atmospheric motion.

The compiled generator is unnecessary for normal gameplay.

---

## Simulation Architecture

### NASA/JPL Horizons Integration

AETHER uses NASA/JPL Horizons ephemeris data for the dated observatory simulation.

The bundled dataset contains:

- 45 celestial-body position and velocity series
- 25 hourly state samples per body
- Heliocentric coordinates
- Position and velocity vectors
- Source provenance
- A fixed observation window

The Sun serves as the coordinate origin.

Cubic Hermite interpolation estimates positions between hourly samples.

The current bundled observation window begins on **December 27, 2026, at 00:00 UT** and continues through the following midnight.

### Updating Orbital Data

Download orbital data for a specified date.

```powershell
python tools/download_horizons.py 2026-12-27
```

Download data for the current UTC day.

```powershell
python tools/download_horizons.py
```

The downloader validates the responses before replacing the bundled dataset.

### Simulation Modes

| Mode | Description |
|---|---|
| JPL Observatory | Historical playback using NASA/JPL state vectors |
| Sandbox | Simplified orbital simulation with synthetic initial conditions |
| System Map | Independently animated orbital estimates |
| Earth–Moon | Educational lunar-phase simulation |

### Numerical Methods

AETHER employs several computational techniques:

- Keplerian orbital mechanics
- Newton–Raphson iteration
- Cubic Hermite interpolation
- Double-precision coordinate calculations
- Camera-relative rendering
- Three-dimensional coordinate transformations
- Angular disk intersection
- Geometric eclipse detection
- Numerical texture advection

Physical distances are maintained in kilometers and simulation time in seconds or days, depending on the subsystem.

Camera-relative rendering reduces floating-point precision issues across astronomical distances.

### Eclipse Detection

ATLAS evaluates the relative positions of celestial bodies to determine whether a parent planet blocks sunlight from reaching a moon.

The algorithm considers:

- Angular radii
- Angular separation
- Foreground-body validation
- Solar disk coverage
- Eclipse duration
- Contact-time refinement
- Peak coverage
- Observation-window boundaries

Events are classified as grazing, partial or total.

The scout uses two-minute sampling with additional refinement. Short events can be missed.

### Scientific Limitations

AETHER is an educational and exploratory simulation.

- The bundled Horizons dataset covers a limited observation window.
- Atmospheric circulation is procedurally approximated.
- Solar plasma effects are illustrative.
- Asteroid sizes and visual density are exaggerated.
- Some small moons use representative surface textures.
- Sandbox orbital parameters use simplified models.
- Eclipse predictions are geometric estimates.
- Surface orientations are approximate.
- The simulator does not currently implement full N-body gravitational integration.

---

## Controls

### General Controls

| Key | Action |
|---|---|
| Right mouse drag | Orbit selected celestial body |
| Mouse wheel | Zoom |
| F | Toggle free flight |
| G | Reframe selected destination |
| V | View illuminated hemisphere |
| X | Immediate braking |
| H | Toggle interface |
| K | Toggle star labels |
| L | Frame asteroid belt |
| B | Open Solar System map |
| M | Open Moon Directory |
| N | Switch simulation mode |
| T | Switch Earth–Moon and Jupiter sandbox views |
| / | Open ATLAS |
| Space | Pause or resume simulation |
| [ | Decrease simulation speed |
| ] | Increase simulation speed |
| F3 | Performance diagnostics |
| F4 | Graphics and camera settings |
| Esc | Close panels or release mouse capture |

### Free-Flight Controls

| Key | Action |
|---|---|
| W | Move forward |
| S | Move backward |
| A | Strafe left |
| D | Strafe right |
| Q | Descend |
| E | Ascend |
| Shift | Temporary speed boost |
| Ctrl | Precision movement |
| Mouse wheel | Adjust flight speed |
| Mouse | Look around |
| X | Stop immediately |

### System Map Controls

| Input | Action |
|---|---|
| Left mouse drag | Pan |
| Right mouse drag | Rotate and tilt |
| Mouse wheel | Zoom |
| R | Toggle viewing angle |
| Space | Pause orbital animation |
| B / Esc | Close map |

---

## Performance

AETHER is designed to scale across a range of hardware configurations, including integrated graphics.

### Optimization Techniques

- Camera-relative rendering
- Distance-based mesh culling
- Texture mipmapping
- Adaptive rendering resolution
- Conditional shader detail
- Cached astronomical data
- Incremental event scanning
- Offline procedural texture generation
- Bounded AI inference
- Automatic graphics quality adjustment

### Graphics Presets

| Command | Description |
|---|---|
| `.\Start-AETHER.cmd cinema` | High-resolution textures and animated atmospheric effects |
| `.\Start-AETHER.cmd adaptive` | Automatic resolution and detail adjustment |
| `.\Start-AETHER.cmd manual` | User-defined graphics settings |
| `.\Start-AETHER.cmd benchmark` | Automated graphics performance comparison |

Adaptive graphics target 60 FPS and adjust rendering quality based on measured frame times.

When performance falls below the configured thresholds, expensive effects can be temporarily disabled and restored when performance improves.

### Benchmarking

Run the integrated flight benchmark.

```powershell
.\Start-AETHER.cmd benchmark
```

The benchmark evaluates:

- Earth orbit
- Flight to Saturn
- Saturn orbit
- Flight to Jupiter
- Jupiter orbit

Metrics include average FPS, 95th-percentile frame time and slow-frame counts.

The benchmark compares full and light rendering presets with Cinema disabled.

Results are stored in:

```text
user://flight_benchmark.json
```

### Development Hardware

| Component | Specification |
|---|---|
| Device | Microsoft Surface Laptop 3 |
| Processor | Intel Core i7-1065G7 |
| Graphics | Intel Iris Plus Graphics |
| Memory | 16 GB RAM |
| Operating system | Windows 11 Pro |

Performance varies by hardware, resolution, graphics settings and background applications.

---

## Testing

AETHER includes automated regression and acceptance tests covering simulation accuracy, navigation, rendering behavior, AI tools and interface functionality.

Run the complete offline verification suite.

```powershell
python tools/verify.py
```

### Latest Verified Weather Build

| Metric | Result |
|---|---:|
| Automated Godot checks | 2,688 |
| Godot test suites | 37 |
| Failed checks | 0 |

### Test Coverage

- Orbital mathematics
- Ephemeris interpolation
- Camera movement
- Cinematic flight
- Navigation precision
- Eclipse detection
- Moon directory
- Asteroid belt rendering
- Kuiper Belt visualization
- ATLAS command execution
- Multi-step mission planning
- Knowledge retrieval
- Semantic search
- Adaptive graphics
- Animated weather
- Application startup
- Interface layout
- Regression testing

Headless verification checks functional behavior and numerical consistency. Visual quality and hardware performance require interactive testing.

---

## Project Structure

```text
AETHER/
├── art/                    # Procedural asset generators
├── assets/                 # Textures and astronomical datasets
│   ├── cinema/             # Enhanced planetary textures
│   ├── nasa/               # NASA imagery and orbital data
│   ├── planets/            # Planetary surface maps
│   └── weather/            # Wind and plasma textures
├── atlas/                  # AI copilot and astronomical tools
├── docs/                   # Technical documentation
├── tests/                  # Automated regression suites
├── tools/                  # Data import and verification utilities
├── world/                  # Simulation, navigation and rendering
├── project.godot           # Godot project configuration
├── observatory.tscn        # Main application scene
├── main.tscn               # Legacy sandbox scene
├── Start-AETHER.cmd        # Windows launcher
└── README.md
```

### Core Technologies

| Technology | Purpose |
|---|---|
| Godot 4.8 | Application and rendering engine |
| GDScript | Simulation logic and interface |
| Godot Shading Language | GPU rendering and atmospheric effects |
| Python | Data acquisition and testing |
| C++ | Procedural texture generation |
| SQLite | Local science archive caching |
| Ollama | Local AI inference |
| Qwen3 | Language processing |
| MiniLM | Semantic embeddings |
| BM25 | Keyword-based information retrieval |
| NASA/JPL Horizons | Astronomical position and velocity data |

---

## Roadmap

### Completed

- [x] Solar System exploration
- [x] Universal free-flight navigation
- [x] Cinematic interplanetary travel
- [x] NASA/JPL Horizons integration
- [x] Planetary and lunar rendering
- [x] Interactive orbital map
- [x] Asteroid belt simulation
- [x] Kuiper Belt visualization
- [x] Dwarf planet exploration
- [x] Eclipse discovery
- [x] ATLAS conversational interface
- [x] Multi-step mission planning
- [x] Local AI integration
- [x] Retrieval-Augmented Generation
- [x] Semantic search
- [x] Adaptive graphics
- [x] Procedural atmospheric circulation
- [x] Animated solar plasma

### Planned Development

- [ ] Advanced atmospheric scattering
- [ ] Polar auroras
- [ ] Procedural lightning
- [ ] Dynamic terrestrial weather systems
- [ ] High-resolution terrain displacement
- [ ] Improved planetary surface exploration
- [ ] Comet trajectories and particle tails
- [ ] Oort Cloud visualization
- [ ] Expanded satellite coverage
- [ ] Advanced autonomous ATLAS missions
- [ ] Extended astronomical observation windows
- [ ] Photography mode
- [ ] Interface redesign
- [ ] Exploration campaign

---

## Data Sources and Credits

AETHER incorporates publicly available scientific datasets, imagery and astronomical reference material.

### Orbital and Astronomical Data

- [NASA/JPL Horizons System](https://ssd.jpl.nasa.gov/horizons/)
- [JPL Small-Body Database](https://ssd.jpl.nasa.gov/tools/sbdb_lookup.html)
- [JPL Planetary Physical Parameters](https://ssd.jpl.nasa.gov/planets/phys_par.html)
- [JPL Satellite Discovery Data](https://ssd.jpl.nasa.gov/sats/discovery.html)
- [JPL Approximate Planetary Positions](https://ssd.jpl.nasa.gov/planets/approx_pos.html)
- [NASA NAIF Planetary Constants](https://naif.jpl.nasa.gov/)

### Planetary Imagery

- [NASA Scientific Visualization Studio](https://svs.gsfc.nasa.gov/)
- [NASA Earth Observatory](https://science.nasa.gov/earth/earth-observatory/)
- [NASA Blue Marble](https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/)
- [NASA Black Marble](https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/)
- [NASA Solar Dynamics Observatory](https://sdo.gsfc.nasa.gov/)
- [Cassini Jupiter Mosaic — PIA07782](https://science.nasa.gov/photojournal/cassinis-best-maps-of-jupiter-cylindrical-map/)
- [NASA CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/)
- [NASA Deep Star Maps](https://svs.gsfc.nasa.gov/4851/)
- [NASA Solar Active Regions](https://svs.gsfc.nasa.gov/3923/)

Jupiter imagery is credited to NASA/JPL/Space Science Institute.

Solar imagery is credited to NASA Goddard Scientific Visualization Studio, SDO and the AIA science team.

Earth imagery includes work by Reto Stöckli, NASA GSFC, NASA Earth Observatory and NASA/NOAA.

Lunar imagery includes contributions from NASA Goddard, LRO, LROC, LOLA and Arizona State University.

Additional planetary assets use NASA Visualization Technology Applications and Development models.

Legacy Earth textures and cloud masks include assets from the Three.js examples. See the [Three.js license](art/three-license.txt).

### Additional Documentation

- [System Architecture](docs/architecture.md)
- [Moon Data and Artwork](docs/moons.md)
- [Solar System Map](docs/map.md)
- [ATLAS Research and Retrieval](docs/research.md)
- [Development Workflow](AGENTS.md)

---

## Author

**Pranav Harish**

Virginia Tech  
Computational Modeling & Data Analytics

- [GitHub](https://github.com/pharish2024S)
- [LinkedIn](https://www.linkedin.com/in/pranav-harish-vtech/)

---

## Disclaimer

AETHER is an independent educational and software development project.

NASA and JPL datasets are used for scientific visualization and educational purposes. This project is not affiliated with or endorsed by NASA or JPL.

Simulation results should not be used for operational spacecraft navigation or precision astronomical forecasting.