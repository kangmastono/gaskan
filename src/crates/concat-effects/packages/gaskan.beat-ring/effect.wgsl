// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Circular Spectrum: small bars all round a ring, rainbow-graded
// round the circle - purple at the top, blue upper right, green
// lower right and below, yellow-green lower left - with the middle
// left empty for a photo or logo. Like every effect here it has no
// ear: the bars bounce on the BPM the clip is set to, kicked on
// every beat, each bar with its own level. Colour Mode switches the
// rainbow for one colour of the user's choosing.

struct Params { bpm: f32, bars: f32, size: f32, mode: f32, color: vec4<f32> , pos_x: f32, pos_y: f32, zoom_x: f32, zoom_y: f32 }

fn ghash(n: f32) -> f32 {
    return fract(sin(n * 127.1) * 43758.5453);
}

// A hue wheel in display space: 0 is red, and the ring starts at
// purple (0.78) at the top, running clockwise.
fn rainbow(hue: f32) -> vec3<f32> {
    let h = fract(hue) * 6.0;
    let x = 1.0 - abs(h - floor(h / 2.0) * 2.0 - 1.0);
    var rgb = vec3<f32>(0.0);
    if (h < 1.0) {
        rgb = vec3<f32>(1.0, x, 0.0);
    } else if (h < 2.0) {
        rgb = vec3<f32>(x, 1.0, 0.0);
    } else if (h < 3.0) {
        rgb = vec3<f32>(0.0, 1.0, x);
    } else if (h < 4.0) {
        rgb = vec3<f32>(0.0, x, 1.0);
    } else if (h < 5.0) {
        rgb = vec3<f32>(x, 0.0, 1.0);
    } else {
        rgb = vec3<f32>(1.0, 0.0, x);
    }
    return rgb;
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
    // Work in frame-height units so the ring stays round on any frame.
    let aspect = frame.size.x / max(frame.size.y, 1.0);
    let p = vec2<f32>((uv.x - 0.5) * aspect, uv.y - 0.5);
    let radius = length(p);
    let inner = clamp(params.size, 10.0, 95.0) / 200.0;
    let bars = clamp(params.bars, 12.0, 96.0);
    // 0 at the top, clockwise, so the rainbow sits as described.
    let turn = fract(atan2(p.x, -p.y) / 6.2831853);
    let index = floor(turn * bars);
    let within = fract(turn * bars);
    if (within < 0.22 || within > 0.78 || radius < inner) {
        return c;
    }
    let beat = 60.0 / clamp(params.bpm, 40.0, 240.0);
    let t = max(frame.clip_time, 0.0);
    let since = t - floor(t / beat) * beat;
    let kick = pow(1.0 - clamp(since / beat, 0.0, 1.0), 2.0);
    let shape = 0.3 + 0.7 * ghash(index + 1.0);
    let wobble = 0.7 + 0.3 * sin(t * (2.0 + ghash(index + 40.0) * 6.0) + index * 1.7);
    let level = clamp(shape * wobble * (0.4 + 0.85 * kick), 0.05, 1.0);
    let outer = inner + 0.02 + level * 0.15;
    if (radius > outer) {
        return c;
    }
    let along = clamp((radius - inner) / max(outer - inner, 0.001), 0.0, 1.0);
    var ink = from_display(rainbow(0.78 - turn * 0.72));
    if (params.mode > 0.5) {
        ink = from_display(params.color.rgb);
    }
    ink = ink * (0.85 + 0.5 * along);
    return vec4<f32>(ink, max(c.a, params.color.a));
}
