// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Beat Bars: spectrum-style bars along the bottom of the picture,
// bouncing on a tempo. The shader has no ear - no effect here reads
// the sound - so the bars dance to the BPM the clip is set to, each
// bar with its own phase, kicked on every beat and falling between.

struct Params { bpm: f32, bars: f32, height: f32, color: vec4<f32> , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

fn ghash(n: f32) -> f32 {
    return fract(sin(n * 127.1) * 43758.5453);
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
    let bars = clamp(params.bars, 8.0, 64.0);
    let index = floor(uv.x * bars);
    let within = fract(uv.x * bars);
    // A gap between bars, so they read as bars and not a curtain.
    if (within < 0.18 || within > 0.82) {
        return c;
    }
    let beat = 60.0 / clamp(params.bpm, 40.0, 240.0);
    let t = max(frame.clip_time, 0.0);
    let since = t - floor(t / beat) * beat;
    let kick = pow(1.0 - clamp(since / beat, 0.0, 1.0), 2.0);
    // Each bar's own level: a steady shape across the row, wobbling
    // at its own rate, lifted by the beat.
    let shape = 0.35 + 0.65 * ghash(index + 1.0);
    let wobble = 0.75 + 0.25 * sin(t * (2.0 + ghash(index + 40.0) * 5.0) + index * 1.7);
    let level = clamp(shape * wobble * (0.45 + 0.75 * kick), 0.04, 1.0);
    let top = 1.0 - level * clamp(params.height, 5.0, 90.0) / 100.0;
    if (uv.y < top) {
        return c;
    }
    // Brighter at the tip, deeper at the foot.
    let along = clamp((uv.y - top) / max(1.0 - top, 0.001), 0.0, 1.0);
    let ink = from_display(params.color.rgb) * (1.25 - 0.55 * along);
    return vec4<f32>(ink, max(c.a, params.color.a));
}
