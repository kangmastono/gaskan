// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

// Gerakan Loop: gerakan berulang (loop) di dalam area mask.
//
// Mask dibentuk dari 24 bentuk (m0..m23): kind 0 = mati, 1 = elips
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
    m6_kind: f32, m6_x: f32, m6_y: f32, m6_w: f32, m6_h: f32,
    m7_kind: f32, m7_x: f32, m7_y: f32, m7_w: f32, m7_h: f32,
    m8_kind: f32, m8_x: f32, m8_y: f32, m8_w: f32, m8_h: f32,
    m9_kind: f32, m9_x: f32, m9_y: f32, m9_w: f32, m9_h: f32,
    m10_kind: f32, m10_x: f32, m10_y: f32, m10_w: f32, m10_h: f32,
    m11_kind: f32, m11_x: f32, m11_y: f32, m11_w: f32, m11_h: f32,
    m12_kind: f32, m12_x: f32, m12_y: f32, m12_w: f32, m12_h: f32,
    m13_kind: f32, m13_x: f32, m13_y: f32, m13_w: f32, m13_h: f32,
    m14_kind: f32, m14_x: f32, m14_y: f32, m14_w: f32, m14_h: f32,
    m15_kind: f32, m15_x: f32, m15_y: f32, m15_w: f32, m15_h: f32,
    m16_kind: f32, m16_x: f32, m16_y: f32, m16_w: f32, m16_h: f32,
    m17_kind: f32, m17_x: f32, m17_y: f32, m17_w: f32, m17_h: f32,
    m18_kind: f32, m18_x: f32, m18_y: f32, m18_w: f32, m18_h: f32,
    m19_kind: f32, m19_x: f32, m19_y: f32, m19_w: f32, m19_h: f32,
    m20_kind: f32, m20_x: f32, m20_y: f32, m20_w: f32, m20_h: f32,
    m21_kind: f32, m21_x: f32, m21_y: f32, m21_w: f32, m21_h: f32,
    m22_kind: f32, m22_x: f32, m22_y: f32, m22_w: f32, m22_h: f32,
    m23_kind: f32, m23_x: f32, m23_y: f32, m23_w: f32, m23_h: f32,
    lamp_count: f32,
    lamp0_x: f32, lamp0_y: f32,
    lamp1_x: f32, lamp1_y: f32,
    lamp2_x: f32, lamp2_y: f32,
    lamp3_x: f32, lamp3_y: f32,
    lamp4_x: f32, lamp4_y: f32,
    lamp5_x: f32, lamp5_y: f32,
    lamp6_x: f32, lamp6_y: f32,
    lamp7_x: f32, lamp7_y: f32,
    lamp8_x: f32, lamp8_y: f32,
    lamp9_x: f32, lamp9_y: f32,
    lamp10_x: f32, lamp10_y: f32,
    lamp11_x: f32, lamp11_y: f32,
    lamp12_x: f32, lamp12_y: f32,
    lamp13_x: f32, lamp13_y: f32,
    lamp14_x: f32, lamp14_y: f32,
    lamp15_x: f32, lamp15_y: f32,
    lamp16_x: f32, lamp16_y: f32,
    lamp17_x: f32, lamp17_y: f32,
    lamp18_x: f32, lamp18_y: f32,
    lamp19_x: f32, lamp19_y: f32,
    lamp20_x: f32, lamp20_y: f32,
    lamp21_x: f32, lamp21_y: f32,
    lamp22_x: f32, lamp22_y: f32,
    lamp23_x: f32, lamp23_y: f32,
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
    if (kind < 0.5) { return 0.0; }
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
    if (i == 5) { return vec2<f32>(params.lamp5_x, params.lamp5_y) / 100.0; }
    if (i == 6) { return vec2<f32>(params.lamp6_x, params.lamp6_y) / 100.0; }
    if (i == 7) { return vec2<f32>(params.lamp7_x, params.lamp7_y) / 100.0; }
    if (i == 8) { return vec2<f32>(params.lamp8_x, params.lamp8_y) / 100.0; }
    if (i == 9) { return vec2<f32>(params.lamp9_x, params.lamp9_y) / 100.0; }
    if (i == 10) { return vec2<f32>(params.lamp10_x, params.lamp10_y) / 100.0; }
    if (i == 11) { return vec2<f32>(params.lamp11_x, params.lamp11_y) / 100.0; }
    if (i == 12) { return vec2<f32>(params.lamp12_x, params.lamp12_y) / 100.0; }
    if (i == 13) { return vec2<f32>(params.lamp13_x, params.lamp13_y) / 100.0; }
    if (i == 14) { return vec2<f32>(params.lamp14_x, params.lamp14_y) / 100.0; }
    if (i == 15) { return vec2<f32>(params.lamp15_x, params.lamp15_y) / 100.0; }
    if (i == 16) { return vec2<f32>(params.lamp16_x, params.lamp16_y) / 100.0; }
    if (i == 17) { return vec2<f32>(params.lamp17_x, params.lamp17_y) / 100.0; }
    if (i == 18) { return vec2<f32>(params.lamp18_x, params.lamp18_y) / 100.0; }
    if (i == 19) { return vec2<f32>(params.lamp19_x, params.lamp19_y) / 100.0; }
    if (i == 20) { return vec2<f32>(params.lamp20_x, params.lamp20_y) / 100.0; }
    if (i == 21) { return vec2<f32>(params.lamp21_x, params.lamp21_y) / 100.0; }
    if (i == 22) { return vec2<f32>(params.lamp22_x, params.lamp22_y) / 100.0; }
    return vec2<f32>(params.lamp23_x, params.lamp23_y) / 100.0;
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

