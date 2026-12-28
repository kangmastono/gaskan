// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Rainbow Flowers: two psychedelic flowers on stems, drawn by the
// shader - petals graded round the rainbow, swaying gently.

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

fn flower(p: vec2<f32>, centre: vec2<f32>, radius: f32, spin: f32) -> vec4<f32> {
    let d = p - centre;
    let dist = length(d);
    let angle = atan2(d.y, d.x);
    // Petals: the edge breathes in and out round the circle.
    let petal = radius * (0.72 + 0.28 * cos(angle * 7.0 + spin));
    if (dist > petal) {
        return vec4<f32>(0.0);
    }
    let hue = fract(angle / 6.2831853 + dist / radius * 0.55 + spin * 0.05);
    var ink = rainbow(hue);
    // The heart of the flower.
    if (dist < radius * 0.3) {
        ink = vec3<f32>(1.0, 0.85, 0.1);
    }
    let edge = smoothstep(petal, petal - 0.012, dist);
    return vec4<f32>(from_display(ink), edge);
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
    let t = max(frame.clip_time, 0.0);
    let sway = sin(t * 1.4) * 0.015;
    let scale = clamp(params.size, 20.0, 100.0) / 100.0;
    var rgb = c.rgb;
    var alpha = c.a;
    // Stems first, curving down from each flower.
    for (var i = 0; i < 2; i++) {
        let side = select(-1.0, 1.0, i == 1);
        let top = vec2<f32>(side * 0.24 * scale + sway * side, -0.18 * scale);
        let bend = top.x + sin((p.y - top.y) * 4.0 + side) * 0.03;
        let stem = smoothstep(0.012, 0.005, abs(p.x - bend))
            * step(top.y, p.y) * step(p.y, 0.5);
        rgb = mix(rgb, from_display(vec3<f32>(0.1, 0.75, 0.25)), stem);
        alpha = max(alpha, stem);
    }
    let left = flower(p, vec2<f32>(-0.24 * scale - sway, -0.2 * scale),
        0.21 * scale, t * 0.25);
    let right = flower(p, vec2<f32>(0.24 * scale + sway, -0.24 * scale),
        0.17 * scale, -t * 0.3);
    rgb = mix(rgb, left.rgb, left.a);
    alpha = max(alpha, left.a);
    rgb = mix(rgb, right.rgb, right.a);
    alpha = max(alpha, right.a);
    return vec4<f32>(rgb, alpha);
}
