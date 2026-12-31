// The ship closes in, touches and is latched.
const MODEL = "/LanderDocking/Control";
const NAMES = ["gap_m", "x_m", "captured", "refused", "contact_time_s", "contact_closing_mps", "contact_lateral_m", "contact_lateral_mps", "contact_angle_deg", "shortest_pulse_s", "propellant_kg", "pulses", "toward_depot_ns"];
const END_S = 240.0;

fn simulation_dependencies(me, ctx) { refuel_checks::dependencies(MODEL) }
fn on_start(me, ctx) { this.source = refuel_checks::source(); this.t = 0.0; this.after = 0.0; this.done = false; }
fn on_tick(me, ctx) {
    if this.done { return; }
    let f = refuel_checks::read(MODEL, NAMES); if f == () { return; }
    this.t += dt(); if f.captured > 0.5 || f.refused > 0.5 { this.after += dt(); }
    if this.after < 15.0 && this.t < END_S { return; }
    this.done = true; print("[docking] " + f);
    refuel_checks::report(this.source, [
        refuel_checks::check("LanderDocks", "softContact", #{ closingMps: f.contact_closing_mps, lateralM: f.contact_lateral_m, lateralMps: f.contact_lateral_mps, angleDeg: f.contact_angle_deg }),
        refuel_checks::check("LanderDocks", "latched", #{ captured: f.captured, gapErrorM: (-f.x_m - 9.9).abs() }),
        refuel_checks::check("LanderDocks", "shortestPulse", #{ seconds: f.shortest_pulse_s }),
    ], "DOCKING", "REFUEL_LANDER_DOCKING");
}
