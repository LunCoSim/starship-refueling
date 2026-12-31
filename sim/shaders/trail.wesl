//!@capability lunco.surface.v1
import bevy_pbr::render::forward_io::VertexOutput;
import lunco::shaders::pbr_lit::{lit_surface, surface_point};
import lunco::shaders::surface::{SurfacePoint, SurfaceSample};

//! A path round the Earth on a map, drawn as a thin tube round the middle of the geometry: its angle counts from +Y
//! towards +X. Only what has been flown shows, from `tail` to `head`, and it fades towards the tail. The tube is the part
//! of the path from `from_rad` to `to_rad`, which may count more than one turn.
//!@default color 1.0,1.0,1.0
//!@default glow_cd_m2 60000.0
//!@default from_rad 0.0
//!@default to_rad 6.2832
//!@default head 6.2832
//!@default tail 0.0
//!@default faint 0.0
struct Material {
    color: vec3<f32>,
    glow_cd_m2: f32,
    from_rad: f32,
    to_rad: f32,
    head: f32,
    tail: f32,
    /// Light of the path that is not flown yet, against the head's.
    faint: f32,
}
@group(constants::MATERIAL_BIND_GROUP) @binding(0) var<uniform> mat: Material;

fn surface_at(at: SurfacePoint, m: Material) -> SurfaceSample {
    var a = atan2(at.position.x, at.position.y); if a < 0.0 { a += 6.2831853; }
    var light = m.faint;
    for (var k = 0; k < 4; k += 1) {
        let w = a + 6.2831853*f32(k);
        if w >= m.from_rad - 0.002 && w <= m.to_rad + 0.002 && w <= m.head && w >= m.tail {
            let s = (w - m.tail)/max(m.head - m.tail, 1.0e-4); light = max(light, 0.12 + 0.88*s*s);
        }
    }
    return SurfaceSample(light <= 0.0, vec3<f32>(0.0), 1.0, 0.0, 0.0, at.normal, m.color*m.glow_cd_m2*light);
}
@fragment
fn fragment(input: VertexOutput, @builtin(front_facing) is_front: bool) -> @location(0) vec4<f32> {
    return lit_surface(input, is_front, surface_at(surface_point(input), mat));
}
