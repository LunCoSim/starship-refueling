// Shifts a prim that tools/build_scenes.py made with `slide`: each axis is a pair of arms, which turn by t, -2t and t
// and so shift the end by 2*ARM*cos(t), without turning it. For what flies, a program can only turn parts.
const ARM = 200.0;

fn end(path) { path + "/X1/X2/X3/Y1/Y2/Y3/Z1/Z2/Z3" }

/// Every part that `to` turns, for `simulation_dependencies`.
fn parts(path) {
    let out = []; let at = path;
    for axis in ["X", "Y", "Z"] { for i in 1..4 { at += "/" + axis + i; out.push(find_path(at)); } }
    out
}

/// Put the prim at `place`, metres in the axes of its parent.
fn to(path, place) {
    let at = path;
    for axis in 0..3 {
        let name = ["X", "Y", "Z"][axis]; let t = acos(place[axis] / (2.0 * global::ARM));
        for step in [[1, t], [2, -2.0 * t], [3, t]] {
            at += "/" + name + step[0]; let half = 0.5 * step[1];
            set_local_rotation(find_path(at), if axis == 2 { [sin(half), 0.0, 0.0, cos(half)] } else { [0.0, 0.0, sin(half), cos(half)] });
        }
    }
}
