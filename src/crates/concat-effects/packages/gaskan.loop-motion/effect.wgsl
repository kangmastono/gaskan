// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Gerakan Loop: gerakan berulang (loop) di dalam area mask.
//
// Mask dibentuk dari 6 bentuk (m0..m5): kind 0 = mati, 1 = elips
// tambah, 2 = kotak tambah, 3 = elips kurangi, 4 = kotak kurangi.
// Bentuk "tambah" digabung (union), lalu bentuk "kurangi" dipotong.
// Bila tidak ada bentuk tambah sama sekali, mask adalah seluruh layar
// (jadi bentuk kurangi saja berarti melubangi layar penuh). Tepi mask
// dilembutkan oleh feather. Di luar mask gambar tidak berubah.
//
// Waktu loop: satu putaran penuh 4 detik pada speed 100 (speed 200 =
// 2 detik, dst). Fase u berjalan 0..1 dalam satu putaran dan semua
// osilasi memakai kelipatan bulat dari cycles, jadi gerakan menyambung
// mulus di titik loop. Pengecualian: Mata Berkedip memakai waktunya
// sendiri (kedip tiap ~3 detik pada speed 100).
//
// direction 0 = arah bawaan tiap gerakan (angin ke kanan, hujan dan
// air terjun ke bawah, api/asap ke atas); nilai lain memutar arah itu
// searah jarum jam. Jangkar (anchor) adalah titik diam ayunan: makin
// jauh dari jangkar, makin besar gerakan.

struct Params {
    motion: f32,
    strength: f32,
    cycles: f32,
    speed: f32,
    direction: f32,
    feather: f32,
    anchor_x: f32,
    anchor_y: f32,
    m0_kind: f32, m0_x: f32, m0_y: f32, m0_w: f32, m0_h: f32,
    m1_kind: f32, m1_x: f32, m1_y: f32, m1_w: f32, m1_h: f32,
    m2_kind: f32, m2_x: f32, m2_y: f32, m2_w: f32, m2_h: f32,
    m3_kind: f32, m3_x: f32, m3_y: f32, m3_w: f32, m3_h: f32,
    m4_kind: f32, m4_x: f32, m4_y: f32, m4_w: f32, m4_h: f32,
    m5_kind: f32, m5_x: f32, m5_y: f32, m5_w: f32, m5_h: f32,
    lamp_count: f32,
    lamp0_x: f32, lamp0_y: f32,
    lamp1_x: f32, lamp1_y: f32,
    lamp2_x: f32, lamp2_y: f32,
    lamp3_x: f32, lamp3_y: f32,
    lamp4_x: f32, lamp4_y: f32,
    lamp5_x: f32, lamp5_y: f32,
    hold_count: f32,
    hold0_x: f32, hold0_y: f32,
    hold1_x: f32, hold1_y: f32,
    hold2_x: f32, hold2_y: f32,
    hold3_x: f32, hold3_y: f32,
    hold4_x: f32, hold4_y: f32,
    hold5_x: f32, hold5_y: f32,
    hold6_x: f32, hold6_y: f32,
    hold7_x: f32, hold7_y: f32,
    hold8_x: f32, hold8_y: f32,
    hold9_x: f32, hold9_y: f32,
    hold10_x: f32, hold10_y: f32,
    hold11_x: f32, hold11_y: f32,
}

const G_TAU: f32 = 6.28318531;

/// uv dicerminkan kembali ke 0..1 supaya distorsi di tepi tidak
/// menunjukkan border kosong.
fn g_mirror(u: vec2<f32>) -> vec2<f32> {
    let t = abs(u);
    let f = t - 2.0 * floor(t * 0.5);
    return select(f, 2.0 - f, f > vec2<f32>(1.0));
}

/// Noise halus -1..1 (value noise) untuk api/asap/kabut.
fn g_noise(p: vec2<f32>, seed: f32) -> f32 {
    let cell = floor(p);
    let f = p - cell;
    let e = f * f * (vec2<f32>(3.0) - 2.0 * f);
    let a = hash(cell, seed);
    let b = hash(cell + vec2<f32>(1.0, 0.0), seed);
    let c = hash(cell + vec2<f32>(0.0, 1.0), seed);
    let d = hash(cell + vec2<f32>(1.0, 1.0), seed);
    return mix(mix(a, b, e.x), mix(c, d, e.x), e.y) * 2.0 - 1.0;
}

