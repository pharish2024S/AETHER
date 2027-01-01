"""Refresh the local one-day JPL data set. Requires Python 3.10+ and no packages."""
import argparse
import datetime as dt
import json
import math
from pathlib import Path
import urllib.parse
import urllib.request

TARGETS = dict(earth=399, moon=301, jupiter=599, io=501, europa=502, ganymede=503, callisto=504,
               mercury=199, venus=299, mars=499, saturn=699, uranus=799, neptune=899,
               phobos=401, deimos=402, amalthea=505, himalia=506, mimas=601,
               enceladus=602, tethys=603, dione=604, rhea=605, titan=606,
               hyperion=607, iapetus=608, phoebe=609, ariel=701, umbriel=702,
               titania=703, oberon=704, miranda=705, triton=801, nereid=802,
               proteus=808, ceres="1;", vesta="4;", pluto=999, charon=901, nix=902, hydra=903, kerberos=904, styx=905,
               eris="136199;", haumea="136108;", makemake="136472;")
BASE = "https://ssd.jpl.nasa.gov/api/horizons.api"

def collect(date, cache=None):
    end = date + dt.timedelta(days=1)
    sources, bodies = {}, {}
    for key, number in TARGETS.items():
        query = dict(format="json", COMMAND=number, CENTER="500@10", MAKE_EPHEM="YES",
                     EPHEM_TYPE="VECTORS", START_TIME=date, STOP_TIME=end, STEP_SIZE="1h",
                     OUT_UNITS="KM-S", VEC_TABLE=2, CSV_FORMAT="YES", REF_PLANE="ECLIPTIC", TIME_TYPE="UT")
        url = BASE + "?" + urllib.parse.urlencode(query)
        if cache:
            response = json.loads((cache / (key+".json")).read_text())
        else:
            with urllib.request.urlopen(url, timeout=35) as stream:
                response = json.load(stream)
        if response.get("signature",{}).get("source") != "NASA/JPL Horizons API" or "error" in response:
            raise ValueError(response.get("error","Unknown data source"))
        result = response["result"]
        header, _, rest = result.partition("$$SOE")
        target_token = f"({number})" if isinstance(number, int) else key.capitalize()
        if not all(v in header for v in (target_token, "Sun (10)", "KM-S", "Ecliptic of J2000.0", "GEOMETRIC", "JDUT")):
            raise ValueError(f"Unexpected Horizons header for {key}")
        rows = []
        for h, line in enumerate(rest.split("$$EOE")[0].strip().splitlines()):
            row = line.split(",")
            jd = (date - dt.date(1970,1,1)).days + 2440587.5 + h/24
            values = [float(v) for v in row[2:8]]
            if abs(float(row[0])-jd)>1e-6 or len(values)!=6 or not all(map(math.isfinite,values)):
                raise ValueError(f"Invalid epoch or vector for {key}")
            rows.append(values)
        if len(rows)!=25 or "$$EOE" not in rest:
            raise ValueError(f"Incomplete series for {key}")
        sources[key] = url
        bodies[key] = rows
    return {"date":date.isoformat(),"frame":"Heliocentric J2000 ecliptic","units":"km, km/s",
            "step_seconds":3600,"timescale":"UT","sources":sources,"bodies":bodies}

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("date", type=dt.date.fromisoformat, nargs="?", default=dt.datetime.now(dt.timezone.utc).date())
    args = parser.parse_args()
    series = collect(args.date)
    dest = Path(__file__).resolve().parents[1] / "assets/nasa/horizons.json"
    temp = dest.with_suffix(".tmp")
    temp.write_text(json.dumps(series, separators=(",",":")), encoding="utf-8")
    temp.replace(dest)
    print("Updated", dest, "for", args.date)
