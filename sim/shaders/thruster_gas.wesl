//!@capability lunco.medium.v1
import bevy_pbr::render::mesh_view_bindings::globals;
import lunco::shaders::lunco_noise::vnoise;
import lunco::shaders::medium::MediumSample;
import lunco::shaders::sun_direction::{scene_sun, sun_in_object};
import lunco::shaders::volume::{VolumeLight, VolumeRay, no_light};

//! Gas of one attitude thruster in vacuum. It leaves the top of a Cylinder on Y, `length_m` high and `bound_m` in
//! radius, downwards. Computed: the gas spreads like a source flow, its density falling as cos^spread of the angle to
//! the axis and with the square of the distance (Roberts 1963). By eye: how much sunlight the cooling gas and its
//! frozen droplets return, the short glow in the first metre, and the streaks.

//!@default bound_m   5.0
//!@default length_m  13.0
//!@default nozzle_m  0.16
//!@default spread    5.0
//!@default level     0.0
//!@default sunlit    0.30
//!@default glow_cd_m2 90000.0
//!@default steps     30.0
//!@default seed      0.0
struct Material {
    bound_m: f32,
    length_m: f32,
    nozzle_m: f32,
    spread: f32,
    level: f32,
    sunlit: f32,
    glow_cd_m2: f32,
    steps: f32,
    seed: f32,
}
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mat: Material;

fn jitter(p: vec2<f32>) -> f32 { return fract(sin(dot(p, vec2<f32>(12.9898, 78.233)))*43758.547); }

/// x: density against that at the nozzle, y: the hot root. `p.y` is 0 at the nozzle, negative below.
fn gas(p: vec3<f32>, m: Material, t: f32) -> vec2<f32> {
    let s = -p.y; if s < 0.0 { return vec2<f32>(0.0); }
    let along = s + 1.5*m.nozzle_m; let r2 = dot(p.xz, p.xz) + along*along; let r = sqrt(r2);
    let angle = pow(along/r, m.spread);
    // Streaks keep their direction from the nozzle and run outwards.
    let d = p/r; let streak = vnoise(vec3<f32>(d.x*9.0 + m.seed, d.z*9.0, r*0.55 - t*34.0))*0.6 + vnoise(vec3<f32>(d.x*22.0, d.z*22.0 + m.seed, r*0.3 - t*30.0))*0.4;
    let dense = m.nozzle_m*m.nozzle_m/r2*angle*(0.45 + 1.1*streak);
    let fade = (1.0 - smoothstep(0.45*m.length_m, m.length_m, s))*(1.0 - smoothstep(0.5*m.bound_m, m.bound_m, length(p.xz)));
    let x = s/m.nozzle_m; let q = length(p.xz)/m.nozzle_m;
    let root = exp(-q*q/(0.8 + 0.05*x*x))*exp(-x/5.0);
    return vec2<f32>(dense*fade, root);
}

fn medium_at(position: vec3<f32>, m: Material) -> MediumSample {
    let g = gas(position - vec3<f32>(0.0, 0.5*m.length_m, 0.0), m, 0.0);
    let out = m.level*(g.x*vec3<f32>(9.0e4, 9.6e4, 1.05e5)*m.sunlit*8.0 + g.y*m.glow_cd_m2*vec3<f32>(0.75, 0.82, 1.0));
    return MediumSample(0.0, 0.0, vec3<f32>(0.0), out);
}
fn medium_majorant(m: Material) -> f32 { return 0.0; }

fn light_along(ray: VolumeRay) -> VolumeLight {
    if mat.level < 0.01 { return no_light(); }
    let eye = ray.start - vec3<f32>(0.0, 0.5*mat.length_m, 0.0); let toward = ray.direction;
    let a = max(dot(toward.xz, toward.xz), 1.0e-9); let b = dot(eye.xz, toward.xz); let c = dot(eye.xz, eye.xz) - mat.bound_m*mat.bound_m;
    let h = b*b - a*c; if h <= 0.0 { return no_light(); }
    let y = select(-1.0, 1.0, toward.y >= 0.0)*max(abs(toward.y), 1.0e-6);
    let y0 = (-mat.length_m - eye.y)/y; let y1 = -eye.y/y;
    let from_m = max(0.0, max((-b - sqrt(h))/a, min(y0, y1))); let to_m = min(ray.solid_m, min((-b + sqrt(h))/a, max(y0, y1)));
    if to_m <= from_m { return no_light(); }
    let sun = scene_sun(); let onward = dot(ray.world_direction, sun.direction);
    // Fine droplets send most light on, some back: bright against the Sun, thin with it.
    let phase = 0.35 + 1.5*pow(max(onward, 0.0), 6.0);
    let lit = sun.illuminance*mat.sunlit*phase*vec3<f32>(0.93, 0.97, 1.0);
    let near = clamp(-b/a, from_m, to_m); let scale = 0.35;
    let u0 = asinh((from_m - near)/scale); let u1 = asinh((to_m - near)/scale);
    let n = clamp(mat.steps, 12.0, 96.0); let du = (u1 - u0)/n; let j = jitter(ray.pixel); var light = vec3<f32>(0.0);
    for (var i = 0.0; i < n; i += 1.0) {
        let u = u0 + (i + j)*du; let g = gas(eye + toward*(near + scale*sinh(u)), mat, globals.time);
        light += (g.x*8.0*lit + g.y*mat.glow_cd_m2*vec3<f32>(0.75, 0.84, 1.0))*scale*cosh(u)*du;
    }
    return VolumeLight(light*mat.level, 0.0, near);
}
