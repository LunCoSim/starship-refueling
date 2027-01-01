// The number of tankers, counted a second time without the model.
const MODEL = "/Campaign/Tankers";
const NAMES = ["day", "flights", "ready", "ready_day", "need_t", "depot_t", "boiled_kg", "mission_kg"];

fn simulation_dependencies(me, ctx) { refuel_checks::dependencies(MODEL) }
/// Tonnes: a ship of 120 t with 5 t of cargo, 9080 m/s and 2 % more, 380 s; 1 t lost in each transfer; 0.1 % a day boils off, 6 days between tankers.
fn count() {
    let mission = 125.0 * (exp(9080.0 * 1.02 / (380.0 * 9.80665)) - 1.0); let need = mission - 74.8 + 1.0;
    let depot = 74.8; let n = 0;
    while depot < need && n < 60 { n += 1; depot = depot * exp(-0.001 * 6.0) + 100.0 - 1.0; }
    #{ tankers: n, need: need, depot: depot }
}
fn on_start(me, ctx) { this.source = refuel_checks::source(); this.t = 0.0; this.done = false; }
fn on_tick(me, ctx) {
    if this.done { return; }
    let f = refuel_checks::read(MODEL, NAMES); if f == () { return; }
    this.t += dt(); if f.ready < 0.5 && this.t < 30.0 { return; }
    this.done = true; let c = count(); print("[campaign] model " + f + ", counted again " + c);
    refuel_checks::report(this.source, [
        refuel_checks::check("DepotFilled", "tankerCount", #{ difference: if f.ready > 0.5 { f.flights - c.tankers } else { 99.0 } }),
        refuel_checks::check("DepotFilled", "tankersPlausible", #{ tankers: f.flights }),
    ], "CAMPAIGN", "REFUEL_CAMPAIGN");
}
