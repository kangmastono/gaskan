// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Asap Rokok: a transparent sticker drawn over the picture.

struct Params { speed: f32, amount: f32, color: vec4<f32>, pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

fn rnd(n: f32) -> f32 { return fract(sin(n * 127.1) * 43758.5453); }

fn noise(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let w = f * f * (3.0 - 2.0 * f);
    let n = i.x + i.y * 57.0;
    return mix(mix(rnd(n), rnd(n + 1.0), w.x), mix(rnd(n + 57.0), rnd(n + 58.0), w.x), w.y);
}

fn fbm(p: vec2<f32>) -> f32 {
    return 0.5 * noise(p) + 0.3 * noise(p * 2.1) + 0.2 * noise(p * 4.3);
}

fn effect(uv0: vec2<f32>) -> vec4<f32> {
    let c = sample(uv0);
    let centre = vec2<f32>(params.pos_x, params.pos_y) / 100.0;
    let zoom = clamp(vec2<f32>(params.zoom_x, params.zoom_y) / 100.0,
        vec2<f32>(0.05), vec2<f32>(4.0));
    if (any(abs(uv0 - centre) > zoom * 0.5)) {
        return c;
    }
    let uv = vec2<f32>(0.5) + (uv0 - centre) / zoom;
    // x in widths of the height, so round things stay round.
    let p = vec2<f32>((uv.x - 0.5) * 1.7778, uv.y - 0.5);
    let t = max(frame.clip_time, 0.0) * params.speed / 100.0;
    let amount = clamp(params.amount, 0.0, 100.0) / 100.0;
    var ink = from_display(params.color.rgb);
    var light = 0.0;
    var cover = 0.0;
    let up = clamp(0.5 - p.y, 0.0, 1.0);
    for (var i: i32 = 0; i < 2; i++) {
        let n = f32(i);
        let sway = (fbm(vec2<f32>(n * 5.0, p.y * 4.0 + t * 0.9)) - 0.5) * up * 0.55;
        let width = 0.008 + up * 0.07;
        let d = abs(p.x - sway);
        cover += exp(-d * d / (width * width)) * (0.4 + 0.6 * fbm(vec2<f32>(p.x * 14.0, p.y * 9.0 + t * 1.6 + n)));
    }
    cover *= amount * (1.0 - smoothstep(0.55, 0.95, up)) * 0.8;
    // Soft edges, so the sticker's box never shows.
    let edge = smoothstep(0.0, 0.10, uv.x) * smoothstep(0.0, 0.10, 1.0 - uv.x)
        * smoothstep(0.0, 0.06, uv.y) * smoothstep(0.0, 0.06, 1.0 - uv.y);
    light = light * edge * params.color.a;
    cover = clamp(cover * edge * params.color.a, 0.0, 1.0);
    let rgb = mix(c.rgb, ink, cover) + ink * light;
    return vec4<f32>(rgb, max(c.a, max(cover, clamp(light, 0.0, 1.0))));
}