/// Gabungkan satu bentuk ke mask: tambah atau kurangi.
fn g_apply(cov: f32, kind: f32, s: f32) -> f32 {
    if (kind == 1.0 || kind == 2.0) { return max(cov, s); }
    if (kind == 3.0 || kind == 4.0) { return cov * (1.0 - s); }
    return cov;
}

/// 0 tepat di sekitar titik jangkar (terkunci), 1 jauh darinya.
fn g_lock(x: f32, y: f32, index: f32, uv: vec2<f32>, aspect: f32) -> f32 {
    if (params.hold_count <= index) { return 1.0; }
    let d = length((uv - vec2<f32>(x, y) / 100.0) * vec2<f32>(aspect, 1.0));
    return smoothstep(0.06, 0.12, d);
}

/// Bentuk tambah yang paling dekat dengan uv: (x, y, w, h) dalam 0..1.
fn g_near(best: vec4<f32>, kind: f32, x: f32, y: f32, w: f32, h: f32,
          uv: vec2<f32>) -> vec4<f32> {
    if (kind != 1.0 && kind != 2.0) { return best; }
    let c = vec4<f32>(x, y, w, h) / 100.0;
    if (best.z <= 0.0) { return c; }
    let now = length((uv - c.xy) / max(c.zw, vec2<f32>(0.001)));
    let was = length((uv - best.xy) / max(best.zw, vec2<f32>(0.001)));
    if (now < was) { return c; }
    return best;
}

