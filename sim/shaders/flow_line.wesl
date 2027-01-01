//!@capability lunco.surface.v1
import bevy_pbr::render::forward_io::VertexOutput;
import lunco::shaders::pbr_lit::{lit_surface, surface_point};
import lunco::shaders::surface::{SurfacePoint, SurfaceSample};

//! A propellant line, drawn so that the liquid inside can be seen: it has the liquid's colour, and lighter streaks and
//! dark gaps of all lengths race from -Y to +Y while `flow` is above 0. `shift_m` is how far they have run: the model counts it, so they
//! stop with the flow. The colour and the brightness are an explanation, not a look through steel.
//!@default color 0.16,0.42,0.95
//!@default flow  0.0
//!@default shift_m 0.0
//!@default start_m 0.0
//!@default glow_cd_m2 17000.0
struct Material {
    color: vec3<f32>,
    flow: f32,
    shift_m: f32,
    start_m: f32,
    glow_cd_m2: f32,
}
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mat: Material;

fn chance(n: f32) -> f32 { return fract(sin(n*12.9898)*43758.547); }
fn rough(x: f32) -> f32 { let i = floor(x); let f = fract(x); return mix(chance(i), chance(i + 1.0), f*f*(3.0 - 2.0*f)); }

fn surface_at(at: SurfacePoint, m: Material) -> SurfaceSample {
    let run = at.position.y + m.start_m - m.shift_m; let turn = atan2(at.position.x, at.position.z);
    // Long surges, and short streaks that wind a little round the pipe.
    let surge = rough(run*0.9); let streak = rough(run*3.1 + 1.7*sin(turn)) ;
    let bright = smoothstep(0.35, 0.95, 0.6*surge + 0.4*streak);
    let on = clamp(m.flow, 0.0, 1.0);
    let light = (m.color*(0.30 + 1.1*bright) + vec3<f32>(0.75)*pow(bright, 3.0))*m.glow_cd_m2*on;
    return SurfaceSample(false, mix(vec3<f32>(0.30, 0.31, 0.33), m.color, 0.35 + 0.5*on), 0.35, 0.6*(1.0 - on), 0.5, at.normal, light);
}
@fragment
fn fragment(input: VertexOutput, @builtin(front_facing) is_front: bool) -> @location(0) vec4<f32> {
    return lit_surface(input, is_front, surface_at(surface_point(input), mat));
}
