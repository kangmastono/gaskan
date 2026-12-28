// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Spiral Ring: a spirograph torus of rainbow lines, turning. A
// rotating animation; it does not follow the sound.

struct Params { size: f32 , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

fn ghash(n: f32) -> f32 {
    return fract(sin(n * 127.1) * 43758.5453);
}

fn rainbow(hue: f32) -> vec3<f32> {
    let h = fract(hue) * 6.0;
    let x = 1.0 - abs(h - floor(h / 2.0) * 2.0 - 1.0);
    var rgb = vec3<f32>(0.0);
    if (h < 1.0) { rgb = vec3<f32>(1.0, x, 0.0); }
    else if (h < 2.0) { rgb = vec3<f32>(x, 1.0, 0.0); }
    else if (h < 3.0) { rgb = vec3<f32>(0.0, 1.0, x); }
    else if (h < 4.0) { rgb = vec3<f32>(0.0, x, 1.0); }
    else if (h < 5.0) { rgb = vec3<f32>(x, 0.0, 1.0); }
    else { rgb = vec3<f32>(1.0, 0.0, x); }
    return rgb;
}

fn kick(t: f32, bpm: f32) -> f32 {
    let beat = 60.0 / clamp(bpm, 40.0, 240.0);
    let since = t - floor(t / beat) * beat;
    return pow(1.0 - clamp(since / beat, 0.0, 1.0), 2.0);
}

fn bar_level(index: f32, t: f32, bpm: f32) -> f32 {
    let shape = 0.3 + 0.7 * ghash(index + 1.0);
    let wobble = 0.7 + 0.3 * sin(t * (2.0 + ghash(index + 40.0) * 6.0) + index * 1.7);
    return clamp(shape * wobble * (0.4 + 0.85 * kick(t, bpm)), 0.05, 1.0);
}

fn effect(uv0: vec2<f32>) -> vec4<f32> {
    let c = sample(uv0);
    // The sticker's place on the frame, dragged and resized on the
    // monitor: outside its box the picture passes through, inside
    // the drawing is made in the box's own coordinates.
    let centre = vec2<f32>(params.pos_x, params.pos_y) / 100.0;
    let zoom = clamp(vec2<f32>(params.zoom_x, params.zoom_y) / 100.0,
        vec2<f32>(0.05), vec2<f32>(4.0));
    if (any(abs(uv0 - centre) > zoom * 0.5)) {
        return c;
    }
    let uv = vec2<f32>(0.5) + (uv0 - centre) / zoom;
    let aspect = frame.size.x / max(frame.size.y, 1.0);
    let p = vec2<f32>((uv.x - 0.5) * aspect, uv.y - 0.5);
    let scale = clamp(params.size, 20.0, 100.0) / 100.0;
    let radius = length(p) / scale;
    let angle = atan2(p.y, p.x);
    let t = max(frame.clip_time, 0.0);
    // Curved lines winding round the ring: each strand is where the
    // radius matches a wave of the angle, turning with time.
    var glow = 0.0;
    var hue = 0.0;
    for (var i = 0; i < 5; i++) {
        let fi = f32(i);
        let wave = 0.34 + 0.1 * sin(angle * 3.0 + fi * 1.2566 + t * 0.9)
            + 0.045 * sin(angle * 7.0 - fi * 2.1 - t * 1.4);
        let dist = abs(radius - wave);
        let strand = smoothstep(0.012, 0.002, dist);
        if (strand > glow) {
            glow = strand;
            hue = fract(fi / 5.0 + angle / 6.2831853 + t * 0.03);
        }
    }
    let ink = from_display(rainbow(hue));
    return vec4<f32>(c.rgb + ink * glow * 1.2, max(c.a, glow));
}
