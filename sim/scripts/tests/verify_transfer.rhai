// Propellant settles, flows and arrives.
const MODEL = "/Transfer/Process";
const NAMES = ["clock_s", "from_lox_kg", "from_ch4_kg", "to_lox_kg", "to_ch4_kg", "lost_kg", "moved_kg", "flow_kgs", "bond", "done", "settling_kg"];
const GIVES = ["/Transfer/Flight/Local/Ship/Liquidfromlox/Liquid", "/Transfer/Flight/Local/Ship/Liquidfromch4/Liquid"];
const END_S = 60.0;

fn simulation_dependencies(me, ctx) { let d = refuel_checks::dependencies(MODEL); let tanks = global::GIVES.map(|p| find_path(p)); d.modelica_entities += tanks; d.entity_reads += tanks; d }
/// Share of the liquid that lies at the outlet, in the emptier of the two tanks that give.
fn settled() { let a = get(find_path(global::GIVES[0]), "lower"); let b = get(find_path(global::GIVES[1]), "lower"); if a < b { a } else { b } }
fn held(f) { f.from_lox_kg + f.from_ch4_kg + f.to_lox_kg + f.to_ch4_kg + f.lost_kg }
fn on_start(me, ctx) { this.source = refuel_checks::source(); this.t = 0.0; this.done = false; this.first = (); this.opened = (); this.opened_s = 0.0; this.worst = 0.0; }
fn on_tick(me, ctx) {
    if this.done { return; }
    let f = refuel_checks::read(MODEL, NAMES); if f == () || held(f) < 1000.0 { return; }
    this.t += dt();
    if this.first == () { this.first = f; }
    let off = (held(f) - held(this.first)).abs() / 1000.0; if off > this.worst { this.worst = off; }
    if this.opened == () && f.flow_kgs > 1.0 { this.opened = settled(); this.opened_s = f.clock_s; }
    if f.done < 0.5 && this.t < END_S { return; }
    this.done = true; let load = this.first.from_lox_kg + this.first.from_ch4_kg - f.from_lox_kg - f.from_ch4_kg;
    print("[transfer] left " + load + " kg, balance off by " + this.worst + " t at most, valves opened after " + this.opened_s + " s with " + this.opened + " settled, " + f);
    refuel_checks::report(this.source, [
        refuel_checks::check("PropellantTransferred", "propellantKept", #{ tonnes: this.worst }),
        refuel_checks::check("PropellantTransferred", "liquidSettled", #{ fallenAtOpening: if this.opened == () { 0.0 } else { this.opened }, bondNumber: f.bond }),
        refuel_checks::check("PropellantTransferred", "delivered", #{ tonnesShort: if f.done > 0.5 { 100.0 - f.moved_kg / 1000.0 } else { 999.0 } }),
    ], "TRANSFER", "REFUEL_TRANSFER");
}
