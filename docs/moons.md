# AETHER moon data

The search directory combines the [NASA/JPL satellite discovery table](https://ssd.jpl.nasa.gov/sats/discovery.html) with Earth's Moon. Each row in assets/nasa/moons.json stores parent, display name, provisional designation and discovery year. This frozen snapshot covers the planets and Pluto. It does not cover all binary asteroids or track later discoveries automatically.

| System | Listed | Flyable |
| --- | ---: | --- |
| Earth | 1 | Moon |
| Mars | 2 | Phobos, Deimos |
| Jupiter | 115 | Io, Europa, Ganymede, Callisto, Amalthea, Himalia |
| Saturn | 293 | Mimas, Enceladus, Tethys, Dione, Rhea, Titan, Hyperion, Iapetus, Phoebe |
| Uranus | 29 | Ariel, Umbriel, Titania, Oberon, Miranda |
| Neptune | 16 | Triton, Nereid, Proteus |
| Pluto | 5 | Charon, Styx, Nix, Kerberos, Hydra |

## Positions and sizes

In the observatory, 45 geometric heliocentric position and velocity series cover 27 December 2026 UT through midnight. The Sun is the origin. See the exact [JPL Horizons](https://ssd.jpl.nasa.gov/horizons/) query for each target in assets/nasa/horizons.json under sources. Cubic Hermite interpolation between hourly records is approximate, particularly for Phobos. The date is fixed until someone runs tools/download_horizons.py. The separate SDO image viewer does not refresh these orbits.

For sandbox flights, world/moon_data.gd uses [mean elements](https://ssd.jpl.nasa.gov/sats/elem/) and [satellite physical parameters](https://ssd.jpl.nasa.gov/sats/phys_par/) from JPL. The new entries store the parent, mean radius, eccentricity, angles, orbital period and reference plane. Mass is estimated from GM using G = 6.67430 × 10⁻²⁰ km³ kg⁻¹ s⁻², or left unknown for Nereid and the Pluto system. The simulation uses a synthetic start and fixed two-body ellipses. It rotates Laplace or equatorial planes through their pole directions, then maps ecliptic axes into the engine. The first 14 bodies retain the earlier sandbox model. The new satellites use an illustrative spin equal in period to their orbit, including irregular moons. Surface orientation, rotation and parent shadows are visual approximations. ATLAS still searches Jupiter's four Galilean satellites in the observatory.

## Pluto system

The bundled Pluto system positions come from PLU060 via the Horizons queries in the cache. The sandbox uses rounded size and period information from the target headers. It simplifies the small moons to Pluto-centered ellipses with illustrative phases and inclinations. In dated mode the four small moons move around the Pluto–Charon barycenter. The distance HUD measures from the selected body.

Charon uses [NASA 3D model artwork](https://science.nasa.gov/resource/charon-3d-model/). Styx, Nix, Kerberos and Hydra reuse AETHER’s Nereid, Proteus, Phoebe and Himalia textures respectively as stand-ins. Their silhouettes are illustrative.

## Artwork

Fourteen moons use NASA Solar System Exploration 3D model artwork. The models supplied color maps, resized and encoded as JPEG with mipmaps. Mimas and Hyperion retain the corresponding UVs and normalized shapes. The other maps wrap a sphere. Gray regions reflect incomplete texture coverage. The textures are static and can include artistic processing. The limb of Titan is stylized. Use the following links to inspect the source files.

- [Ariel](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/a/Ariel_1_1158.glb)
- [Dione](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/d/Dione_1_1123.glb)
- [Enceladus](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/e/Enceladus_1_504.glb)
- [Hyperion](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/h/Hyperion_1_1000.glb)
- [Iapetus](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/i/Iapetus_1_1471.glb)
- [Mimas](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/m/Mimas_1_1000.glb)
- [Miranda](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/m/Miranda_1_472.glb)
- [Oberon](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/o/Oberon_1_1523.glb)
- [Rhea](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/r/Rhea_1_1529.glb)
- [Tethys](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/t/Tethys_1_1077-1.glb)
- [Titan](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/t/Titan_1_5150.glb)
- [Titania](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/t/Titania_1_1577.glb)
- [Triton](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/t/Triton_1_2707.glb)
- [Umbriel](https://assets.science.nasa.gov/content/dam/science/psd/solar/2023/09/u/Umbriel_1_1169.glb)

Phobos, Deimos, Amalthea, Himalia, Phoebe, Nereid and Proteus use original noise and crater illustrations with approximate ellipsoid silhouettes. Their textures and profiles do not identify real terrain. The existing Moon and Galilean maps retain their previous credits. The directory identifies the artwork source separately from the data driving the orbit.
