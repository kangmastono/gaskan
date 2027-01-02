// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Spektrum Halus: fine mirrored bars, transparent around them. An animation on the BPM set, not a drawing of the sound.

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
    // 72 thin bars; each height eases between neighbours in time, so
    // the row moves like one soft wave instead of flickering.
    let count = 72.0;
    let at = uv.x * count;
    let index = floor(at);
    let wave = 0.55 + 0.25 * sin(index * 0.23 - t * 3.1) + 0.20 * sin(index * 0.61 + t * 4.3);
    let envelope = pow(sin(clamp(uv.x, 0.0, 1.0) * 3.14159265), 1.5);
    let half = clamp(params.height, 2.0, 60.0) / 100.0 * envelope
        * wave * (0.55 + 0.55 * kick(t, params.bpm)) + 0.003;
    let across = abs(fract(at) - 0.5);
    let bar = smoothstep(0.26, 0.14, across);
    let dist = abs(uv.y - 0.5);
    let core = bar * smoothstep(half + 0.003, half - 0.003, dist);
    let glow = smoothstep(half + 0.05, half, dist) * 0.22 * envelope;
    // From the chosen colour on the left to pink on the right.
    let ink = mix(from_display(params.color.rgb),
        from_display(vec3<f32>(1.0, 0.35, 0.85)), uv.x);
    let lit = (core * 0.9 + glow) * params.color.a;
    return vec4<f32>(c.rgb * (1.0 - core * 0.5) + ink * lit, max(c.a, lit));
}