fn g_fbm(p: vec2<f32>, seed: f32) -> f32 {
    return g_noise(p, seed) * 0.55
        + g_noise(p * 2.13 + vec2<f32>(5.2, 1.3), seed + 1.0) * 0.30
        + g_noise(p * 4.41 + vec2<f32>(9.7, 6.1), seed + 2.0) * 0.15;
}

/// Lapisan lembut 0..1 dari gelombang sinus: periodik terhadap fase,
/// jadi asap/awan/kabut menyambung mulus di titik loop.
fn g_cloud(p: vec2<f32>, phase: f32, scale: f32) -> f32 {
    var v = 0.0;
    v += sin(p.x * scale * 1.7 + p.y * scale * 0.9 + phase);
    v += sin(p.x * scale * -1.1 + p.y * scale * 2.3 - phase * 2.0 + 1.7);
    v += sin(p.x * scale * 3.1 + p.y * scale * -2.7 + phase * 3.0 + 4.1) * 0.6;
    v += sin(p.x * scale * 5.3 + p.y * scale * 4.9 - phase * 2.0 + 2.3) * 0.35;
    return clamp(0.5 + v * 0.22, 0.0, 1.0);
}

/// Coverage satu bentuk mask di uv. kind 1/3 elips, 2/4 kotak;
/// x/y pusat dan w/h ukuran, semua persen layar. feather persen.
fn g_shape(kind: f32, x: f32, y: f32, w: f32, h: f32,
           uv: vec2<f32>, aspect: f32, feather: f32) -> f32 {
    let centre = vec2<f32>(x, y) / 100.0;
    let half = max(vec2<f32>(w, h) / 200.0, vec2<f32>(0.0005));
    let soft = 0.002 + clamp(feather, 0.0, 100.0) / 100.0 * 0.15;
    var d = 0.0;
    if (kind == 1.0 || kind == 3.0) {
        // Elips: jarak bertanda pendekatan dalam satuan tinggi layar.
        let q = (uv - centre) / half;
        d = (length(q) - 1.0) * min(half.x * aspect, half.y);
    } else {
        // Kotak: SDF kotak biasa.
        let q = abs(uv - centre) - half;
        let qa = q * vec2<f32>(aspect, 1.0);
        d = length(max(qa, vec2<f32>(0.0))) + min(max(qa.x, qa.y), 0.0);
    }
    return 1.0 - smoothstep(-soft, soft, d);
}

/// Posisi lampu ke-i dalam uv.
fn g_lamp(i: i32) -> vec2<f32> {
    if (i == 0) { return vec2<f32>(params.lamp0_x, params.lamp0_y) / 100.0; }
    if (i == 1) { return vec2<f32>(params.lamp1_x, params.lamp1_y) / 100.0; }
    if (i == 2) { return vec2<f32>(params.lamp2_x, params.lamp2_y) / 100.0; }
    if (i == 3) { return vec2<f32>(params.lamp3_x, params.lamp3_y) / 100.0; }
    if (i == 4) { return vec2<f32>(params.lamp4_x, params.lamp4_y) / 100.0; }
    return vec2<f32>(params.lamp5_x, params.lamp5_y) / 100.0;
}

/// Garis hujan: kisi kolom sepanjang arah jatuh `dirv`, tiap kolom
/// satu garis pendek yang jatuh `fall` tinggi layar per putaran.
fn g_rain(p: vec2<f32>, dirv: vec2<f32>, u: f32, fall: f32) -> f32 {
    let perp = vec2<f32>(-dirv.y, dirv.x);
    let along = dot(p, dirv);
    let across = dot(p, perp) * 36.0;
    let cell = floor(across);
    let r1 = hash(vec2<f32>(cell, 7.0), 3.0);
    let r2 = hash(vec2<f32>(cell, 11.0), 5.0);
    let fx = (fract(across) - 0.5 - (r1 - 0.5) * 0.45) / 36.0;
    let head = fract(r2 * 9.0 + u * fall);
    let rel = fract(along - head + 0.5) - 0.5;
    let line = 1.0 - smoothstep(0.0012, 0.0035, abs(fx));
    let tail = smoothstep(-0.075, -0.008, rel) * (1.0 - smoothstep(-0.008, 0.004, rel));
    return line * tail * (0.45 + 0.55 * r1);
}

