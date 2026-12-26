// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Visual: gerak kamera pelan + kecerahan, kontras, vignette.
//
// camera 0 Diam, 1 Melayang (geser + zoom lambat sinusoidal),
// 2 Zoom (zoom in perlahan lalu kembali, mulus tanpa lompatan),
// 3 Pan (geser horizontal bolak-balik mulus). amount mengatur
// seberapa jauh geraknya. Kecerahan dan kontras dikerjakan di ruang
// display (seperti yang dilihat mata), vignette di cahaya linear
// seperti paket vignette bawaan.

struct Params {
    camera: f32,
    amount: f32,
    brightness: f32,
    contrast: f32,
    vignette: f32,
}

const G_TAU: f32 = 6.28318531;

/// uv dicerminkan kembali ke 0..1 supaya tepi tidak kosong.
fn g_mirror(u: vec2<f32>) -> vec2<f32> {
    let t = abs(u);
    let f = t - 2.0 * floor(t * 0.5);
    return select(f, 2.0 - f, f > vec2<f32>(1.0));
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let camera = i32(round(clamp(params.camera, 0.0, 3.0)));
    let amount = clamp(params.amount, 0.0, 100.0) / 100.0;
    let t = max(frame.clip_time, 0.0);

    var scale = 1.0;
    var shift = vec2<f32>(0.0);
    if (camera == 1) {
        // Melayang: putaran 8 detik, geser kecil + napas zoom.
        let ph = G_TAU * t / 8.0;
        scale = 1.0 + amount * (0.045 + 0.025 * (0.5 - 0.5 * cos(ph)));
        shift = vec2<f32>(sin(ph) * 0.018, sin(ph * 0.5 + 1.1) * 0.012) * amount;
    } else if (camera == 2) {
        // Zoom: masuk perlahan dalam 5 detik, kembali dalam 5 detik,
        // jadi berulang tanpa lompatan di titik sambung.
        let ph = G_TAU * t / 10.0;
        let into = 0.5 - 0.5 * cos(ph);
        scale = 1.0 + amount * 0.28 * into;
    } else if (camera == 3) {
        // Pan: geser horizontal bolak-balik, putaran 10 detik.
        let ph = G_TAU * t / 10.0;
        scale = 1.0 + amount * 0.14;
        shift = vec2<f32>(sin(ph) * 0.055 * amount, 0.0);
    }

    let suv = vec2<f32>(0.5) + (uv - vec2<f32>(0.5)) / scale + shift;
    let c = sample(g_mirror(suv));

    // Kecerahan lalu kontras, di ruang display.
    var d = to_display(c.rgb);
    d = d + vec3<f32>(clamp(params.brightness, -100.0, 100.0) / 100.0 * 0.5);
    let k = 1.0 + clamp(params.contrast, -100.0, 100.0) / 100.0;
    d = (d - vec3<f32>(0.5)) * k + vec3<f32>(0.5);
    var rgb = from_display(d);

    // Vignette: sudut digelapkan seperti lensa.
    let v = clamp(params.vignette, 0.0, 100.0) / 100.0;
    if (v > 0.0) {
        let dist = length((uv - vec2<f32>(0.5)) * vec2<f32>(2.0));
        let fall = smoothstep(1.4 - v * 0.9, 1.6 - v * 0.3, dist);
        rgb = rgb * pow(1.0 - fall * (0.4 + 0.6 * v), 2.4);
    }

    return vec4<f32>(rgb, c.a);
}
