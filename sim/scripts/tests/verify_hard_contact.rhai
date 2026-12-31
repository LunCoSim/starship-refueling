// The ship comes in too fast: it must be refused.
const MODEL = "/Docking/Control";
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
    // It must have touched, too fast, and must not be held.
    let failed = 0; if f.refused < 0.5 { failed += 1; } if f.captured > 0.5 { failed += 1; } if f.contact_closing_mps <= 0.10 { failed += 1; }
    refuel_checks::report(this.source, [refuel_checks::check("HardContactIsRefused", "hardContactRefused", #{ failedChecks: failed })], "HARD CONTACT", "REFUEL_HARD_CONTACT");
}