/// Titik salju jatuh melayang di dalam mask (satu lapisan partikel).
fn g_snow(p: vec2<f32>, aspect: f32, u: f32, cyc: f32) -> f32 {
    var total = 0.0;
    for (var k: i32 = 0; k < 70; k++) {
        let kf = f32(k);
        let r1 = hash(vec2<f32>(kf, 1.0), 21.0);
        let r2 = hash(vec2<f32>(kf, 2.0), 23.0);
        let r3 = hash(vec2<f32>(kf, 3.0), 27.0);
        let fall = 1.0 + floor(r3 * 2.0);
        let x = fract(r1 + sin(G_TAU * (cyc * u) + r3 * G_TAU) * 0.012) * aspect;
        let y = fract(r2 + u * fall);
        let radius = 0.0035 + r3 * 0.006;
        let d = length(p - vec2<f32>(x, y));
        total += (1.0 - smoothstep(radius * 0.4, radius, d)) * (0.35 + 0.65 * r1);
    }
    return clamp(total, 0.0, 1.0);
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let base = sample(uv);
    let aspect = frame.size.x / max(frame.size.y, 1.0);
    let p = vec2<f32>(uv.x * aspect, uv.y);

    // ── Mask ──────────────────────────────────────────────────────
    let feather = params.feather;
    let s0 = g_shape(params.m0_kind, params.m0_x, params.m0_y, params.m0_w, params.m0_h, uv, aspect, feather);
    let s1 = g_shape(params.m1_kind, params.m1_x, params.m1_y, params.m1_w, params.m1_h, uv, aspect, feather);
    let s2 = g_shape(params.m2_kind, params.m2_x, params.m2_y, params.m2_w, params.m2_h, uv, aspect, feather);
    let s3 = g_shape(params.m3_kind, params.m3_x, params.m3_y, params.m3_w, params.m3_h, uv, aspect, feather);
    let s4 = g_shape(params.m4_kind, params.m4_x, params.m4_y, params.m4_w, params.m4_h, uv, aspect, feather);
    let s5 = g_shape(params.m5_kind, params.m5_x, params.m5_y, params.m5_w, params.m5_h, uv, aspect, feather);
    var cov = 0.0;
    var has_add = false;
    if (params.m0_kind == 1.0 || params.m0_kind == 2.0) { cov = max(cov, s0); has_add = true; }
    if (params.m1_kind == 1.0 || params.m1_kind == 2.0) { cov = max(cov, s1); has_add = true; }
    if (params.m2_kind == 1.0 || params.m2_kind == 2.0) { cov = max(cov, s2); has_add = true; }
    if (params.m3_kind == 1.0 || params.m3_kind == 2.0) { cov = max(cov, s3); has_add = true; }
    if (params.m4_kind == 1.0 || params.m4_kind == 2.0) { cov = max(cov, s4); has_add = true; }
    if (params.m5_kind == 1.0 || params.m5_kind == 2.0) { cov = max(cov, s5); has_add = true; }
    if (!has_add) { cov = 1.0; }
    if (params.m0_kind == 3.0 || params.m0_kind == 4.0) { cov = cov * (1.0 - s0); }
    if (params.m1_kind == 3.0 || params.m1_kind == 4.0) { cov = cov * (1.0 - s1); }
    if (params.m2_kind == 3.0 || params.m2_kind == 4.0) { cov = cov * (1.0 - s2); }
    if (params.m3_kind == 3.0 || params.m3_kind == 4.0) { cov = cov * (1.0 - s3); }
    if (params.m4_kind == 3.0 || params.m4_kind == 4.0) { cov = cov * (1.0 - s4); }
    if (params.m5_kind == 3.0 || params.m5_kind == 4.0) { cov = cov * (1.0 - s5); }
    cov = clamp(cov, 0.0, 1.0);
    if (cov <= 0.001) {
        return base;
    }

    // Pusat mask (rata-rata bentuk tambah) untuk Denyut/Kedip/Cahaya.
    var centre = vec2<f32>(0.5, 0.5);
    var centre_sum = vec2<f32>(0.0);
    var centre_n = 0.0;
    if (params.m0_kind == 1.0 || params.m0_kind == 2.0) { centre_sum += vec2<f32>(params.m0_x, params.m0_y) / 100.0; centre_n += 1.0; }
    if (params.m1_kind == 1.0 || params.m1_kind == 2.0) { centre_sum += vec2<f32>(params.m1_x, params.m1_y) / 100.0; centre_n += 1.0; }
    if (params.m2_kind == 1.0 || params.m2_kind == 2.0) { centre_sum += vec2<f32>(params.m2_x, params.m2_y) / 100.0; centre_n += 1.0; }
    if (params.m3_kind == 1.0 || params.m3_kind == 2.0) { centre_sum += vec2<f32>(params.m3_x, params.m3_y) / 100.0; centre_n += 1.0; }
    if (params.m4_kind == 1.0 || params.m4_kind == 2.0) { centre_sum += vec2<f32>(params.m4_x, params.m4_y) / 100.0; centre_n += 1.0; }
    if (params.m5_kind == 1.0 || params.m5_kind == 2.0) { centre_sum += vec2<f32>(params.m5_x, params.m5_y) / 100.0; centre_n += 1.0; }
    if (centre_n > 0.0) { centre = centre_sum / centre_n; }

    // ── Waktu & arah ──────────────────────────────────────────────
    let motion = i32(round(clamp(params.motion, 0.0, 16.0)));
    let str = clamp(params.strength, 0.0, 100.0) / 100.0;
    let cyc = max(round(clamp(params.cycles, 1.0, 12.0)), 1.0);
    let sp = clamp(params.speed, 0.0, 300.0) / 100.0;
    let t = max(frame.clip_time, 0.0);
    let u = fract(t * sp / 4.0);
    let ang = clamp(params.direction, 0.0, 360.0) * G_TAU / 360.0;
    let ca = cos(ang);
    let sa = sin(ang);
    // Arah bawaan tiap gerakan, diputar oleh direction.
    var natural = vec2<f32>(1.0, 0.0);
    if (motion == 3 || motion == 4) { natural = vec2<f32>(0.0, -1.0); }
    if (motion == 6 || motion == 7 || motion == 8) { natural = vec2<f32>(0.0, 1.0); }
    let dirv = vec2<f32>(natural.x * ca - natural.y * sa,
                         natural.x * sa + natural.y * ca);
    let perp = vec2<f32>(-dirv.y, dirv.x);

    let anchor = vec2<f32>(clamp(params.anchor_x, 0.0, 100.0) / 100.0 * aspect,
                           clamp(params.anchor_y, 0.0, 100.0) / 100.0);
    let rel = p - anchor;
    let dist_anchor = length(rel);
    let grow = clamp(dist_anchor * 1.4, 0.0, 1.0);
    let phase = G_TAU * cyc * u;

    var offset = vec2<f32>(0.0);
    var suv = uv;
    var overlay = vec3<f32>(0.0);
    var overlay_a = 0.0;
    var glow_add = vec3<f32>(0.0);

    if (motion == 0) {
        // Daun: ayun menjauhi jangkar + getar halus.
        let osc = sin(phase - dist_anchor * 2.5);
        let tremble = sin(phase * 3.0 + p.x * 13.0 + p.y * 11.0);
        offset = dirv * osc * 0.020 * str * grow
            + perp * tremble * 0.004 * str * grow;
    } else if (motion == 1) {
        // Ayun tertiup angin: ayunan lebih lebar, ujung tertinggal.
        let osc = sin(phase - dist_anchor * 1.8);
        offset = dirv * osc * 0.038 * str * grow
            + perp * sin(phase - dist_anchor * 3.0 + 1.2) * 0.010 * str * grow;
    } else if (motion == 12) {
        // Rambut: gelombang berjalan sepanjang helaian dari jangkar.
        let wave = sin(phase - dist_anchor * 7.0);
        offset = dirv * wave * 0.026 * str * grow
            + perp * sin(phase * 2.0 - dist_anchor * 11.0) * 0.006 * str * grow;
    } else if (motion == 13) {
        // Baju: lebih lambat dan lebar dari ayun biasa.
        let slow = max(round(cyc * 0.5), 1.0);
        let wave = sin(G_TAU * slow * u - dist_anchor * 3.0);
        offset = dirv * wave * 0.042 * str * grow
            + perp * sin(G_TAU * slow * u - dist_anchor * 5.0 + 0.8) * 0.012 * str * grow;
    } else if (motion == 2) {
        // Air: riak mengalir searah direction.
        let w1 = sin(G_TAU * (cyc * 1.5 * dot(p, dirv) - cyc * u));
        let w2 = cos(G_TAU * (cyc * 1.1 * dot(p, perp) + cyc * u) + 1.3);
        offset = dirv * w1 * 0.008 * str + perp * w2 * 0.006 * str;
        glow_add = from_display(vec3<f32>(0.75, 0.88, 1.0)) * max(w1, 0.0) * 0.05 * str;
    } else if (motion == 6) {
        // Air terjun: aliran turun cepat bergelombang + buih tipis.
        let streak = sin(G_TAU * (cyc * 2.0 * dot(p, perp)) + g_fbm(p * 3.0, 31.0) * 2.0);
        let rush = sin(G_TAU * (cyc * 3.0 * dot(p, dirv) - cyc * 4.0 * u));
        offset = perp * streak * 0.010 * str + dirv * rush * 0.012 * str;
        let foam = g_cloud(p, -phase * 4.0, 6.0);
        overlay = from_display(vec3<f32>(0.92, 0.97, 1.0));
        overlay_a = smoothstep(0.62, 0.92, foam) * 0.28 * str;
    } else if (motion == 3) {
        // Api: distorsi naik bergoyang + kilau hangat.
        let rise = clamp(dist_anchor, 0.0, 1.0);
        let drift = vec2<f32>(sin(phase), cos(phase)) * 0.35;
        let n = g_fbm(p * (2.0 + cyc * 0.5) + drift, 41.0);
        let sway = sin(phase * 2.0 - dot(p, dirv) * 6.0 + n * 3.0);
        offset = perp * sway * 0.022 * str * rise
            + dirv * n * 0.010 * str * rise;
        let flame = g_cloud(p, -phase * 2.0, 3.5);
        glow_add = from_display(vec3<f32>(1.0, 0.45, 0.10))
            * smoothstep(0.45, 0.95, flame) * 0.35 * str;
    } else if (motion == 4 || motion == 5 || motion == 9) {
        // Asap / Awan / Kabut: distorsi lambat + lapisan lembut.
        let drift = vec2<f32>(sin(phase), cos(phase)) * 0.25;
        let n = g_fbm(p * 2.2 + drift, 51.0);
        offset = perp * n * 0.012 * str + dirv * g_fbm(p * 1.7 - drift, 53.0) * 0.008 * str;
        var scale = 2.6;
        var lo = 0.42;
        var alpha = 0.50;
        var tint = vec3<f32>(0.62, 0.62, 0.64);
        if (motion == 5) {
            scale = 2.0; lo = 0.48; alpha = 0.58; tint = vec3<f32>(1.0, 1.0, 1.0);
        } else if (motion == 9) {
            scale = 1.4; lo = 0.30; alpha = 0.38; tint = vec3<f32>(0.92, 0.95, 1.0);
        }
        let layer = g_cloud(p, phase, scale);
        overlay = from_display(tint);
        overlay_a = smoothstep(lo, 0.95, layer) * alpha * str;
    } else if (motion == 7) {
        // Hujan di dalam mask.
        overlay = from_display(vec3<f32>(0.82, 0.90, 1.0));
        overlay_a = g_rain(p, dirv, u, cyc * 2.0) * 0.85 * str;
    } else if (motion == 8) {
        // Salju di dalam mask.
        overlay = from_display(vec3<f32>(1.0, 1.0, 1.0));
        overlay_a = g_snow(p, aspect, u, cyc) * 0.9 * str;
    } else if (motion == 10) {
        // Denyut: skala berdenyut dari tengah mask.
        let s = 1.0 + sin(phase) * 0.09 * str;
        suv = centre + (uv - centre) / s;
    } else if (motion == 11) {
        // Mata berkedip: kompresi vertikal singkat ke garis tengah
        // mask, kedip tiap ~3 detik pada speed 100.
        let ph = fract(t * sp / 3.0);
        let blink = smoothstep(0.0, 0.025, ph) * (1.0 - smoothstep(0.025, 0.085, ph));
        let squeeze = 1.0 - blink * 0.92 * str;
        suv = vec2<f32>(uv.x, centre.y + (uv.y - centre.y) / max(squeeze, 0.08));
    } else if (motion == 14) {
        // Cahaya: kilau berdenyut lembut dari tengah mask.
        let d = length(p - vec2<f32>(centre.x * aspect, centre.y));
        let pulse = 0.55 + 0.45 * sin(phase);
        glow_add = from_display(vec3<f32>(1.0, 0.92, 0.75))
            * exp(-d * d * 5.0) * pulse * 0.55 * str;
    } else if (motion == 15 || motion == 16) {
        // Lampu kedip / lampu bintang di titik lampu. Tanpa lampu
        // yang diatur, satu lampu di tengah mask.
        let count = i32(round(clamp(params.lamp_count, 0.0, 6.0)));
        let total = max(count, 1);
        var light = vec3<f32>(0.0);
        for (var i: i32 = 0; i < 6; i++) {
            if (i < total) {
                var pos = centre;
                if (count > 0) { pos = g_lamp(i); }
                let dvec = p - vec2<f32>(pos.x * aspect, pos.y);
                let d = length(dvec);
                let tw = 0.5 + 0.5 * sin(phase + f32(i) * 2.094);
                var lamp = exp(-d * d * 900.0) * 1.2 + exp(-d * 14.0) * 0.35;
                if (motion == 15) {
                    // Menyala-mati bergantian antar lampu.
                    let on = smoothstep(0.35, 0.65, tw);
                    lamp = lamp * (0.08 + 0.92 * on);
                } else {
                    // Sinar bintang 4 arah yang berkelip.
                    let len = 0.16 * (0.6 + 0.4 * tw);
                    let ray_x = pow(max(1.0 - abs(dvec.x) / len, 0.0), 2.0)
                        * exp(-abs(dvec.y) * 160.0);
                    let ray_y = pow(max(1.0 - abs(dvec.y) / len, 0.0), 2.0)
                        * exp(-abs(dvec.x) * 160.0);
                    lamp = lamp * (0.35 + 0.65 * tw) + (ray_x + ray_y) * tw * 0.9;
                }
                light += from_display(vec3<f32>(1.0, 0.82, 0.45)) * lamp;
            }
        }
        glow_add = light * str;
    }

    if (motion != 10 && motion != 11) {
        suv = uv + offset / vec2<f32>(aspect, 1.0);
    }
    var treated = sample(g_mirror(suv));
    treated = vec4<f32>(mix(treated.rgb, overlay, clamp(overlay_a, 0.0, 1.0)) + glow_add,
                        base.a);
    // Titik tahan (oranye): gerakan diredam sampai nol tepat di
    // titiknya, jadi bidang itu terkunci diam sementara sisanya
    // bergerak. Tiap klik Jangkar menambah satu, sampai 12.
    var hold = 1.0;
    if (params.hold_count >= 1.0) {
        let d0 = length((uv - vec2<f32>(params.hold0_x, params.hold0_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d0));
    }
    if (params.hold_count >= 2.0) {
        let d1 = length((uv - vec2<f32>(params.hold1_x, params.hold1_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d1));
    }
    if (params.hold_count >= 3.0) {
        let d2 = length((uv - vec2<f32>(params.hold2_x, params.hold2_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d2));
    }
    if (params.hold_count >= 4.0) {
        let d3 = length((uv - vec2<f32>(params.hold3_x, params.hold3_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d3));
    }
    if (params.hold_count >= 5.0) {
        let d4 = length((uv - vec2<f32>(params.hold4_x, params.hold4_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d4));
    }
    if (params.hold_count >= 6.0) {
        let d5 = length((uv - vec2<f32>(params.hold5_x, params.hold5_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d5));
    }
    if (params.hold_count >= 7.0) {
        let d6 = length((uv - vec2<f32>(params.hold6_x, params.hold6_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d6));
    }
    if (params.hold_count >= 8.0) {
        let d7 = length((uv - vec2<f32>(params.hold7_x, params.hold7_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d7));
    }
    if (params.hold_count >= 9.0) {
        let d8 = length((uv - vec2<f32>(params.hold8_x, params.hold8_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d8));
    }
    if (params.hold_count >= 10.0) {
        let d9 = length((uv - vec2<f32>(params.hold9_x, params.hold9_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d9));
    }
    if (params.hold_count >= 11.0) {
        let d10 = length((uv - vec2<f32>(params.hold10_x, params.hold10_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d10));
    }
    if (params.hold_count >= 12.0) {
        let d11 = length((uv - vec2<f32>(params.hold11_x, params.hold11_y) / 100.0) * vec2<f32>(aspect, 1.0));
        hold = min(hold, smoothstep(0.0, 0.18, d11));
    }
    return mix(base, treated, cov * hold);
}
