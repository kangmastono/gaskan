// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Rainbow Bars: spectrum bars graded across the rainbow, mirrored
// under their baseline like a reflection on a glossy floor.
// Bouncing on the BPM set - no effect here reads the sound itself.

struct Params { bpm: f32, bars: f32, height: f32 , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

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
    let base = 0.68;
    let bars = clamp(params.bars, 12.0, 72.0);
    let index = floor(uv.x * bars);
    let within = fract(uv.x * bars);
    if (within < 0.18 || within > 0.82) {
        return c;
    }
    let t = max(frame.clip_time, 0.0);
    let level = bar_level(index, t, params.bpm);
    let tall = level * clamp(params.height, 5.0, 70.0) / 100.0;
    let ink = from_display(rainbow(uv.x * 0.85));
    if (uv.y < base && uv.y > base - tall) {
        let along = (uv.y - (base - tall)) / max(tall, 0.001);
        return vec4<f32>(ink * (1.2 - 0.45 * along), c.a);
    }
    // The reflection: the same bar under the baseline, fading down.
    if (uv.y >= base && uv.y < base + tall * 0.55) {
        let fade = 1.0 - (uv.y - base) / max(tall * 0.55, 0.001);
        return vec4<f32>(mix(c.rgb, ink, 0.45 * fade), c.a);
    }
    return c;
}
