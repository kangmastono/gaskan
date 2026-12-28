// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Wave Line: a glowing wave across the middle, swelling on a tempo.
// An animation, not a drawing of the sound: no effect here reads the
// audio, so the wave keeps the BPM the clip is set to.

struct Params { bpm: f32, height: f32, color: vec4<f32> , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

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
    let beat = 60.0 / clamp(params.bpm, 40.0, 240.0);
    let t = max(frame.clip_time, 0.0);
    let since = t - floor(t / beat) * beat;
    let kick = pow(1.0 - clamp(since / beat, 0.0, 1.0), 2.0);
    let amp = clamp(params.height, 2.0, 60.0) / 100.0 * (0.55 + 0.65 * kick);
    let wave = 0.5
        + amp * sin(uv.x * 18.85 - t * 6.2831853 / beat)
        + amp * 0.45 * sin(uv.x * 37.7 + t * 9.424778 / beat);
    let dist = abs(uv.y - wave);
    let core = smoothstep(0.012, 0.004, dist);
    let glow = smoothstep(0.09, 0.0, dist) * 0.35;
    let ink = from_display(params.color.rgb);
    let mixed = c.rgb + ink * (core * 1.2 + glow);
    return vec4<f32>(mixed, max(c.a, params.color.a * core));
}
