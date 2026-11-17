# Makes src/places.ts from the US Census Bureau's Gazetteer place file (public domain).
# From the project folder:
#   curl -O https://www2.census.gov/geo/docs/maps-data/data/gazetteer/2025_Gazetteer/2025_Gaz_place_national.zip
#   python3 server/jobs/scripts/make-places.py 2025_Gaz_place_national.zip
import re
import sys
import zipfile

# The Census point for a few cities is off (San Francisco's includes the Farallon Islands).
FIXES = {("CA", "san francisco"): (37.775, -122.419), ("HI", "honolulu"): (21.307, -157.858)}

source = zipfile.ZipFile(sys.argv[1])
lines = source.read(source.namelist()[0]).decode("latin-1").splitlines()
best = {}
for line in lines[1:]:
    f = line.split("|")
    state, name, land, lat, lon = f[0], f[4], int(f[7]), float(f[11]), float(f[12].strip())
    # "Abbeville city" -> "abbeville", "McLean CDP" -> "mclean", "Nashville-Davidson metropolitan government (balance)" -> "nashville-davidson"
    words = re.sub(r"\s*\(balance\)$", "", name).split(" ")
    while len(words) > 1 and (words[-1][:1].islower() or words[-1] == "CDP"):
        words.pop()
    base = " ".join(words).lower()
    keys = {base, base.split("-")[0], base.split("/")[0]}
    for key in keys:
        # Two places with one name in a state (a city and a CDP): keep the bigger one.
        if (state, key) not in best or land > best[(state, key)][0]:
            best[(state, key)] = (land, lat, lon)
for key, point in FIXES.items():
    best[key] = (0, *point)

rows = sorted(f"{s}|{k}|{v[1]:.3f}|{v[2]:.3f}" for (s, k), v in best.items())
with open("server/jobs/src/places.ts", "w") as out:
    out.write("// US places (cities, towns and census-designated places) with their latitude and longitude,\n"
              "// as \"STATE|name|lat|lon\" lines. From the US Census Bureau 2025 Gazetteer Files (public domain):\n"
              "// https://www.census.gov/geographies/reference-files/time-series/geo/gazetteer-files.html\n"
              "// Made by server/jobs/scripts/make-places.py.\n\nexport default `" + "\n".join(rows) + "`;\n")
print(f"{len(rows)} places")
