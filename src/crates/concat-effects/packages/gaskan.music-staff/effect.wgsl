// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Music Staff: notes on five staff lines, cyan-graded, swaying.
// Drawn by the shader; a gentle animation, not sound-reactive.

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

fn note(p: vec2<f32>, at: vec2<f32>, scale: f32) -> f32 {
    // The head: a tilted ellipse. The stem rises from its right.
    let d = (p - at) / scale;
    let head = length(vec2<f32>(d.x * 0.8 + d.y * 0.35, d.y * 1.5 - d.x * 0.2));
    var ink = smoothstep(1.0, 0.82, head);
    let stem = smoothstep(0.09, 0.04, abs(d.x - 0.92))
        * step(-3.4, d.y) * step(d.y, 0.1);
    // The flag curling off the stem's top.
    let flag_d = length(vec2<f32>((d.x - 1.45) * 1.4, (d.y + 2.9) * 0.75));
    let flag = smoothstep(1.0, 0.7, flag_d) * step(0.9, d.x);
    return max(ink, max(stem, flag));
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
    let scale = clamp(params.size, 30.0, 100.0) / 100.0;
    var ink = 0.0;
    // Five staff lines across the middle.
    for (var i = 0; i < 5; i++) {
        let y = (f32(i) - 2.0) * 0.055 * scale;
        ink = max(ink, smoothstep(0.004, 0.0015, abs(p.y - y)) * step(abs(p.x), 0.46 * aspect * scale));
    }
    // Notes stepping up and down the staff, bobbing in turn.
    for (var i = 0; i < 6; i++) {
        let fi = f32(i);
        let x = (-0.36 + fi * 0.145) * aspect * scale;
        let step_y = sin(fi * 1.9) * 0.09 * scale;
        let bob = sin(t * 2.2 + fi * 1.1) * 0.012;
        ink = max(ink, note(p, vec2<f32>(x, step_y + bob), 0.035 * scale));
    }
    let colour = from_display(mix(vec3<f32>(0.0, 0.85, 1.0),
        vec3<f32>(0.2, 0.4, 1.0), uv.x));
    return vec4<f32>(c.rgb + colour * ink * 1.15, max(c.a, ink));
}
