#!/bin/sh
# Solve the models in OpenModelica, a second solver, and compare with docs/MODEL.md: tools/openmodelica/run.sh
cd "$(dirname "$0")/../.."; here=$PWD; out=${OUT:-$(mktemp -d)}
one() { m=$1; mkdir -p "$out/$m"; cd "$out/$m"
  printf 'loadFile("%s/sim/models/%s.mo"); getErrorString();\nsimulate(%s, stopTime=%s, numberOfIntervals=%s, outputFormat="csv"); getErrorString();\n' "$here" "$m" "$m" "$2" "$3" > r.mos
  omc r.mos > log 2>&1; }
one Docking 120 1200 & one Transfer 700 1400 & one Campaign 12 1200 & one Departure 460 2300 & wait
python3 - "$out" <<'P'
import csv, sys
bad = 0
def last(m): return {k: float(v) for k, v in list(csv.DictReader(open(f"{sys.argv[1]}/{m}/{m}_res.csv")))[-1].items()}
def near(what, got, want, off):
    global bad; ok = abs(got - want) <= off; bad += not ok; print("PASS" if ok else "FAIL", what, round(got, 4), "expected", want, "+-", off)
d = last("Docking"); near("captured", d["captured"], 1, 0); near("contact speed", d["contact_closing_mps"], 0.0729, 0.004); near("off centre", d["contact_lateral_m"], 0.034, 0.02)
t = last("Transfer"); near("tonnes moved", t["moved_t"], 100, 0.1); near("settling propellant", t["settling_kg"], 184.6, 3)
c = last("Campaign"); near("tankers", c["flights"], 14, 0); near("needed", c["need_t"], 1301.8, 0.1)
p = last("Departure"); near("speed change", p["dv_mps"], 3101, 5); near("propellant left", p["propellant_t"], 528, 3)
sys.exit(bad > 0)
P
