// The lunar Starship from the moment the booster is caught to orbit, in the flight model of the Starship twin.
const MODEL = "/Orbit/ShipFlight";
const NAMES = ["phase_out", "propellant_kg", "apogee_now_m", "perigee_now_m"];
const END_S = 200.0;

fn simulation_dependencies(me, ctx) { refuel_checks::dependencies(MODEL) }
fn on_start(me, ctx) { this.source = refuel_checks::source(); this.t = 0.0; this.done = false; }
fn on_tick(me, ctx) {
    if this.done { return; }
    let f = refuel_checks::read(MODEL, NAMES); if f == () { return; }
    this.t += dt(); if f.phase_out < 3.5 && this.t < END_S { return; }
    this.done = true; print("[orbit] " + f);
    refuel_checks::report(this.source, [
        refuel_checks::check("LanderReachesOrbit", "arrivalPropellant", #{ errorT: if f.phase_out < 3.5 { 999.0 } else { (f.propellant_kg / 1000.0 - 74.8).abs() } }),
    ], "ORBIT", "REFUEL_ORBIT");
}
