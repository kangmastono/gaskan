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
    mask_on: f32, mask_v: f32, mask_cx: f32, mask_cy: f32, eye0_x: f32, eye0_y: f32,
    eye0_w: f32, eye0_h: f32, eye1_x: f32, eye1_y: f32, eye1_w: f32, eye1_h: f32,
    eye2_x: f32, eye2_y: f32, eye2_w: f32, eye2_h: f32, eye3_x: f32, eye3_y: f32,
    eye3_w: f32, eye3_h: f32, g0: f32, g1: f32, g2: f32, g3: f32,
    g4: f32, g5: f32, g6: f32, g7: f32, g8: f32, g9: f32,
    g10: f32, g11: f32, g12: f32, g13: f32, g14: f32, g15: f32,
    g16: f32, g17: f32, g18: f32, g19: f32, g20: f32, g21: f32,
    g22: f32, g23: f32, g24: f32, g25: f32, g26: f32, g27: f32,
    g28: f32, g29: f32, g30: f32, g31: f32, g32: f32, g33: f32,
    g34: f32, g35: f32, g36: f32, g37: f32, g38: f32, g39: f32,
    g40: f32, g41: f32, g42: f32, g43: f32, g44: f32, g45: f32,
    g46: f32, g47: f32, g48: f32, g49: f32, g50: f32, g51: f32,
    g52: f32, g53: f32, g54: f32, g55: f32, g56: f32, g57: f32,
    g58: f32, g59: f32, g60: f32, g61: f32, g62: f32, g63: f32,
    g64: f32, g65: f32, g66: f32, g67: f32, g68: f32, g69: f32,
    g70: f32, g71: f32, g72: f32, g73: f32, g74: f32, g75: f32,
    g76: f32, g77: f32, g78: f32, g79: f32, g80: f32, g81: f32,
    g82: f32, g83: f32, g84: f32, g85: f32, g86: f32, g87: f32,
    g88: f32, g89: f32, g90: f32, g91: f32, g92: f32, g93: f32,
    g94: f32, g95: f32, g96: f32, g97: f32, g98: f32, g99: f32,
    g100: f32, g101: f32, g102: f32, g103: f32, g104: f32, g105: f32,
    g106: f32, g107: f32, g108: f32, g109: f32, g110: f32, g111: f32,
    g112: f32, g113: f32, g114: f32, g115: f32, g116: f32, g117: f32,
    g118: f32, g119: f32, g120: f32, g121: f32, g122: f32, g123: f32,
    g124: f32, g125: f32, g126: f32, g127: f32, g128: f32, g129: f32,
    g130: f32, g131: f32, g132: f32, g133: f32, g134: f32, g135: f32,
    g136: f32, g137: f32, g138: f32, g139: f32, g140: f32, g141: f32,
    g142: f32, g143: f32, g144: f32, g145: f32, g146: f32, g147: f32,
    g148: f32, g149: f32, g150: f32, g151: f32, g152: f32, g153: f32,
    g154: f32, g155: f32, g156: f32, g157: f32, g158: f32, g159: f32,
    g160: f32, g161: f32, g162: f32, g163: f32, g164: f32, g165: f32,
    g166: f32, g167: f32, g168: f32, g169: f32, g170: f32, g171: f32,
    g172: f32, g173: f32, g174: f32, g175: f32, g176: f32, g177: f32,
    g178: f32, g179: f32, g180: f32, g181: f32, g182: f32, g183: f32,
    g184: f32, g185: f32, g186: f32, g187: f32, g188: f32, g189: f32,
    g190: f32, g191: f32, g192: f32, g193: f32, g194: f32, g195: f32,
    g196: f32, g197: f32, g198: f32, g199: f32, g200: f32, g201: f32,
    g202: f32, g203: f32, g204: f32, g205: f32, g206: f32, g207: f32,
    g208: f32, g209: f32, g210: f32, g211: f32, g212: f32, g213: f32,
    g214: f32, g215: f32, g216: f32, g217: f32, g218: f32, g219: f32,
    g220: f32, g221: f32, g222: f32, g223: f32, g224: f32, g225: f32,
    g226: f32, g227: f32, g228: f32, g229: f32, g230: f32, g231: f32,
    g232: f32, g233: f32, g234: f32, g235: f32, g236: f32, g237: f32,
    g238: f32, g239: f32, g240: f32, g241: f32, g242: f32, g243: f32,
    g244: f32, g245: f32, g246: f32, g247: f32, g248: f32, g249: f32,
    g250: f32, g251: f32, g252: f32, g253: f32, g254: f32, g255: f32,
    g256: f32, g257: f32, g258: f32, g259: f32, g260: f32, g261: f32,
    g262: f32, g263: f32, g264: f32, g265: f32, g266: f32, g267: f32,
    g268: f32, g269: f32, g270: f32, g271: f32, g272: f32, g273: f32,
    g274: f32, g275: f32, g276: f32, g277: f32, g278: f32, g279: f32,
    g280: f32, g281: f32, g282: f32, g283: f32, g284: f32, g285: f32,
    g286: f32, g287: f32, g288: f32, g289: f32, g290: f32, g291: f32,
    g292: f32, g293: f32, g294: f32, g295: f32, g296: f32, g297: f32,
    g298: f32, g299: f32, g300: f32, g301: f32, g302: f32, g303: f32,
    g304: f32, g305: f32, g306: f32, g307: f32, g308: f32, g309: f32,
    g310: f32, g311: f32, g312: f32, g313: f32, g314: f32, g315: f32,
    g316: f32, g317: f32, g318: f32, g319: f32, g320: f32, g321: f32,
    g322: f32, g323: f32, g324: f32, g325: f32, g326: f32, g327: f32,
    g328: f32, g329: f32, g330: f32, g331: f32, g332: f32, g333: f32,
    g334: f32, g335: f32, g336: f32, g337: f32, g338: f32, g339: f32,
    g340: f32, g341: f32, g342: f32, g343: f32, g344: f32, g345: f32,
    g346: f32, g347: f32, g348: f32, g349: f32, g350: f32, g351: f32,
    g352: f32, g353: f32, g354: f32, g355: f32, g356: f32, g357: f32,
    g358: f32, g359: f32, g360: f32, g361: f32, g362: f32, g363: f32,
    g364: f32, g365: f32, g366: f32, g367: f32, g368: f32, g369: f32,
    g370: f32, g371: f32, g372: f32, g373: f32, g374: f32, g375: f32,
    g376: f32, g377: f32, g378: f32, g379: f32, g380: f32, g381: f32,
    g382: f32, g383: f32,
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

