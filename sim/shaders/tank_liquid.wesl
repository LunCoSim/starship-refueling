//!@capability lunco.medium.v1
import bevy_pbr::render::mesh_view_bindings::globals;
import lunco::shaders::lunco_noise::vnoise;
import lunco::shaders::medium::MediumSample;
import lunco::shaders::volume::{VolumeLight, VolumeRay, no_light};

//! Liquid in a tank that is cut open along its axis: only the half with z < 0 is drawn. The Cylinder is the inside of
//! the tank, `height_m` high and `radius_m` in radius. The models say how deep the liquid is (`depth_m`), how far it has
//! fallen to the bottom since the push began (`fallen`, 0 it floats, 1 it lies there), how much it still sloshes
//! (`slosh`) and whether it flows (`flow`). The shape of the drops and the waves is by eye; so is the colour, which
//! tells oxygen from methane: both are nearly clear.

//!@default radius_m 4.3
//!@default height_m 18.0
//!@default depth_m  1.0
//!@default fallen   1.0
//!@default slosh    0.0
//!@default flow     0.0
//!@default color    0.16,0.42,0.95
//!@default light_cd_m2 15000.0
//!@default seed     0.0
struct Material {
    radius_m: f32,
    height_m: f32,
    depth_m: f32,
    fallen: f32,
    slosh: f32,
    flow: f32,
    light_cd_m2: f32,
    seed: f32,
    color: vec3<f32>,
}
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mat: Material;

fn melt(a: f32, b: f32, k: f32) -> f32 { let h = clamp(0.5 + 0.5*(b - a)/k, 0.0, 1.0); return mix(b, a, h) - k*h*(1.0 - h); }
fn hash(n: f32) -> f32 { return fract(sin(n*91.345 + mat.seed*7.7)*47453.545); }

/// Metres to the liquid, negative inside it. `p.y` counts from the tank's lower end.
fn liquid(p: vec3<f32>, t: f32) -> f32 {
    let r = length(p.xz); let wall = r - mat.radius_m;
    // What has come down lies there, with waves that die away and a small ripple where it flows.
    let lying = mat.depth_m*smoothstep(0.35, 1.0, mat.fallen);
    let wave = mat.slosh*mat.fallen*(0.55*sin(0.62*p.x + 1.9*t) + 0.25*sin(1.3*p.x - 2.7*t + 0.8*p.z)) + 0.05*mat.flow*sin(3.1*p.x + 6.0*t)*cos(2.3*p.z - 4.0*t);
    var d = p.y - lying - wave*min(1.0, lying);
    if mat.fallen < 0.995 {
        // Until then drops float, wobble and drift to the bottom.
        let left = 1.0 - smoothstep(0.55, 1.0, mat.fallen);
        for (var i = 0.0; i < 9.0; i += 1.0) {
            let a = 6.2832*hash(i + 1.0); let out = mat.radius_m*0.72*sqrt(hash(i + 20.0));
            let high = mat.height_m*(0.10 + 0.80*fract(0.618*i + hash(3.0)));
            let c = vec3<f32>(out*cos(a), mix(high, 0.4, smoothstep(0.0, 1.0, mat.fallen)) + 0.25*sin(0.5*t + i), -abs(out*sin(a)));
            let size = (0.55 + 0.75*hash(i + 40.0))*pow(max(left, 0.001), 0.33);
            let q = p - c; let wob = 0.10*sin(2.1*q.x + 0.9*t + i) * sin(1.9*q.y - 0.7*t);
            d = melt(d, length(q) - size + wob, 0.7);
        }
    }
    return max(d, wall);
}

fn medium_at(position: vec3<f32>, m: Material) -> MediumSample {
    let inside = position.z < 0.0 && position.y + 0.5*m.height_m < m.depth_m && length(position.xz) < m.radius_m;
    return MediumSample(select(0.0, 1.5, inside), 0.0, m.color, vec3<f32>(0.0));
}
fn medium_majorant(m: Material) -> f32 { return 1.5; }

fn light_along(ray: VolumeRay) -> VolumeLight {
    if mat.depth_m < 0.003 { return no_light(); }
    let eye = ray.start + vec3<f32>(0.0, 0.5*mat.height_m, 0.0); let v = normalize(ray.direction);
    let a = max(dot(v.xz, v.xz), 1.0e-9); let b = dot(eye.xz, v.xz); let c = dot(eye.xz, eye.xz) - mat.radius_m*mat.radius_m;
    let h = b*b - a*c; if h <= 0.0 { return no_light(); }
    var from_m = max(0.0, (-b - sqrt(h))/a); let to_m = min(ray.solid_m, (-b + sqrt(h))/a);
    // The cut: nothing in front of z = 0.
    if eye.z > 0.0 { if v.z >= 0.0 { return no_light(); } from_m = max(from_m, -eye.z/v.z); }
    if to_m <= from_m { return no_light(); }
    let t = globals.time; var at = from_m + 0.001; var hit = false;
    for (var i = 0; i < 72; i += 1) {
        let d = liquid(eye + v*at, t);
        if d < 0.006 { hit = true; break; }
        at += max(0.6*d, 0.01); if at > to_m { break; }
    }
    if !hit { return no_light(); }
    let p = eye + v*at; let e = 0.03;
    // On the face of the cut the liquid is seen through a flat pane; elsewhere through its own skin.
    let pane = p.z > -0.02 && at - from_m < 0.05;
    var n = normalize(vec3<f32>(liquid(p + vec3<f32>(e, 0.0, 0.0), t) - liquid(p - vec3<f32>(e, 0.0, 0.0), t),
        liquid(p + vec3<f32>(0.0, e, 0.0), t) - liquid(p - vec3<f32>(0.0, e, 0.0), t), liquid(p + vec3<f32>(0.0, 0.0, e), t) - liquid(p - vec3<f32>(0.0, 0.0, e), t)));
    // How much liquid lies behind the point.
    var deep = 0.0; let stride = 0.55;
    for (var i = 0; i < 14; i += 1) { let q = at + stride*(f32(i) + 0.5); if q > to_m { break; } deep += stride*step(liquid(eye + v*q, t), 0.0); }
    let under = max(-liquid(p + vec3<f32>(0.0, 0.0, -0.05), t), 0.0);
    let caustic = 0.80 + 0.40*vnoise(vec3<f32>(p.x*0.7, p.y*0.7 - t*(0.25 + 1.6*mat.flow), t*0.35 + mat.seed));
    let body = mix(mat.color, vec3<f32>(0.75, 0.90, 1.0), 0.45*exp(-0.55*deep));
    let edge = pow(1.0 - abs(dot(n, v)), 3.0);
    let lamp = normalize(vec3<f32>(-0.35, 0.65, 0.68)); let shine = pow(max(dot(reflect(v, n), lamp), 0.0), 60.0);
    var light = body*mat.light_cd_m2*(0.35 + 0.65*exp(-0.10*deep))*caustic;
    if pane { light += mat.light_cd_m2*1.5*exp(-pow(under/0.07, 2.0))*vec3<f32>(0.8, 0.92, 1.0); }
    else { light += mat.light_cd_m2*(0.55*edge + 3.0*shine)*vec3<f32>(0.9, 0.96, 1.0); }
    return VolumeLight(light, clamp(0.55 + 0.4*(1.0 - exp(-0.5*deep)), 0.0, 0.95), at);
}
