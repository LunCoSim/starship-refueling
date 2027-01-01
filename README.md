# Starship Refueling

A [LunCoSim](https://github.com/LunCoSim/lunco-sim) twin of how a lunar Starship could be filled in Earth orbit:
it lifts off on Super Heavy, tankers fill a depot, the ship docks, takes the propellant and leaves for the Moon.

**Result: 13 tankers and a depot fill it: 14 launches in 78 days, and one more for the ship itself.** The count depends on numbers that are not published; see
[how sure is it](docs/MODEL.md#how-sure-is-the-count).

| Scene | Shows | Model |
|---|---|---|
| `launch.usda`, `climb.usda` | The lunar Starship lifts off on Super Heavy, and climbs to orbit | flight model of the [Starship twin](https://github.com/LunCoSim/starship) |
| `docking.usda`, `lander_docking.usda` | A tanker, then the lunar ship, docks on 32 attitude thrusters | `Docking.mo` |
| `transfer.usda`, `filling.usda` | Liquid settles and flows; both ships are cut open | `Transfer.mo`, `LunCo.Storage.TankLiquid` |
| `chase.usda`, `coast.usda` | Maps: a tanker's way from Texas to the depot, and the way to the Moon | `Chase.mo`, `Coast.mo` |
| `campaign.usda` | Time-lapse: tanker after tanker, until the depot holds enough | `Campaign.mo` |
| `departure.usda` | The burn to the Moon | `Departure.mo` |

## Open it

```sh
git clone https://github.com/LunCoSim/starship-refueling && cd starship-refueling
luncosim twin fetch --yes --no-data   # the Starship and Lunar Starship twins, without their terrain
luncosim .                         # or: luncosim --scene sim/scenes/transfer.usda
```

The launch, the climb and the test of the climb also need the ground round Starbase: for them leave out `--no-data`.

It needs a LunCoSim whose library has `LunCo.Storage.TankLiquid` (library 3.4.0 or newer).

## Check it

```sh
LUNCOSIM=/path/to/luncosim tools/test.sh     # eight cases, about a minute; JOBS=2 with little memory
tools/openmodelica/run.sh                    # the same models in OpenModelica, a second solver
```

One case brings the ship in too fast and passes only when the twin refuses the docking.

What is simulated, what is only drawn, and every assumption: [docs/MODEL.md](docs/MODEL.md).
Sources: [docs/REFERENCES.md](docs/REFERENCES.md).
