# Agent guide

Read `README.md` and `docs/MODEL.md` first.

| Part | Owner |
|---|---|
| Physics, flight computer, tanker count | `sim/models/*.mo` |
| Shapes, wiring, parameters, cameras | `tools/build_scenes.py`, which writes every `.usda` |
| Ships and booster, also cut open | the twins `starship` and `lunar-starship`: change them there, and only reference them here (`@twin://…`), never copy. `luncosim twin update` takes their newest version |
| Moving things to where the models say | `sim/scripts/travel.rhai`, `slide.rhai` |
| Thruster gas, liquids, lines (picture only) | `sim/shaders/*.wesl` |
| Requirements and limits | `requirements/refueling.sysml`; tests read them from there |

- Do not edit `.usda` as text: change `tools/build_scenes.py`, run `LUNCOSIM=… tools/build.sh [part of a path]`.
  It needs `../lunar-starship` beside this folder, or `LUNAR_STARSHIP=/path`.
- Run `tools/test.sh` before every commit, and `tools/openmodelica/run.sh` after a change in `sim/models`.
- LunCoSim's Modelica compiler wants every array fully set before use, and whole-array assignments in events.
- Look at a picture after every change: `tools/shoot.sh SCENE FOLDER TIMES SIZE --camera PATH`.
- Every new number has a source, or stands with the assumptions in `docs/MODEL.md`.
- Never tune an input to get a wanted number of tankers.
- Films are made in [lunco-video](https://github.com/LunCoSim/lunco-video), not here.
