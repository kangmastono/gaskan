// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Spectrum Ring: bars round a ring graded blue into green, light
// rays spreading from behind them, the middle empty for text or a
// logo. Bouncing on the BPM set - no effect here reads the sound.

struct Params { bpm: f32, bars: f32, size: f32 , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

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
    let radius = length(p);
    let inner = clamp(params.size, 10.0, 90.0) / 200.0;
    let turn = fract(atan2(p.x, -p.y) / 6.2831853);
    let t = max(frame.clip_time, 0.0);
    // Rays: soft spokes turning slowly behind the ring.
    let spokes = pow(0.5 + 0.5 * sin(turn * 6.2831853 * 24.0 + t * 0.7), 6.0);
    let ray_fade = smoothstep(inner + 0.34, inner, radius) * step(inner, radius);
    var rgb = c.rgb + from_display(vec3<f32>(0.1, 0.6, 0.9)) * spokes * ray_fade * 0.35;
    let bars = clamp(params.bars, 24.0, 120.0);
    let index = floor(turn * bars);
    let within = fract(turn * bars);
    if (within > 0.24 && within < 0.76 && radius >= inner) {
        let level = bar_level(index, t, params.bpm);
        let outer = inner + 0.015 + level * 0.13;
        if (radius <= outer) {
            // Blue at the top, through cyan, to green at the bottom.
            let hue = mix(0.62, 0.36, abs(turn - 0.5) * 2.0);
            let along = clamp((radius - inner) / max(outer - inner, 0.001), 0.0, 1.0);
            rgb = from_display(rainbow(hue)) * (0.85 + 0.55 * along);
        }
    }
    return vec4<f32>(rgb, c.a);
}
