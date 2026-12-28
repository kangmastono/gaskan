// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Glow Runner: a runner pictogram in glowing strokes over a pool
// of light, limbs cycling. Drawn from capsules by the shader - an
// original approach to a runner sticker.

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

fn capsule(p: vec2<f32>, a: vec2<f32>, b: vec2<f32>, width: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return smoothstep(width, width * 0.45, length(pa - ba * h));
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
    let scale = clamp(params.size, 30.0, 100.0) / 100.0;
    let p = vec2<f32>((uv.x - 0.5) * aspect, uv.y - 0.5) / scale;
    let t = max(frame.clip_time, 0.0);
    let phase = t * 7.0;
    let swing = sin(phase);
    let swing2 = sin(phase + 3.14159265);
    // Joints of a runner leaning into the stride.
    let hip = vec2<f32>(-0.02, -0.02 + abs(cos(phase)) * 0.02);
    let shoulder = vec2<f32>(0.13, -0.24);
    let head = vec2<f32>(0.2, -0.34);
    let knee1 = hip + vec2<f32>(0.16 + swing * 0.13, 0.17 - max(swing, 0.0) * 0.09);
    let foot1 = knee1 + vec2<f32>(0.05 - swing * 0.2, 0.19 - max(-swing, 0.0) * 0.1);
    let knee2 = hip + vec2<f32>(0.16 + swing2 * 0.13, 0.17 - max(swing2, 0.0) * 0.09);
    let foot2 = knee2 + vec2<f32>(0.05 - swing2 * 0.2, 0.19 - max(-swing2, 0.0) * 0.1);
    let elbow1 = shoulder + vec2<f32>(-0.1 + swing2 * 0.09, 0.13);
    let hand1 = elbow1 + vec2<f32>(0.13 + swing2 * 0.05, 0.02);
    let elbow2 = shoulder + vec2<f32>(-0.1 + swing * 0.09, 0.13);
    let hand2 = elbow2 + vec2<f32>(0.13 + swing * 0.05, 0.02);
    var ink = capsule(p, hip, shoulder, 0.045);
    ink = max(ink, smoothstep(0.075, 0.05, length(p - head)));
    ink = max(ink, capsule(p, hip, knee1, 0.04));
    ink = max(ink, capsule(p, knee1, foot1, 0.034));
    ink = max(ink, capsule(p, hip, knee2, 0.04));
    ink = max(ink, capsule(p, knee2, foot2, 0.034));
    ink = max(ink, capsule(p, shoulder, elbow1, 0.032));
    ink = max(ink, capsule(p, elbow1, hand1, 0.028));
    ink = max(ink, capsule(p, shoulder, elbow2, 0.032));
    ink = max(ink, capsule(p, elbow2, hand2, 0.028));
    // The pool of light on the floor.
    let pool = smoothstep(0.42, 0.0, length(vec2<f32>(p.x * 0.75, (p.y - 0.4) * 3.2)));
    let green = from_display(vec3<f32>(0.35, 1.0, 0.45));
    var rgb = c.rgb + green * pool * 0.4;
    rgb = mix(rgb, from_display(vec3<f32>(0.92, 1.0, 0.94)), ink);
    rgb = rgb + green * ink * 0.55;
    return vec4<f32>(rgb, max(c.a, max(ink, pool * 0.5)));
}