/// 0 tepat di sekitar titik jangkar (terkunci), 1 jauh darinya.
fn g_lock(x: f32, y: f32, index: f32, uv: vec2<f32>, aspect: f32) -> f32 {
    if (params.hold_count <= index) { return 1.0; }
    let d = length((uv - vec2<f32>(x, y) / 100.0) * vec2<f32>(aspect, 1.0));
    return smoothstep(0.06, 0.12, d);
}

/// Satu kata (24 petak) dari mask yang dicat.
fn g_word(i: i32) -> f32 {
    if (i < 192) {
        if (i < 96) {
            if (i < 48) {
                if (i < 24) {
                    if (i < 12) {
                        if (i < 6) {
                            if (i < 3) {
                                if (i < 1) {
                                    return params.g0;
                                }
                                if (i < 2) {
                                    return params.g1;
                                }
                                return params.g2;
                            }
                            if (i < 4) {
                                return params.g3;
                            }
                            if (i < 5) {
                                return params.g4;
                            }
                            return params.g5;
                        }
                        if (i < 9) {
                            if (i < 7) {
                                return params.g6;
                            }
                            if (i < 8) {
                                return params.g7;
                            }
                            return params.g8;
                        }
                        if (i < 10) {
                            return params.g9;
                        }
                        if (i < 11) {
                            return params.g10;
                        }
                        return params.g11;
                    }
                    if (i < 18) {
                        if (i < 15) {
                            if (i < 13) {
                                return params.g12;
                            }
                            if (i < 14) {
                                return params.g13;
                            }
                            return params.g14;
                        }
                        if (i < 16) {
                            return params.g15;
                        }
                        if (i < 17) {
                            return params.g16;
                        }
                        return params.g17;
                    }
                    if (i < 21) {
                        if (i < 19) {
                            return params.g18;
                        }
                        if (i < 20) {
                            return params.g19;
                        }
                        return params.g20;
                    }
                    if (i < 22) {
                        return params.g21;
                    }
                    if (i < 23) {
                        return params.g22;
                    }
                    return params.g23;
                }
                if (i < 36) {
                    if (i < 30) {
                        if (i < 27) {
                            if (i < 25) {
                                return params.g24;
                            }
                            if (i < 26) {
                                return params.g25;
                            }
                            return params.g26;
                        }
                        if (i < 28) {
                            return params.g27;
                        }
                        if (i < 29) {
                            return params.g28;
                        }
                        return params.g29;
                    }
                    if (i < 33) {
                        if (i < 31) {
                            return params.g30;
                        }
                        if (i < 32) {
                            return params.g31;
                        }
                        return params.g32;
                    }
                    if (i < 34) {
                        return params.g33;
                    }
                    if (i < 35) {
                        return params.g34;
                    }
                    return params.g35;
                }
                if (i < 42) {
                    if (i < 39) {
                        if (i < 37) {
                            return params.g36;
                        }
                        if (i < 38) {
                            return params.g37;
                        }
                        return params.g38;
                    }
                    if (i < 40) {
                        return params.g39;
                    }
                    if (i < 41) {
                        return params.g40;
                    }
                    return params.g41;
                }
                if (i < 45) {
                    if (i < 43) {
                        return params.g42;
                    }
                    if (i < 44) {
                        return params.g43;
                    }
                    return params.g44;
                }
                if (i < 46) {
                    return params.g45;
                }
                if (i < 47) {
                    return params.g46;
                }
                return params.g47;
            }
            if (i < 72) {
                if (i < 60) {
                    if (i < 54) {
                        if (i < 51) {
                            if (i < 49) {
                                return params.g48;
                            }
                            if (i < 50) {
                                return params.g49;
                            }
                            return params.g50;
                        }
                        if (i < 52) {
                            return params.g51;
                        }
                        if (i < 53) {
                            return params.g52;
                        }
                        return params.g53;
                    }
                    if (i < 57) {
                        if (i < 55) {
                            return params.g54;
                        }
                        if (i < 56) {
                            return params.g55;
                        }
                        return params.g56;
                    }
                    if (i < 58) {
                        return params.g57;
                    }
                    if (i < 59) {
                        return params.g58;
                    }
                    return params.g59;
                }
                if (i < 66) {
                    if (i < 63) {
                        if (i < 61) {
                            return params.g60;
                        }
                        if (i < 62) {
                            return params.g61;
                        }
                        return params.g62;
                    }
                    if (i < 64) {
                        return params.g63;
                    }
                    if (i < 65) {
                        return params.g64;
                    }
                    return params.g65;
                }
                if (i < 69) {
                    if (i < 67) {
                        return params.g66;
                    }
                    if (i < 68) {
                        return params.g67;
                    }
                    return params.g68;
                }
                if (i < 70) {
                    return params.g69;
                }
                if (i < 71) {
                    return params.g70;
                }
                return params.g71;
            }
            if (i < 84) {
                if (i < 78) {
                    if (i < 75) {
                        if (i < 73) {
                            return params.g72;
                        }
                        if (i < 74) {
                            return params.g73;
                        }
                        return params.g74;
                    }
                    if (i < 76) {
                        return params.g75;
                    }
                    if (i < 77) {
                        return params.g76;
                    }
                    return params.g77;
                }
                if (i < 81) {
                    if (i < 79) {
                        return params.g78;
                    }
                    if (i < 80) {
                        return params.g79;
                    }
                    return params.g80;
                }
                if (i < 82) {
                    return params.g81;
                }
                if (i < 83) {
                    return params.g82;
                }
                return params.g83;
            }
            if (i < 90) {
                if (i < 87) {
                    if (i < 85) {
                        return params.g84;
                    }
                    if (i < 86) {
                        return params.g85;
                    }
                    return params.g86;
                }
                if (i < 88) {
                    return params.g87;
                }
                if (i < 89) {
                    return params.g88;
                }
                return params.g89;
            }
            if (i < 93) {
                if (i < 91) {
                    return params.g90;
                }
                if (i < 92) {
                    return params.g91;
                }
                return params.g92;
            }
            if (i < 94) {
                return params.g93;
            }
            if (i < 95) {
                return params.g94;
            }
            return params.g95;
        }
        if (i < 144) {
            if (i < 120) {
                if (i < 108) {
                    if (i < 102) {
                        if (i < 99) {
                            if (i < 97) {
                                return params.g96;
                            }
                            if (i < 98) {
                                return params.g97;
                            }
                            return params.g98;
                        }
                        if (i < 100) {
                            return params.g99;
                        }
                        if (i < 101) {
                            return params.g100;
                        }
                        return params.g101;
                    }
                    if (i < 105) {
                        if (i < 103) {
                            return params.g102;
                        }
                        if (i < 104) {
                            return params.g103;
                        }
                        return params.g104;
                    }
                    if (i < 106) {
                        return params.g105;
                    }
                    if (i < 107) {
                        return params.g106;
                    }
                    return params.g107;
                }
                if (i < 114) {
                    if (i < 111) {
                        if (i < 109) {
                            return params.g108;
                        }
                        if (i < 110) {
                            return params.g109;
                        }
                        return params.g110;
                    }
                    if (i < 112) {
                        return params.g111;
                    }
                    if (i < 113) {
                        return params.g112;
                    }
                    return params.g113;
                }
                if (i < 117) {
                    if (i < 115) {
                        return params.g114;
                    }
                    if (i < 116) {
                        return params.g115;
                    }
                    return params.g116;
                }
                if (i < 118) {
                    return params.g117;
                }
                if (i < 119) {
                    return params.g118;
                }
                return params.g119;
            }
            if (i < 132) {
                if (i < 126) {
                    if (i < 123) {
                        if (i < 121) {
                            return params.g120;
                        }
                        if (i < 122) {
                            return params.g121;
                        }
                        return params.g122;
                    }
                    if (i < 124) {
                        return params.g123;
                    }
                    if (i < 125) {
                        return params.g124;
                    }
                    return params.g125;
                }
                if (i < 129) {
                    if (i < 127) {
                        return params.g126;
                    }
                    if (i < 128) {
                        return params.g127;
                    }
                    return params.g128;
                }
                if (i < 130) {
                    return params.g129;
                }
                if (i < 131) {
                    return params.g130;
                }
                return params.g131;
            }
            if (i < 138) {
                if (i < 135) {
                    if (i < 133) {
                        return params.g132;
                    }
                    if (i < 134) {
                        return params.g133;
                    }
                    return params.g134;
                }
                if (i < 136) {
                    return params.g135;
                }
                if (i < 137) {
                    return params.g136;
                }
                return params.g137;
            }
            if (i < 141) {
                if (i < 139) {
                    return params.g138;
                }
                if (i < 140) {
                    return params.g139;
                }
                return params.g140;
            }
            if (i < 142) {
                return params.g141;
            }
            if (i < 143) {
                return params.g142;
            }
            return params.g143;
        }
        if (i < 168) {
            if (i < 156) {
                if (i < 150) {
                    if (i < 147) {
                        if (i < 145) {
                            return params.g144;
                        }
                        if (i < 146) {
                            return params.g145;
                        }
                        return params.g146;
                    }
                    if (i < 148) {
                        return params.g147;
                    }
                    if (i < 149) {
                        return params.g148;
                    }
                    return params.g149;
                }
                if (i < 153) {
                    if (i < 151) {
                        return params.g150;
                    }
                    if (i < 152) {
                        return params.g151;
                    }
                    return params.g152;
                }
                if (i < 154) {
                    return params.g153;
                }
                if (i < 155) {
                    return params.g154;
                }
                return params.g155;
            }
            if (i < 162) {
                if (i < 159) {
                    if (i < 157) {
                        return params.g156;
                    }
                    if (i < 158) {
                        return params.g157;
                    }
                    return params.g158;
                }
                if (i < 160) {
                    return params.g159;
                }
                if (i < 161) {
                    return params.g160;
                }
                return params.g161;
            }
            if (i < 165) {
                if (i < 163) {
                    return params.g162;
                }
                if (i < 164) {
                    return params.g163;
                }
                return params.g164;
            }
            if (i < 166) {
                return params.g165;
            }
            if (i < 167) {
                return params.g166;
            }
            return params.g167;
        }
        if (i < 180) {
            if (i < 174) {
                if (i < 171) {
                    if (i < 169) {
                        return params.g168;
                    }
                    if (i < 170) {
                        return params.g169;
                    }
                    return params.g170;
                }
                if (i < 172) {
                    return params.g171;
                }
                if (i < 173) {
                    return params.g172;
                }
                return params.g173;
            }
            if (i < 177) {
                if (i < 175) {
                    return params.g174;
                }
                if (i < 176) {
                    return params.g175;
                }
                return params.g176;
            }
            if (i < 178) {
                return params.g177;
            }
            if (i < 179) {
                return params.g178;
            }
            return params.g179;
        }
        if (i < 186) {
            if (i < 183) {
                if (i < 181) {
                    return params.g180;
                }
                if (i < 182) {
                    return params.g181;
                }
                return params.g182;
            }
            if (i < 184) {
                return params.g183;
            }
            if (i < 185) {
                return params.g184;
            }
            return params.g185;
        }
        if (i < 189) {
            if (i < 187) {
                return params.g186;
            }
            if (i < 188) {
                return params.g187;
            }
            return params.g188;
        }
        if (i < 190) {
            return params.g189;
        }
        if (i < 191) {
            return params.g190;
        }
        return params.g191;
    }
    if (i < 288) {
        if (i < 240) {
            if (i < 216) {
                if (i < 204) {
                    if (i < 198) {
                        if (i < 195) {
                            if (i < 193) {
                                return params.g192;
                            }
                            if (i < 194) {
                                return params.g193;
                            }
                            return params.g194;
                        }
                        if (i < 196) {
                            return params.g195;
                        }
                        if (i < 197) {
                            return params.g196;
                        }
                        return params.g197;
                    }
                    if (i < 201) {
                        if (i < 199) {
                            return params.g198;
                        }
                        if (i < 200) {
                            return params.g199;
                        }
                        return params.g200;
                    }
                    if (i < 202) {
                        return params.g201;
                    }
                    if (i < 203) {
                        return params.g202;
                    }
                    return params.g203;
                }
                if (i < 210) {
                    if (i < 207) {
                        if (i < 205) {
                            return params.g204;
                        }
                        if (i < 206) {
                            return params.g205;
                        }
                        return params.g206;
                    }
                    if (i < 208) {
                        return params.g207;
                    }
                    if (i < 209) {
                        return params.g208;
                    }
                    return params.g209;
                }
                if (i < 213) {
                    if (i < 211) {
                        return params.g210;
                    }
                    if (i < 212) {
                        return params.g211;
                    }
                    return params.g212;
                }
                if (i < 214) {
                    return params.g213;
                }
                if (i < 215) {
                    return params.g214;
                }
                return params.g215;
            }
            if (i < 228) {
                if (i < 222) {
                    if (i < 219) {
                        if (i < 217) {
                            return params.g216;
                        }
                        if (i < 218) {
                            return params.g217;
                        }
                        return params.g218;
                    }
                    if (i < 220) {
                        return params.g219;
                    }
                    if (i < 221) {
                        return params.g220;
                    }
                    return params.g221;
                }
                if (i < 225) {
                    if (i < 223) {
                        return params.g222;
                    }
                    if (i < 224) {
                        return params.g223;
                    }
                    return params.g224;
                }
                if (i < 226) {
                    return params.g225;
                }
                if (i < 227) {
                    return params.g226;
                }
                return params.g227;
            }
            if (i < 234) {
                if (i < 231) {
                    if (i < 229) {
                        return params.g228;
                    }
                    if (i < 230) {
                        return params.g229;
                    }
                    return params.g230;
                }
                if (i < 232) {
                    return params.g231;
                }
                if (i < 233) {
                    return params.g232;
                }
                return params.g233;
            }
            if (i < 237) {
                if (i < 235) {
                    return params.g234;
                }
                if (i < 236) {
                    return params.g235;
                }
                return params.g236;
            }
            if (i < 238) {
                return params.g237;
            }
            if (i < 239) {
                return params.g238;
            }
            return params.g239;
        }
        if (i < 264) {
            if (i < 252) {
                if (i < 246) {
                    if (i < 243) {
                        if (i < 241) {
                            return params.g240;
                        }
                        if (i < 242) {
                            return params.g241;
                        }
                        return params.g242;
                    }
                    if (i < 244) {
                        return params.g243;
                    }
                    if (i < 245) {
                        return params.g244;
                    }
                    return params.g245;
                }
                if (i < 249) {
                    if (i < 247) {
                        return params.g246;
                    }
                    if (i < 248) {
                        return params.g247;
                    }
                    return params.g248;
                }
                if (i < 250) {
                    return params.g249;
                }
                if (i < 251) {
                    return params.g250;
                }
                return params.g251;
            }
            if (i < 258) {
                if (i < 255) {
                    if (i < 253) {
                        return params.g252;
                    }
                    if (i < 254) {
                        return params.g253;
                    }
                    return params.g254;
                }
                if (i < 256) {
                    return params.g255;
                }
                if (i < 257) {
                    return params.g256;
                }
                return params.g257;
            }
            if (i < 261) {
                if (i < 259) {
                    return params.g258;
                }
                if (i < 260) {
                    return params.g259;
                }
                return params.g260;
            }
            if (i < 262) {
                return params.g261;
            }
            if (i < 263) {
                return params.g262;
            }
            return params.g263;
        }
        if (i < 276) {
            if (i < 270) {
                if (i < 267) {
                    if (i < 265) {
                        return params.g264;
                    }
                    if (i < 266) {
                        return params.g265;
                    }
                    return params.g266;
                }
                if (i < 268) {
                    return params.g267;
                }
                if (i < 269) {
                    return params.g268;
                }
                return params.g269;
            }
            if (i < 273) {
                if (i < 271) {
                    return params.g270;
                }
                if (i < 272) {
                    return params.g271;
                }
                return params.g272;
            }
            if (i < 274) {
                return params.g273;
            }
            if (i < 275) {
                return params.g274;
            }
            return params.g275;
        }
        if (i < 282) {
            if (i < 279) {
                if (i < 277) {
                    return params.g276;
                }
                if (i < 278) {
                    return params.g277;
                }
                return params.g278;
            }
            if (i < 280) {
                return params.g279;
            }
            if (i < 281) {
                return params.g280;
            }
            return params.g281;
        }
        if (i < 285) {
            if (i < 283) {
                return params.g282;
            }
            if (i < 284) {
                return params.g283;
            }
            return params.g284;
        }
        if (i < 286) {
            return params.g285;
        }
        if (i < 287) {
            return params.g286;
        }
        return params.g287;
    }
    if (i < 336) {
        if (i < 312) {
            if (i < 300) {
                if (i < 294) {
                    if (i < 291) {
                        if (i < 289) {
                            return params.g288;
                        }
                        if (i < 290) {
                            return params.g289;
                        }
                        return params.g290;
                    }
                    if (i < 292) {
                        return params.g291;
                    }
                    if (i < 293) {
                        return params.g292;
                    }
                    return params.g293;
                }
                if (i < 297) {
                    if (i < 295) {
                        return params.g294;
                    }
                    if (i < 296) {
                        return params.g295;
                    }
                    return params.g296;
                }
                if (i < 298) {
                    return params.g297;
                }
                if (i < 299) {
                    return params.g298;
                }
                return params.g299;
            }
            if (i < 306) {
                if (i < 303) {
                    if (i < 301) {
                        return params.g300;
                    }
                    if (i < 302) {
                        return params.g301;
                    }
                    return params.g302;
                }
                if (i < 304) {
                    return params.g303;
                }
                if (i < 305) {
                    return params.g304;
                }
                return params.g305;
            }
            if (i < 309) {
                if (i < 307) {
                    return params.g306;
                }
                if (i < 308) {
                    return params.g307;
                }
                return params.g308;
            }
            if (i < 310) {
                return params.g309;
            }
            if (i < 311) {
                return params.g310;
            }
            return params.g311;
        }
        if (i < 324) {
            if (i < 318) {
                if (i < 315) {
                    if (i < 313) {
                        return params.g312;
                    }
                    if (i < 314) {
                        return params.g313;
                    }
                    return params.g314;
                }
                if (i < 316) {
                    return params.g315;
                }
                if (i < 317) {
                    return params.g316;
                }
                return params.g317;
            }
            if (i < 321) {
                if (i < 319) {
                    return params.g318;
                }
                if (i < 320) {
                    return params.g319;
                }
                return params.g320;
            }
            if (i < 322) {
                return params.g321;
            }
            if (i < 323) {
                return params.g322;
            }
            return params.g323;
        }
        if (i < 330) {
            if (i < 327) {
                if (i < 325) {
                    return params.g324;
                }
                if (i < 326) {
                    return params.g325;
                }
                return params.g326;
            }
            if (i < 328) {
                return params.g327;
            }
            if (i < 329) {
                return params.g328;
            }
            return params.g329;
        }
        if (i < 333) {
            if (i < 331) {
                return params.g330;
            }
            if (i < 332) {
                return params.g331;
            }
            return params.g332;
        }
        if (i < 334) {
            return params.g333;
        }
        if (i < 335) {
            return params.g334;
        }
        return params.g335;
    }
    if (i < 360) {
        if (i < 348) {
            if (i < 342) {
                if (i < 339) {
                    if (i < 337) {
                        return params.g336;
                    }
                    if (i < 338) {
                        return params.g337;
                    }
                    return params.g338;
                }
                if (i < 340) {
                    return params.g339;
                }
                if (i < 341) {
                    return params.g340;
                }
                return params.g341;
            }
            if (i < 345) {
                if (i < 343) {
                    return params.g342;
                }
                if (i < 344) {
                    return params.g343;
                }
                return params.g344;
            }
            if (i < 346) {
                return params.g345;
            }
            if (i < 347) {
                return params.g346;
            }
            return params.g347;
        }
        if (i < 354) {
            if (i < 351) {
                if (i < 349) {
                    return params.g348;
                }
                if (i < 350) {
                    return params.g349;
                }
                return params.g350;
            }
            if (i < 352) {
                return params.g351;
            }
            if (i < 353) {
                return params.g352;
            }
            return params.g353;
        }
        if (i < 357) {
            if (i < 355) {
                return params.g354;
            }
            if (i < 356) {
                return params.g355;
            }
            return params.g356;
        }
        if (i < 358) {
            return params.g357;
        }
        if (i < 359) {
            return params.g358;
        }
        return params.g359;
    }
    if (i < 372) {
        if (i < 366) {
            if (i < 363) {
                if (i < 361) {
                    return params.g360;
                }
                if (i < 362) {
                    return params.g361;
                }
                return params.g362;
            }
            if (i < 364) {
                return params.g363;
            }
            if (i < 365) {
                return params.g364;
            }
            return params.g365;
        }
        if (i < 369) {
            if (i < 367) {
                return params.g366;
            }
            if (i < 368) {
                return params.g367;
            }
            return params.g368;
        }
        if (i < 370) {
            return params.g369;
        }
        if (i < 371) {
            return params.g370;
        }
        return params.g371;
    }
    if (i < 378) {
        if (i < 375) {
            if (i < 373) {
                return params.g372;
            }
            if (i < 374) {
                return params.g373;
            }
            return params.g374;
        }
        if (i < 376) {
            return params.g375;
        }
        if (i < 377) {
            return params.g376;
        }
        return params.g377;
    }
    if (i < 381) {
        if (i < 379) {
            return params.g378;
        }
        if (i < 380) {
            return params.g379;
        }
        return params.g380;
    }
    if (i < 382) {
        return params.g381;
    }
    if (i < 383) {
        return params.g382;
    }
    return params.g383;
}

