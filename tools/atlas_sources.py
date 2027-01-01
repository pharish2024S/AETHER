"""Bounded discovery of educational topic and mission pages on NASA Science."""

import re
from urllib.parse import urlsplit
from xml.etree import ElementTree as ET

HOST = "https://science.nasa.gov/"
# Stable starting points also work during sitemap maintenance.
SEEDS = """universe/black-holes/ universe/black-holes/anatomy/ universe/black-holes/types/
universe/stars/ universe/stars/types/ universe/galaxies/ universe/galaxies/types/
universe/the-big-bang/ universe/dark-matter-dark-energy/ universe/overview/forces/
exoplanets/facts/ exoplanets/whats-a-transit/ exoplanets/habitable-zone/
exoplanets/how-we-find-and-characterize/ sun/facts/ sun/solar-storms-and-flares/
solar-system/solar-system-facts/ solar-system/comets/facts/ moon/formation/
mission/voyager/ mission/kepler/ mission/webb/ mission/hubble/
dark-energy/ exoplanets/what-is-a-light-year/ exoplanets/what-is-an-exoplanet/
solar-system/asteroids/facts/ solar-system/comets/1p-halley/ solar-system/kuiper-belt/facts/
solar-system/oort-cloud/facts/ solar-system/meteors-meteorites/facts/ solar-system/planets/what-is-a-planet/
mission/voyager-1/ mission/voyager-2/ mission/parker-solar-probe/ mission/tess/ mission/psyche/
solar-system/asteroids/4-vesta/""".split()

GROUPS = [
    r"universe/(?:galaxies/(?:types|evolution|large-scale-structures)|stars/(?:types|multiple-star-systems|planetary-system)|overview(?:/building-blocks|/forces)?|observatories|sensing-the-universe|telescopes-101|search-for-life|black-holes/(?:anatomy|types))",
    r"exoplanets/(?:what-is-[a-z-]+|how-do-[a-z-]+|can-we-find-life|planet-types|gas-giant|neptune-like|terrestrial|super-earth|stars|why-we-search|where-are-exoplanets|trappist1|search-for-life|other-stars-other-worlds/[a-z0-9-]+)",
    r"(?:earth|mars|mercury|venus|jupiter|saturn|uranus|neptune|dwarf-planets/[a-z-]+)/(?:[a-z]+-)?facts",
    r"sun/(?:sunspots|what-is-the-solar-wind|auroras|track-the-solar-cycle-with-sunspots|the-atmosphere-after-dark|how-nasa-uses-and-improves-solar-power)",
    r"moon/(?:lunar-[a-z-]+|moon-[a-z-]+|eclipses|tidal-locking|moonquakes|tides|moonlight|supermoons|weather-on-the-moon|composition|facts)",
    r"solar-system/(?:planet-x|planets/what-is-a-planet|[a-z-]+/facts|asteroids/(?:[a-z0-9]+-?[a-z]+|[a-z0-9-]+/facts)|comets/(?:1p-halley|2i-borisov|oumuamua|67p-churyumov-gerasimenko|p-shoemaker-levy-9))",
    r"(?:jupiter|saturn|neptune|uranus|mars)/(?:jupiter-)?moons/(?:[a-z-]+/(?:[a-z]+-)?facts|triton|titan|enceladus|europa|io|ganymede|callisto|phobos|deimos|titania)",
    r"mission/(?:parker-solar-probe|tess|cassini|juno|galileo|new-horizons|osiris-rex|dawn|europa-clipper|mars-2020-perseverance|msl-curiosity|voyager-1|voyager-2|chandra|spitzer|roman-space-telescope|lucy|psyche|wmap|fermi|dart|wise|kepler|webb|hubble|voyager)",
]
ALLOWED = [re.compile(p + "/") for p in GROUPS]


def path_of(url):
    u = urlsplit(url)
    if u.scheme == "https" and u.netloc == "science.nasa.gov" and not u.query and not u.fragment:
        if re.fullmatch(r"/(?:[a-z0-9-]+/)+", u.path):
            return u.path[1:]
    return ""


def locations(xml):
    if b"<!DOCTYPE" in xml.upper():
        raise ValueError("Unexpected DTD")
    root = ET.fromstring(xml)
    return [e.text.strip() for e in root.iterfind(".//{*}loc") if e.text]


def discover(fetch, limit=135):
    groups = [set() for _ in GROUPS]
    maps = [
        u
        for u in locations(fetch(HOST + "wp-sitemap.xml"))
        if re.fullmatch(re.escape(HOST) + r"wp-sitemap-posts-(?:topic|mission)-[0-9]+\.xml", u)
    ]
    if not maps:
        raise ValueError("Missing NASA topic sitemaps")
    for url in maps[:10]:
        for link in locations(fetch(url)):
            path = path_of(link)
            for group, pattern in zip(groups, ALLOWED):
                if pattern.fullmatch(path):
                    group.add(path)
                    break
    # Round robin across subjects so the page limit cannot bury a category.
    queue = list(SEEDS)
    ordered = [sorted(g) for g in groups]
    for i in range(max(map(len, ordered))):
        queue.extend(g[i] for g in ordered if i < len(g))
    return list(dict.fromkeys(queue))[:limit]