fn effect(uv: vec2<f32>) -> vec4<f32> {
    let base = sample(uv);
    let aspect = frame.size.x / max(frame.size.y, 1.0);
    let p = vec2<f32>(uv.x * aspect, uv.y);

    // ── Mask ──────────────────────────────────────────────────────
    let feather = params.feather;
    // Bentuk diproses berurutan, jadi kuas setelah penghapus
    // mengisi lagi area yang sudah dihapus.
    var has_add = false;
    has_add = has_add || params.m0_kind == 1.0 || params.m0_kind == 2.0;
    has_add = has_add || params.m1_kind == 1.0 || params.m1_kind == 2.0;
    has_add = has_add || params.m2_kind == 1.0 || params.m2_kind == 2.0;
    has_add = has_add || params.m3_kind == 1.0 || params.m3_kind == 2.0;
    has_add = has_add || params.m4_kind == 1.0 || params.m4_kind == 2.0;
    has_add = has_add || params.m5_kind == 1.0 || params.m5_kind == 2.0;
    has_add = has_add || params.m6_kind == 1.0 || params.m6_kind == 2.0;
    has_add = has_add || params.m7_kind == 1.0 || params.m7_kind == 2.0;
    has_add = has_add || params.m8_kind == 1.0 || params.m8_kind == 2.0;
    has_add = has_add || params.m9_kind == 1.0 || params.m9_kind == 2.0;
    has_add = has_add || params.m10_kind == 1.0 || params.m10_kind == 2.0;
    has_add = has_add || params.m11_kind == 1.0 || params.m11_kind == 2.0;
    has_add = has_add || params.m12_kind == 1.0 || params.m12_kind == 2.0;
    has_add = has_add || params.m13_kind == 1.0 || params.m13_kind == 2.0;
    has_add = has_add || params.m14_kind == 1.0 || params.m14_kind == 2.0;
    has_add = has_add || params.m15_kind == 1.0 || params.m15_kind == 2.0;
    has_add = has_add || params.m16_kind == 1.0 || params.m16_kind == 2.0;
    has_add = has_add || params.m17_kind == 1.0 || params.m17_kind == 2.0;
    has_add = has_add || params.m18_kind == 1.0 || params.m18_kind == 2.0;
    has_add = has_add || params.m19_kind == 1.0 || params.m19_kind == 2.0;
    has_add = has_add || params.m20_kind == 1.0 || params.m20_kind == 2.0;
    has_add = has_add || params.m21_kind == 1.0 || params.m21_kind == 2.0;
    has_add = has_add || params.m22_kind == 1.0 || params.m22_kind == 2.0;
    has_add = has_add || params.m23_kind == 1.0 || params.m23_kind == 2.0;
    var cov = select(1.0, 0.0, has_add);
    cov = g_apply(cov, params.m0_kind, g_shape(params.m0_kind, params.m0_x, params.m0_y, params.m0_w, params.m0_h, uv, aspect, feather));
    cov = g_apply(cov, params.m1_kind, g_shape(params.m1_kind, params.m1_x, params.m1_y, params.m1_w, params.m1_h, uv, aspect, feather));
    cov = g_apply(cov, params.m2_kind, g_shape(params.m2_kind, params.m2_x, params.m2_y, params.m2_w, params.m2_h, uv, aspect, feather));
    cov = g_apply(cov, params.m3_kind, g_shape(params.m3_kind, params.m3_x, params.m3_y, params.m3_w, params.m3_h, uv, aspect, feather));
    cov = g_apply(cov, params.m4_kind, g_shape(params.m4_kind, params.m4_x, params.m4_y, params.m4_w, params.m4_h, uv, aspect, feather));
    cov = g_apply(cov, params.m5_kind, g_shape(params.m5_kind, params.m5_x, params.m5_y, params.m5_w, params.m5_h, uv, aspect, feather));
    cov = g_apply(cov, params.m6_kind, g_shape(params.m6_kind, params.m6_x, params.m6_y, params.m6_w, params.m6_h, uv, aspect, feather));
    cov = g_apply(cov, params.m7_kind, g_shape(params.m7_kind, params.m7_x, params.m7_y, params.m7_w, params.m7_h, uv, aspect, feather));
    cov = g_apply(cov, params.m8_kind, g_shape(params.m8_kind, params.m8_x, params.m8_y, params.m8_w, params.m8_h, uv, aspect, feather));
    cov = g_apply(cov, params.m9_kind, g_shape(params.m9_kind, params.m9_x, params.m9_y, params.m9_w, params.m9_h, uv, aspect, feather));
    cov = g_apply(cov, params.m10_kind, g_shape(params.m10_kind, params.m10_x, params.m10_y, params.m10_w, params.m10_h, uv, aspect, feather));
    cov = g_apply(cov, params.m11_kind, g_shape(params.m11_kind, params.m11_x, params.m11_y, params.m11_w, params.m11_h, uv, aspect, feather));
    cov = g_apply(cov, params.m12_kind, g_shape(params.m12_kind, params.m12_x, params.m12_y, params.m12_w, params.m12_h, uv, aspect, feather));
    cov = g_apply(cov, params.m13_kind, g_shape(params.m13_kind, params.m13_x, params.m13_y, params.m13_w, params.m13_h, uv, aspect, feather));
    cov = g_apply(cov, params.m14_kind, g_shape(params.m14_kind, params.m14_x, params.m14_y, params.m14_w, params.m14_h, uv, aspect, feather));
    cov = g_apply(cov, params.m15_kind, g_shape(params.m15_kind, params.m15_x, params.m15_y, params.m15_w, params.m15_h, uv, aspect, feather));
    cov = g_apply(cov, params.m16_kind, g_shape(params.m16_kind, params.m16_x, params.m16_y, params.m16_w, params.m16_h, uv, aspect, feather));
    cov = g_apply(cov, params.m17_kind, g_shape(params.m17_kind, params.m17_x, params.m17_y, params.m17_w, params.m17_h, uv, aspect, feather));
    cov = g_apply(cov, params.m18_kind, g_shape(params.m18_kind, params.m18_x, params.m18_y, params.m18_w, params.m18_h, uv, aspect, feather));
    cov = g_apply(cov, params.m19_kind, g_shape(params.m19_kind, params.m19_x, params.m19_y, params.m19_w, params.m19_h, uv, aspect, feather));
    cov = g_apply(cov, params.m20_kind, g_shape(params.m20_kind, params.m20_x, params.m20_y, params.m20_w, params.m20_h, uv, aspect, feather));
    cov = g_apply(cov, params.m21_kind, g_shape(params.m21_kind, params.m21_x, params.m21_y, params.m21_w, params.m21_h, uv, aspect, feather));
    cov = g_apply(cov, params.m22_kind, g_shape(params.m22_kind, params.m22_x, params.m22_y, params.m22_w, params.m22_h, uv, aspect, feather));
    cov = g_apply(cov, params.m23_kind, g_shape(params.m23_kind, params.m23_x, params.m23_y, params.m23_w, params.m23_h, uv, aspect, feather));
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
    if (params.m6_kind == 1.0 || params.m6_kind == 2.0) { centre_sum += vec2<f32>(params.m6_x, params.m6_y) / 100.0; centre_n += 1.0; }
    if (params.m7_kind == 1.0 || params.m7_kind == 2.0) { centre_sum += vec2<f32>(params.m7_x, params.m7_y) / 100.0; centre_n += 1.0; }
    if (params.m8_kind == 1.0 || params.m8_kind == 2.0) { centre_sum += vec2<f32>(params.m8_x, params.m8_y) / 100.0; centre_n += 1.0; }
    if (params.m9_kind == 1.0 || params.m9_kind == 2.0) { centre_sum += vec2<f32>(params.m9_x, params.m9_y) / 100.0; centre_n += 1.0; }
    if (params.m10_kind == 1.0 || params.m10_kind == 2.0) { centre_sum += vec2<f32>(params.m10_x, params.m10_y) / 100.0; centre_n += 1.0; }
    if (params.m11_kind == 1.0 || params.m11_kind == 2.0) { centre_sum += vec2<f32>(params.m11_x, params.m11_y) / 100.0; centre_n += 1.0; }
    if (params.m12_kind == 1.0 || params.m12_kind == 2.0) { centre_sum += vec2<f32>(params.m12_x, params.m12_y) / 100.0; centre_n += 1.0; }
    if (params.m13_kind == 1.0 || params.m13_kind == 2.0) { centre_sum += vec2<f32>(params.m13_x, params.m13_y) / 100.0; centre_n += 1.0; }
    if (params.m14_kind == 1.0 || params.m14_kind == 2.0) { centre_sum += vec2<f32>(params.m14_x, params.m14_y) / 100.0; centre_n += 1.0; }
    if (params.m15_kind == 1.0 || params.m15_kind == 2.0) { centre_sum += vec2<f32>(params.m15_x, params.m15_y) / 100.0; centre_n += 1.0; }
    if (params.m16_kind == 1.0 || params.m16_kind == 2.0) { centre_sum += vec2<f32>(params.m16_x, params.m16_y) / 100.0; centre_n += 1.0; }
    if (params.m17_kind == 1.0 || params.m17_kind == 2.0) { centre_sum += vec2<f32>(params.m17_x, params.m17_y) / 100.0; centre_n += 1.0; }
    if (params.m18_kind == 1.0 || params.m18_kind == 2.0) { centre_sum += vec2<f32>(params.m18_x, params.m18_y) / 100.0; centre_n += 1.0; }
    if (params.m19_kind == 1.0 || params.m19_kind == 2.0) { centre_sum += vec2<f32>(params.m19_x, params.m19_y) / 100.0; centre_n += 1.0; }
    if (params.m20_kind == 1.0 || params.m20_kind == 2.0) { centre_sum += vec2<f32>(params.m20_x, params.m20_y) / 100.0; centre_n += 1.0; }
    if (params.m21_kind == 1.0 || params.m21_kind == 2.0) { centre_sum += vec2<f32>(params.m21_x, params.m21_y) / 100.0; centre_n += 1.0; }
    if (params.m22_kind == 1.0 || params.m22_kind == 2.0) { centre_sum += vec2<f32>(params.m22_x, params.m22_y) / 100.0; centre_n += 1.0; }
    if (params.m23_kind == 1.0 || params.m23_kind == 2.0) { centre_sum += vec2<f32>(params.m23_x, params.m23_y) / 100.0; centre_n += 1.0; }
    if (centre_n > 0.0) { centre = centre_sum / centre_n; }

    // ── Waktu & arah ──────────────────────────────────────────────
    var motion = i32(round(clamp(params.motion, 0.0, 18.0)));
    // Diam (17): gambar tidak bergerak; titik lampu, bila ada, berkedip.
    if (motion == 17 && params.lamp_count > 0.0) { motion = 15; }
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
    var flowing = false;
    var flow_a = vec2<f32>(0.0);
    var flow_b = vec2<f32>(0.0);
    var flow_w = 0.0;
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
        // Air terjun: gambar di dalam mask benar-benar mengalir searah
        // dirv. Dua salinan bergantian (flow map) supaya tidak patah di
        // titik loop, dengan garis buih yang ikut turun.
        let across = dot(p, perp);
        let along = dot(p, dirv);
        let turns = cyc * 2.0;
        let column = g_noise(vec2<f32>(across * 45.0, 0.5), 31.0);
        let f1 = fract(u * turns + column * 0.35);
        let f2 = fract(f1 + 0.5);
        flow_w = abs(1.0 - 2.0 * f1);
        let reach = (0.02 + 0.10 * str) * min(str * 10.0, 1.0);
        let step = dirv / vec2<f32>(aspect, 1.0) * reach;
        flow_a = -step * f1;
        flow_b = -step * f2;
        flowing = true;
        let lane = g_noise(vec2<f32>(across * 90.0, 2.5), 37.0);
        let fall = sin(G_TAU * (along * 5.0 - turns * u) + lane * 6.0);
        overlay = from_display(vec3<f32>(0.92, 0.97, 1.0));
        overlay_a = smoothstep(0.35, 1.0, fall) * smoothstep(-0.2, 0.7, lane) * 0.65 * str;
    } else if (motion == 3) {
        // Api: gambar mengalir ke atas (dua fase bergantian, mulus di
        // titik loop), lidah api naik, dan cahayanya berkedip. Piksel
        // hangat (nyala) paling terpengaruh, batu di sekitarnya tidak.
        let warm = smoothstep(0.04, 0.35, base.r - base.b);
        let amp = str * (0.15 + 0.85 * warm);
        let turns = cyc * 3.0;
        let n0 = g_noise(vec2<f32>(p.x * 18.0, p.y * 4.0), 41.0);
        let f1 = fract(u * turns + n0 * 0.35);
        let f2 = fract(f1 + 0.5);
        flow_w = abs(1.0 - 2.0 * f1);
        let w1 = g_noise(vec2<f32>(p.x * 28.0, (p.y + f1 * 0.25) * 14.0), 43.0);
        let w2 = g_noise(vec2<f32>(p.x * 28.0, (p.y + f2 * 0.25) * 14.0), 44.0);
        // Ambil dari bawah, jadi nyala tampak naik.
        flow_a = vec2<f32>(w1 * 0.016 / aspect, f1 * 0.070) * amp;
        flow_b = vec2<f32>(w2 * 0.016 / aspect, f2 * 0.070) * amp;
        flowing = true;
        let t1 = g_noise(vec2<f32>(p.x * 24.0, (p.y + f1 * 0.40) * 7.0), 47.0);
        let t2 = g_noise(vec2<f32>(p.x * 24.0, (p.y + f2 * 0.40) * 7.0), 48.0);
        let tongue = smoothstep(0.05, 0.65, mix(t1, t2, flow_w));
        let flicker = 0.6 * sin(phase * 7.0) + 0.4 * sin(phase * 13.0 + n0 * 2.0);
        glow_add = from_display(vec3<f32>(1.0, 0.50, 0.08))
            * warm * str * max(tongue * 0.45 + flicker * 0.12, 0.0);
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
    } else if (motion == 18) {
        // Nafas (lembut): mengembang pelan dari tengah mask, lebih ke
        // atas-bawah daripada ke samping, sekali tiap 4 detik.
        let breath = (0.5 - 0.5 * cos(phase)) * str;
        suv = centre + (uv - centre)
            / vec2<f32>(1.0 + 0.018 * breath, 1.0 + 0.045 * breath);
    } else if (motion == 14) {
        // Cahaya: kilau berdenyut lembut dari tengah mask.
        let d = length(p - vec2<f32>(centre.x * aspect, centre.y));
        let pulse = 0.55 + 0.45 * sin(phase);
        glow_add = from_display(vec3<f32>(1.0, 0.92, 0.75))
            * exp(-d * d * 5.0) * pulse * 0.55 * str;
    } else if (motion == 15 || motion == 16) {
        // Lampu kedip / lampu bintang di titik lampu. Tanpa lampu
        // yang diatur, satu lampu di tengah mask.
        let count = i32(round(clamp(params.lamp_count, 0.0, 24.0)));
        let total = max(count, 1);
        var light = vec3<f32>(0.0);
        for (var i: i32 = 0; i < 24; i++) {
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

    // Titik jangkar: bidang di sekitarnya terkunci diam, sisanya
    // tetap bergerak. Posisi ambil, lapisan, dan kilau ikut diredam
    // supaya tidak ada bayangan ganda.
    var lock = 1.0;
    lock = min(lock, g_lock(params.hold0_x, params.hold0_y, 0.0, uv, aspect));
    lock = min(lock, g_lock(params.hold1_x, params.hold1_y, 1.0, uv, aspect));
    lock = min(lock, g_lock(params.hold2_x, params.hold2_y, 2.0, uv, aspect));
    lock = min(lock, g_lock(params.hold3_x, params.hold3_y, 3.0, uv, aspect));
    lock = min(lock, g_lock(params.hold4_x, params.hold4_y, 4.0, uv, aspect));
    lock = min(lock, g_lock(params.hold5_x, params.hold5_y, 5.0, uv, aspect));
    lock = min(lock, g_lock(params.hold6_x, params.hold6_y, 6.0, uv, aspect));
    lock = min(lock, g_lock(params.hold7_x, params.hold7_y, 7.0, uv, aspect));
    lock = min(lock, g_lock(params.hold8_x, params.hold8_y, 8.0, uv, aspect));
    lock = min(lock, g_lock(params.hold9_x, params.hold9_y, 9.0, uv, aspect));
    lock = min(lock, g_lock(params.hold10_x, params.hold10_y, 10.0, uv, aspect));
    lock = min(lock, g_lock(params.hold11_x, params.hold11_y, 11.0, uv, aspect));

    if (motion != 10 && motion != 11 && motion != 18) {
        suv = uv + offset / vec2<f32>(aspect, 1.0);
    }
    var treated = sample(g_mirror(mix(uv, suv, lock)));
    if (flowing) {
        treated = mix(sample(g_mirror(uv + flow_a * lock)),
                      sample(g_mirror(uv + flow_b * lock)), flow_w);
    }
    treated = vec4<f32>(mix(treated.rgb, overlay, clamp(overlay_a * lock, 0.0, 1.0)) + glow_add * lock,
                        base.a);
    // Mata berkedip: kelopak turun dari atas ke bawah, bulu mata di
    // tepinya. Satu Elips pas di tiap mata memberi bentuk terbaik.
    if (motion == 11) {
        var eye = vec4<f32>(0.0);
        eye = g_near(eye, params.m0_kind, params.m0_x, params.m0_y, params.m0_w, params.m0_h, uv);
        eye = g_near(eye, params.m1_kind, params.m1_x, params.m1_y, params.m1_w, params.m1_h, uv);
        eye = g_near(eye, params.m2_kind, params.m2_x, params.m2_y, params.m2_w, params.m2_h, uv);
        eye = g_near(eye, params.m3_kind, params.m3_x, params.m3_y, params.m3_w, params.m3_h, uv);
        eye = g_near(eye, params.m4_kind, params.m4_x, params.m4_y, params.m4_w, params.m4_h, uv);
        eye = g_near(eye, params.m5_kind, params.m5_x, params.m5_y, params.m5_w, params.m5_h, uv);
        eye = g_near(eye, params.m6_kind, params.m6_x, params.m6_y, params.m6_w, params.m6_h, uv);
        eye = g_near(eye, params.m7_kind, params.m7_x, params.m7_y, params.m7_w, params.m7_h, uv);
        eye = g_near(eye, params.m8_kind, params.m8_x, params.m8_y, params.m8_w, params.m8_h, uv);
        eye = g_near(eye, params.m9_kind, params.m9_x, params.m9_y, params.m9_w, params.m9_h, uv);
        eye = g_near(eye, params.m10_kind, params.m10_x, params.m10_y, params.m10_w, params.m10_h, uv);
        eye = g_near(eye, params.m11_kind, params.m11_x, params.m11_y, params.m11_w, params.m11_h, uv);
        eye = g_near(eye, params.m12_kind, params.m12_x, params.m12_y, params.m12_w, params.m12_h, uv);
        eye = g_near(eye, params.m13_kind, params.m13_x, params.m13_y, params.m13_w, params.m13_h, uv);
        eye = g_near(eye, params.m14_kind, params.m14_x, params.m14_y, params.m14_w, params.m14_h, uv);
        eye = g_near(eye, params.m15_kind, params.m15_x, params.m15_y, params.m15_w, params.m15_h, uv);
        eye = g_near(eye, params.m16_kind, params.m16_x, params.m16_y, params.m16_w, params.m16_h, uv);
        eye = g_near(eye, params.m17_kind, params.m17_x, params.m17_y, params.m17_w, params.m17_h, uv);
        eye = g_near(eye, params.m18_kind, params.m18_x, params.m18_y, params.m18_w, params.m18_h, uv);
        eye = g_near(eye, params.m19_kind, params.m19_x, params.m19_y, params.m19_w, params.m19_h, uv);
        eye = g_near(eye, params.m20_kind, params.m20_x, params.m20_y, params.m20_w, params.m20_h, uv);
        eye = g_near(eye, params.m21_kind, params.m21_x, params.m21_y, params.m21_w, params.m21_h, uv);
        eye = g_near(eye, params.m22_kind, params.m22_x, params.m22_y, params.m22_w, params.m22_h, uv);
        eye = g_near(eye, params.m23_kind, params.m23_x, params.m23_y, params.m23_w, params.m23_h, uv);
        if (eye.z <= 0.0) { eye = vec4<f32>(0.5, 0.5, 1.0, 1.0); }
        // Sekali tiap ~3 detik pada speed 100: turun cepat, naik pelan.
        let ph = fract(t * sp / 3.0);
        let blink = smoothstep(0.0, 0.040, ph) * (1.0 - smoothstep(0.055, 0.130, ph));
        let closed = blink * clamp(str * 2.5, 0.0, 1.0);
        let nx = clamp((uv.x - eye.x) / (eye.z * 0.5), -1.0, 1.0);
        let arc = sqrt(max(1.0 - nx * nx, 0.0));
        let half = eye.w * 0.5;
        let top = eye.y - half * arc;
        let edge = mix(top, eye.y + half * 0.75 * arc, closed);
        // Kulit kelopak diambil dari tepat di atas mata.
        let skin_y = eye.y - half * 1.15 - max(edge - uv.y, 0.0) * 0.25;
        let skin = sample(g_mirror(vec2<f32>(uv.x, skin_y)));
        let soft = max(eye.w * 0.04, 0.001);
        let lidded = (1.0 - smoothstep(edge - soft, edge + soft, uv.y))
            * step(0.001, closed);
        var face = mix(base.rgb, skin.rgb * mix(1.0, 0.88, closed), lidded);
        // Garis kelopak dan helai bulu mata yang melengkung ke luar.
        let d = uv.y - edge;
        let line = 1.0 - smoothstep(eye.w * 0.03, eye.w * 0.07, abs(d));
        let slant = uv.x - nx * max(d, 0.0) * 0.7;
        let strand = (slant - eye.x) / max(eye.z, 0.001) * 22.0;
        let hair = 1.0 - smoothstep(0.10, 0.28, abs(fract(strand) - 0.5));
        let len = eye.w * (0.16 + 0.12 * hash(vec2<f32>(floor(strand), 3.0), 7.0));
        let lash = hair * step(0.0, d) * (1.0 - smoothstep(len * 0.5, len, d));
        let dark = max(line, lash) * smoothstep(0.05, 0.35, closed)
            * smoothstep(0.0, 0.25, arc);
        face = mix(face, from_display(vec3<f32>(0.06, 0.035, 0.03)), dark * 0.92);
        treated = vec4<f32>(mix(base.rgb, face, lock), base.a);
    }
    return mix(base, treated, cov);
}
