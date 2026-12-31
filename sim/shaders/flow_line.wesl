//!@capability lunco.surface.v1
import bevy_pbr::render::forward_io::VertexOutput;
import lunco::shaders::pbr_lit::{lit_surface, surface_point};
import lunco::shaders::surface::{SurfacePoint, SurfaceSample};

//! A propellant line, drawn so that the flow inside can be seen: bright pieces run along the pipe, from -Y to +Y, while
//! `flow` is above 0. `shift_m` is how far they have run: the model counts it, so they stop with the flow. The colour and the brightness are an explanation, not a look through steel.
//!@default color 0.16,0.42,0.95
//!@default flow  0.0
//!@default shift_m 0.0
//!@default start_m 0.0
//!@default glow_cd_m2 26000.0
struct Material {
    color: vec3<f32>,
    flow: f32,
    shift_m: f32,
    start_m: f32,
    glow_cd_m2: f32,
}
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mat: Material;

fn surface_at(at: SurfacePoint, m: Material) -> SurfaceSample {
    let s = fract((at.position.y + m.start_m - m.shift_m)/1.6);
    let piece = smoothstep(0.0, 0.25, s)*(1.0 - smoothstep(0.55, 1.0, s));
    let on = clamp(m.flow, 0.0, 1.0);
    let light = (m.color*0.75 + vec3<f32>(0.25))*m.glow_cd_m2*on*(0.18 + 0.82*piece);
    return SurfaceSample(false, mix(vec3<f32>(0.30, 0.31, 0.33), m.color, 0.35), 0.35, 0.6, 0.5, at.normal, light);
}
@fragment
fn fragment(input: VertexOutput, @builtin(front_facing) is_front: bool) -> @location(0) vec4<f32> {
    return lit_surface(input, is_front, surface_at(surface_point(input), mat));
}
