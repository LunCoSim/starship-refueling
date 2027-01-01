# The model

## What is simulated

| Model | Computes |
|---|---|
| `Docking.mo` | A rigid ship near a depot in orbit: relative motion with the orbit's tide and turn, attitude, 32 thrusters that are open or shut, a flight computer at 60 Hz that picks them every 0.4 s, contact, latches |
| `LunCo.Storage.TankLiquid` | One for each tank, from LunCoSim's library: how much of the liquid floats, how much the push has brought down, how it sloshes, when it covers the outlet, and the currents, swell and dip of filling and draining |
| `Transfer.mo` | A settling push of a ten-thousandth of a g; valves open when the liquid has come down and covers both outlets; pressure drives oxygen and methane through two lines, cooling the lines costs 1 t |
| `Chase.mo` | A tanker's way to the depot: a waiting orbit at 250 km, faster than the depot at 400 km, then half an ellipse up. The launch is timed to it |
| `Coast.mo` | The ellipse to the Moon after the burn, with the Earth's pull only. Its far end, 395,000 km, is chosen so that the way takes four days; that needs 3 m/s more than an ellipse that ends at the Moon |
| `Campaign.mo` | Rocket equation for the mission, then the depot tanker by tanker with boil-off |
| `Departure.mo` | Three vacuum engines, falling mass, a point-mass orbit until it reaches the Moon's distance |
| Starship twin | Liftoff to orbit. With 1078 t of propellant the lunar ship weighs what the other ship weighs there, 1203 t, so the flight is the same |

## Results

| Quantity | Value |
|---|---|
| Touch of the tanker | 0.073 m/s, 3.4 cm off centre, 0.8 degrees askew |
| Thruster propellant for the last 24 m | 94 kg in 486 pulses |
| 100 t from ship to ship | 22 minutes of push until the valves can open, then 4 minutes of flow; 542 kg to settle it |
| 1302 t from the depot to the lunar ship | 49 minutes, 3 of them until the valves open: a full tank has little room to fall |
| Liftoff to the depot | 3.1 hours, two turns round the Earth |
| Leaving the Earth to 6000 km before the Moon | 4.2 days |
| Propellant left when the lunar ship reaches orbit | 74.8 t |
| Propellant for the mission | 1376 t, for 9262 m/s |
| Tankers | 13, one every 6 days |
| Burn to the Moon | 391 s, 3101 m/s, 528 t left |

The tests check these against limits in `requirements/refueling.sysml`; the tanker count and the burn are also
calculated a second time without the model. OpenModelica gives the same docking, transfer and count.

## How sure is the count

It is a sum of assumptions, and very close to a step: the depot has 9 t more than it needs after tanker 13.

| Change | Tankers | Days |
|---|---|---|
| Nothing | 13 | 78 |
| Ship and depot reach orbit with 50 t left | 14 | 84 |
| A tanker brings 80 t | 17 | 102 |
| A tanker brings 120 t | 11 | 66 |
| A tanker brings 150 t | 9 | 54 |
| No boil-off | 13 | 78 |
| Boil-off 0.3 % a day | 15 | 90 |
| A tanker every 14 days | 14 | 196 |
| A tanker every day | 13 | 13 |
| A tanker every 6 hours | 13 | 3 |
| Ship weighs 100 t empty / 140 t | 11 / 16 | 66 / 96 |

**Six days between tankers** is SpaceX's target, as NASA's inspector general reports it in
[IG-26-004](https://oig.nasa.gov/wp-content/uploads/2026/03/final-report-ig-26-004-nasas-management-of-the-human-landing-system-contracts.pdf)
(March 2026; read through a web search's summary, not in the report itself). The same report says that the pad has not yet
shown the turnaround this needs. No published plan for tankers several times a day was found; the last two rows show that it
would save weeks but no tanker.

**The 100 t of a tanker does not follow from the flight in this twin.** That flight puts 199.8 t into orbit in all,
ship included. A 120 t tanker would then bring some 80 t and could not come back. The 100 t is the lower end of what
has been published, and asks for fuller tanks or a better ship than the flight that the Starship twin was fitted to.

## Assumptions

- Lunar ship 120 t empty, 5 t of crew and cargo; specific impulse 380 s.
- Speed changes: 3150 m/s to the Moon, 430 into the halo orbit, 2750 down, 2750 up, and 2 % more. Boil-off of the
  lunar ship on its way, and the wait in the halo orbit, are left out: both would ask for more.
- The depot reaches orbit with as much propellant as the lunar ship, 74.8 t.
- 1 t lost in each transfer, 0.1 % of the depot's propellant boils off each day.
- Thrusters: number, places and specific impulse (280 s). Size and shortest pulse are the Space Shuttle's.
- Thrusters that would blow at the depot are shut within 30 m, except for short pulses that stop a roll.
- Lines 25 cm wide, 3.0 bar against 1.5 bar. Settling push 0.001 m/s2.
- Sloshing loses 5 % of critical damping, as with ring baffles; a tenth of the energy of the falling liquid becomes waves.
  Both decide the 22 minutes. Without baffles it would take hours; a stronger push at the start would shorten it.
- Tanks are plain cylinders, and every tonne can be drained. At 3.6 kg of oxygen to 1 kg of methane (1140 and 424 kg/m3) the
  oxygen needs 1.34 times the methane's room; in the hull of 9 m that is 18.25 m of oxygen tank under 13.65 m of methane tank for
  the published 1600 t. The lunar ship's tanks stop under its garage and hold 1400 t (16.0 and 11.9 m); it needs 1376 t.
- The lines meet between the ships just above the floors of the tanks that give, and a short pipe reaches down to each floor.
  SpaceX has propellant connections on the ships' backs; their heights are not published.
- The lunar ship's five solar arrays follow the pictures of 2023, which are not official drawings. Two beside the depot stay
  shut while it is docked. That all are stowed during burns is assumed.
- Shape of the depot, its solar wings, and the docking gear of all ships.

## Only drawn

- Colours: oxygen blue and methane amber, so that they can be told apart. Real liquid methane is clear.
- Where each floating drop is, the streaks that run along the lines, and the shape of the currents in the tanks. How strong
  the currents are, how high the liquid wells up over an inlet and dips over an outlet, follows from the flow in kg/s, with a
  plate 1.5 m in radius over each opening: an assumption. In the time-lapse the flow is spread over each tanker's whole visit. How much liquid floats, its film, the size
  of the drops, the pools and their waves are the model's.
- In a time-lapse the settling thrusters blow without a pause. They would push in short pulses, 3 % of the time.
- The curve of the tanker's climb on the map; the flight itself is the Starship twin's. The dots on the maps are far too big.
- Covers over the attitude thrusters. Their openings lie in one column; `Docking.mo` has each pod's four at one point.
- Gas of the thrusters and engines: shape by eye, brightness from how far the valve is open.
- Tanks, frames and lines inside the ships that are cut open.
- The tankers' coming and going in the time-lapse. The numbers, and the liquid in the depot that is cut open, are the model's.
- Light of the engines on the hull.

## Left out

Sloshing that pushes the ships (the liquid model gives the force, `Docking.mo` does not use it yet), bending, gas pressure in the tanks over time, heat, the push of thruster gas on the
depot (its impulse is counted), what brings the tanker from its arrival to the last 24 m, and the flights of the tankers back to Earth.
