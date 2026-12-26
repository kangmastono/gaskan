// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Overlay: partikel seluruh layar di atas gambar.
//
// kind_overlay 0 Salju (titik putih jatuh melayang), 1 Hujan (garis
// miring jatuh cepat), 2 Debu Emas (titik emas berkilau melayang
// naik). amount adalah intensitasnya (key tidak boleh bernama
// "intensity": nama itu reserved untuk mix filter), speed kecepatan.
//
// Satu putaran loop 4 detik pada speed 100; partikel jatuh/naik
// sejumlah bulat tinggi layar per putaran, jadi sambungannya mulus.

struct Params {
    kind_overlay: f32,
    amount: f32,
    speed: f32,
}

const G_TAU: f32 = 6.28318531;

/// Garis hujan miring: kisi kolom sepanjang arah jatuh.
fn g_rain(p: vec2<f32>, u: f32) -> f32 {
    let dirv = normalize(vec2<f32>(0.18, 1.0));
    let perp = vec2<f32>(-dirv.y, dirv.x);
    let along = dot(p, dirv);
    let across = dot(p, perp) * 42.0;
    let cell = floor(across);
    let r1 = hash(vec2<f32>(cell, 7.0), 3.0);
    let r2 = hash(vec2<f32>(cell, 11.0), 5.0);
    let fx = (fract(across) - 0.5 - (r1 - 0.5) * 0.45) / 42.0;
    let head = fract(r2 * 9.0 + u * 6.0);
    let rel = fract(along - head + 0.5) - 0.5;
    let line = 1.0 - smoothstep(0.0012, 0.0035, abs(fx));
    let tail = smoothstep(-0.085, -0.008, rel) * (1.0 - smoothstep(-0.008, 0.004, rel));
    return line * tail * (0.45 + 0.55 * r1);
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let c = sample(uv);
    let kind = i32(round(clamp(params.kind_overlay, 0.0, 2.0)));
    let amount = clamp(params.amount, 0.0, 100.0) / 100.0;
    let sp = clamp(params.speed, 0.0, 300.0) / 100.0;
    let t = max(frame.clip_time, 0.0);
    let u = fract(t * sp / 4.0);
    let aspect = frame.size.x / max(frame.size.y, 1.0);
    let p = vec2<f32>(uv.x * aspect, uv.y);

    if (amount <= 0.0) {
        return c;
    }

    if (kind == 1) {
        let a = clamp(g_rain(p, u) * 0.85 * amount, 0.0, 1.0);
        let ink = from_display(vec3<f32>(0.82, 0.90, 1.0));
        return vec4<f32>(mix(c.rgb, ink, a), c.a);
    }

    if (kind == 2) {
        // Debu emas: titik kecil naik, berkilau bergantian.
        var glow = 0.0;
        for (var k: i32 = 0; k < 70; k++) {
            let kf = f32(k);
            let r1 = hash(vec2<f32>(kf, 1.0), 31.0);
            let r2 = hash(vec2<f32>(kf, 2.0), 37.0);
            let r3 = hash(vec2<f32>(kf, 3.0), 41.0);
            let x = fract(r1 + sin(G_TAU * (2.0 * u) + r3 * G_TAU) * 0.015) * aspect;
            let y = fract(r2 - u);
            let radius = 0.0025 + r3 * 0.005;
            let d = length(p - vec2<f32>(x, y));
            let twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(G_TAU * (3.0 * u) + r1 * G_TAU));
            glow += (1.0 - smoothstep(radius * 0.3, radius, d)) * twinkle;
        }
        let gold = from_display(vec3<f32>(1.0, 0.78, 0.35));
        return vec4<f32>(c.rgb + gold * clamp(glow, 0.0, 1.0) * amount, c.a);
    }

    // Salju: titik putih jatuh melayang, dua kecepatan jatuh.
    var total = 0.0;
    for (var k: i32 = 0; k < 90; k++) {
        let kf = f32(k);
        let r1 = hash(vec2<f32>(kf, 1.0), 11.0);
        let r2 = hash(vec2<f32>(kf, 2.0), 13.0);
        let r3 = hash(vec2<f32>(kf, 3.0), 17.0);
        let fall = 1.0 + floor(r3 * 2.0);
        let x = fract(r1 + sin(G_TAU * (2.0 * u) + r3 * G_TAU) * 0.012) * aspect;
        let y = fract(r2 + u * fall);
        let radius = 0.0035 + r3 * 0.006;
        let d = length(p - vec2<f32>(x, y));
        total += (1.0 - smoothstep(radius * 0.4, radius, d)) * (0.35 + 0.65 * r1);
    }
    let a = clamp(total, 0.0, 1.0) * 0.9 * amount;
    return vec4<f32>(mix(c.rgb, vec3<f32>(1.0), a), c.a);
}