/// 1 bila petak (col, row) kisi 128 x 72 sudah dicat.
fn g_cell(col: i32, row: i32) -> f32 {
    let at = clamp(row, 0, 71) * 128 + clamp(col, 0, 127);
    let word = u32(g_word(at / 24));
    return f32((word >> u32(at % 24)) & 1u);
}

/// Mask di uv, dihaluskan antar petak.
fn g_mask(uv: vec2<f32>) -> f32 {
    let at = uv * vec2<f32>(128.0, 72.0) - vec2<f32>(0.5);
    let base = vec2<i32>(floor(at));
    let f = fract(at);
    let top = mix(g_cell(base.x, base.y), g_cell(base.x + 1, base.y), f.x);
    let low = mix(g_cell(base.x, base.y + 1), g_cell(base.x + 1, base.y + 1), f.x);
    return mix(top, low, f.y);
}

/// Mata (gumpalan mask) yang paling dekat dengan uv.
fn g_near(best: vec4<f32>, x: f32, y: f32, w: f32, h: f32,
          uv: vec2<f32>) -> vec4<f32> {
    if (w <= 0.0) { return best; }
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
    // Mask dicat di kisi 128 x 72, jadi tidak ada batas sapuan.
    var cov = 1.0;
    if (params.mask_on > 0.5) {
        let r = vec2<f32>(1.0 / aspect, 1.0) * clamp(feather, 0.0, 100.0) * 0.0003;
        cov = (g_mask(uv) * 2.0 + g_mask(uv + r) + g_mask(uv - r)
            + g_mask(uv + vec2<f32>(r.x, -r.y)) + g_mask(uv + vec2<f32>(-r.x, r.y))) / 6.0;
        cov = smoothstep(0.08, 0.92, cov);
    }
    cov = clamp(cov, 0.0, 1.0);
    if (cov <= 0.001) {
        return base;
    }

    // Pusat mask (rata-rata bentuk tambah) untuk Denyut/Kedip/Cahaya.
    var centre = vec2<f32>(0.5, 0.5);
    if (params.mask_on > 0.5) {
        centre = vec2<f32>(params.mask_cx, params.mask_cy) / 100.0;
    }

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
        eye = g_near(eye, params.eye0_x, params.eye0_y, params.eye0_w, params.eye0_h, uv);
        eye = g_near(eye, params.eye1_x, params.eye1_y, params.eye1_w, params.eye1_h, uv);
        eye = g_near(eye, params.eye2_x, params.eye2_y, params.eye2_w, params.eye2_h, uv);
        eye = g_near(eye, params.eye3_x, params.eye3_y, params.eye3_w, params.eye3_h, uv);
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
