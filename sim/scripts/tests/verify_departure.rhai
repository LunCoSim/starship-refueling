// The burn that sends the full ship to the Moon.
const MODEL = "/Departure/Flight/Orbit";
const NAMES = ["cut", "apogee_km", "dv_mps", "burnt_kg", "burn_s", "mass_kg", "propellant_t", "level"];
const END_S = 150.0;

fn simulation_dependencies(me, ctx) { refuel_checks::dependencies(MODEL) }
fn on_start(me, ctx) { this.source = refuel_checks::source(); this.t = 0.0; this.done = false; }
fn on_tick(me, ctx) {
    if this.done { return; }
    let f = refuel_checks::read(MODEL, NAMES); if f == () { return; }
    this.t += dt(); if (f.cut < 0.5 || f.level > 0.001) && this.t < END_S { return; }
    this.done = true; let ideal = 380.0 * 9.80665 * ln((f.mass_kg + f.burnt_kg) / f.mass_kg);
    print("[departure] rocket equation " + ideal + " m/s, " + f);
    refuel_checks::report(this.source, [
        refuel_checks::check("LeavesForTheMoon", "reachesMoon", #{ apogeeKm: f.apogee_km }),
        refuel_checks::check("LeavesForTheMoon", "rocketEquation", #{ errorMps: (f.dv_mps - ideal).abs() }),
        refuel_checks::check("LeavesForTheMoon", "budgetHolds", #{ mps: f.dv_mps }),
    ], "DEPARTURE", "REFUEL_DEPARTURE");
}
