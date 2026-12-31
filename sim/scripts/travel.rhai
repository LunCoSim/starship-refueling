// Puts things where the models say, in every simulation step: the travelling frame that holds the ships (y up from the
// Earth, x along the flight) and the ship that docks, or the tankers of the time-lapse. It decides nothing.
import "slide" as slide;

fn world() { for name in ["Docking", "LanderDocking", "Transfer", "Filling", "Campaign", "Departure", "Chase", "Coast"] { if find_path("/" + name) != () && find_path("/" + name) > 0 { return "/" + name; } } () }

fn simulation_dependencies(me, ctx) {
    let w = world(); let models = [find_path(w + "/Flight/Frame")]; let moved = [find_path(w + "/Flight/Local")];
    if w == "/Docking" || w == "/LanderDocking" { models.push(find_path(w + "/Control")); moved += slide::parts(w + "/Flight/Local/Ship"); moved.push(find_path(slide::end(w + "/Flight/Local/Ship") + "/Hull")); }
    if w == "/Campaign" { models.push(find_path(w + "/Tankers")); moved += slide::parts(w + "/Flight/Local/Ship"); moved.push(find_path(slide::end(w + "/Flight/Local/Ship") + "/Hull")); }
    if global::DOTS[w] != () { models.push(find_path(w + "/Flow")); for d in global::DOTS[w] { moved += arm(w, d[0]); } }
    #{ modelica_entities: models, entity_reads: models, entity_writes: moved, query_reads: ["ReadPorts"], required_inputs: [] }
}

// The dots of the two maps: name, angle and distance from the middle of the Earth.
const DOTS = #{ "/Chase": [["DepotDot", "depot_rad", ()], ["TankerDot", "tanker_rad", "tanker_m"]], "/Coast": [["ShipDot", "ship_rad", "ship_m"]] };
const MAP_ARM = 2.5e8;
const DEPOT_M = 6778137.0;
fn arm(w, dot) { let p = w + "/Flight/Local/Map/" + dot; [find_path(p), find_path(p + "/A"), find_path(p + "/A/B"), find_path(p + "/A/B/C")] }
fn about_z(a) { [0.0, 0.0, sin(0.5 * a), cos(0.5 * a)] }

fn values(path, names) {
    let out = #{};
    for port in read_ports(find_path(path), names).ports { out[port.name] = port.value; }
    for name in names { if out[name] == () { return (); } }
    out
}

/// Quaternion [x, y, z, w] of the frame with the axes x, y, z.
fn frame(x, y, z) {
    let t = x[0] + y[1] + z[2];
    if t > 0.0 { let s = 2.0 * sqrt(t + 1.0); return [(y[2] - z[1]) / s, (z[0] - x[2]) / s, (x[1] - y[0]) / s, 0.25 * s]; }
    if x[0] > y[1] && x[0] > z[2] { let s = 2.0 * sqrt(1.0 + x[0] - y[1] - z[2]); return [0.25 * s, (y[0] + x[1]) / s, (z[0] + x[2]) / s, (y[2] - z[1]) / s]; }
    if y[1] > z[2] { let s = 2.0 * sqrt(1.0 + y[1] - x[0] - z[2]); return [(y[0] + x[1]) / s, 0.25 * s, (z[1] + y[2]) / s, (z[0] - x[2]) / s]; }
    let s = 2.0 * sqrt(1.0 + z[2] - x[0] - y[1]); [(z[0] + x[2]) / s, (z[1] + y[2]) / s, 0.25 * s, (x[1] - y[0]) / s]
}

fn on_start(me, ctx) { this.world = world(); }

fn on_tick(me, ctx) {
    let w = this.world; let l = w + "/Flight/Local";
    let f = values(w + "/Flight/Frame", ["up_x", "up_y", "up_z", "along_x", "along_y", "along_z"]);
    if f == () { return; }
    let up = [f.up_x, f.up_y, f.up_z]; let along = [f.along_x, f.along_y, f.along_z];
    if vlen(along) < 0.5 { return; }
    set_local_rotation(find_path(l), frame(along, up, vcross(along, up)));
    if w == "/Docking" || w == "/LanderDocking" {
        let s = values(w + "/Control", ["x_m", "y_m", "z_m", "quat_x", "quat_y", "quat_z", "quat_w"]);
        if s != () && s.quat_w > 0.5 { slide::to(l + "/Ship", [s.x_m, s.y_m, s.z_m]); set_local_rotation(find_path(slide::end(l + "/Ship") + "/Hull"), [s.quat_x, s.quat_y, s.quat_z, s.quat_w]); }
    }
    if global::DOTS[w] != () {
        for d in global::DOTS[w] {
            let model = find_path(w + "/Flow"); let turn = get(model, d[1]); let far = if d[2] == () { global::DEPOT_M } else { get(model, d[2]) }; if turn == () || far == () { return; }
            // Two arms along x, turned by t and -2t, reach 2*MAP_ARM*cos(t) from the middle; the whole stands at the angle from +y towards +x.
            let t = acos(far / (2.0 * global::MAP_ARM)); let parts = arm(w, d[0]); let steps = [1.5707963267948966 - turn, t, -2.0 * t, t];
            for i in 0..4 { set_local_rotation(parts[i], about_z(steps[i])); }
        }
    }
    if w == "/Campaign" {
        let s = values(w + "/Tankers", ["ship_x_m", "ship_y_m", "ship_z_m"]);
        if s != () { slide::to(l + "/Ship", [s.ship_x_m, s.ship_y_m, s.ship_z_m]); }
    }
}
