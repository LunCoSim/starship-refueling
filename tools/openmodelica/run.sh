#!/bin/sh
# Solve the models in OpenModelica, a second solver, and compare with docs/MODEL.md: tools/openmodelica/run.sh
# LUNCO_LIBRARY is assets/models/LunCo/package.mo of LunCoSim 2.8 of the library or newer; beside $LUNCOSIM by default.
cd "$(dirname "$0")/../.."; here=$PWD; out=${OUT:-$(mktemp -d)}; lib=${LUNCO_LIBRARY:-$(dirname "$(readlink -f "$(command -v "${LUNCOSIM:-luncosim}")")")/assets/models/LunCo/package.mo}
one() { m=$1; mkdir -p "$out/$m"; cd "$out/$m"
  printf 'loadFile("%s/sim/models/%s.mo"); getErrorString();\nsimulate(%s, stopTime=%s, numberOfIntervals=%s, outputFormat="csv"); getErrorString();\n' "$here" "$m" "$m" "$2" "$3" > r.mos
  omc r.mos > log 2>&1; }
settled() { m=Settled; mkdir -p "$out/$m"; cd "$out/$m"
  printf 'loadFile("%s"); loadFile("%s/sim/models/Transfer.mo"); loadFile("%s/tools/openmodelica/Settled.mo"); getErrorString();\nsimulate(Settled, stopTime=%s, numberOfIntervals=%s, outputFormat="csv"); getErrorString();\n' "$lib" "$here" "$here" "$1" "$2" > r.mos
  omc r.mos > log 2>&1; }
one Docking 120 1200 & settled 3000 3000 & one Campaign 12 1200 & one Departure 460 2300 & one Chase 12000 6000 & one Coast 500000 5000 & wait
python3 - "$out" <<'P'
import csv, sys
bad = 0
def last(m): return {k: float(v) for k, v in list(csv.DictReader(open(f"{sys.argv[1]}/{m}/{m}_res.csv")))[-1].items()}
def near(what, got, want, off):
    global bad; ok = abs(got - want) <= off; bad += not ok; print("PASS" if ok else "FAIL", what, round(got, 4), "expected", want, "+-", off)
d = last("Docking"); near("captured", d["captured"], 1, 0); near("contact speed", d["contact_closing_mps"], 0.0729, 0.004); near("off centre", d["contact_lateral_m"], 0.034, 0.02)
t = last("Settled"); near("tonnes moved", t["process.moved_t"], 100, 0.1); near("valves open", t["opened_s"], 1439, 30); near("settled by then", t["settled"], 1, 0.01); near("settling propellant", t["process.settling_kg"], 542, 12)
h = last("Chase"); near("tanker at the depot", h["tanker_m"], 6778137, 200); near("no way left", h["behind_km"], 0, 1); near("burns between the orbits", h["burn_mps"], 85.7, 1)
k = last("Coast"); near("days to the Moon, against Kepler's equation", k["day"], 4.198, 0.01); near("ends before the Moon", k["ship_m"], 384400000 - 6000000, 2e5)
c = last("Campaign"); near("tankers", c["flights"], 14, 0); near("needed", c["need_t"], 1301.8, 0.1)
p = last("Departure"); near("speed change", p["dv_mps"], 3101, 5); near("propellant left", p["propellant_t"], 528, 3)
sys.exit(bad > 0)
P
