// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Waveform Line: a thin line across the middle, swelling on a
// tempo. An animation on the BPM set, not a drawing of the sound.

struct Params { bpm: f32, height: f32, color: vec4<f32> , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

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
    let t = max(frame.clip_time, 0.0);
    let amp = clamp(params.height, 2.0, 60.0) / 100.0
        * (0.45 + 0.75 * kick(t, params.bpm));
    // A waveform's envelope: quiet at the edges, busy in the middle.
    let envelope = sin(uv.x * 3.14159265);
    let wave = 0.5 + amp * envelope * (
        sin(uv.x * 75.4 - t * 12.566)
        + 0.6 * sin(uv.x * 150.8 + t * 18.85)
        + 0.35 * sin(uv.x * 301.6 - t * 31.4)) / 1.95;
    let dist = abs(uv.y - wave);
    let core = smoothstep(0.0045, 0.0015, dist);
    let glow = smoothstep(0.03, 0.0, dist) * 0.25;
    let ink = from_display(params.color.rgb);
    return vec4<f32>(c.rgb + ink * (core + glow), max(c.a, params.color.a * core));
}
