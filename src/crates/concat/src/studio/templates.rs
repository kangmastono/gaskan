// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Jareer Abdullah and Concat contributors
//! The Templates page's built-in shelf: compositions GASKAN lays down at
//! the playhead as ordinary title and shape clips, in one undo step.
//!
//! These are Gaskan Bro's own presets, written here as data over the
//! clip kinds the editor already has - no template files, nothing
//! borrowed. What lands is editable like anything else on the timeline:
//! the words are titles, the figures are shapes, and each clip can be
//! moved, trimmed or restyled on its own. A shape sits centred (the
//! document gives a shape clip no offset of its own yet), so the
//! compositions are built around the middle of the frame; the lower
//! third leans on a title's plate and offset instead.

use concat_doc::model::{Color, Gradient, ShapeKind, ShapeShadow, ShapeStyle};

use super::*;

/// A title clip `at` seconds after the playhead, running `seconds`.
fn text(at: f64, seconds: f64, title: Title, offset_y: Option<f64>) -> Command {
    Command::AddTextClip {
        start: doc_view::tick(at),
        len: Some(doc_view::len(seconds)),
        lane: None,
        above: true,
        offset_y,
        title: Some(title),
    }
}

/// A shape clip `at` seconds after the playhead, running `seconds`.
fn shape(at: f64, seconds: f64, name: &str, style: ShapeStyle) -> Command {
    Command::AddShapeClip {
        start: doc_view::tick(at),
        len: Some(doc_view::len(seconds)),
        name: name.to_owned(),
        style: Some(style),
        lane: None,
        above: true,
    }
}

/// A title in one of the faces the app carries, over the default look.
fn title(content: &str, family: &str, size: f64, weight: f64, color: Color) -> Title {
    Title {
        content: content.to_owned(),
        font_family: family.to_owned(),
        font_size: size,
        font_weight: weight,
        color,
        ..Title::default()
    }
}

fn rgb(r: u8, g: u8, b: u8) -> Color {
    Color::rgb(r, g, b)
}

/// A Subscribe button: a glossy pill, its words, and optionally a
/// small figure over the words. Generic - no platform's mark.
fn subscribe(
    at: f64,
    light: Color,
    deep: Color,
    label: &str,
    icon: Option<ShapeStyle>,
) -> Vec<Command> {
    let mut commands = vec![shape(
        at,
        3.0,
        "Subscribe button",
        ShapeStyle {
            width: 0.9,
            height: 0.3,
            corner_radius: 1.0,
            fill: Some(light),
            gradient: Some(Gradient {
                color: deep,
                angle: 90.0,
                radial: false,
            }),
            stroke: Some(Color::WHITE),
            stroke_width: 0.01,
            shadow: Some(ShapeShadow {
                color: Color {
                    r: 0,
                    g: 0,
                    b: 0,
                    a: 110,
                },
                angle: 90.0,
                distance: 0.018,
                blur: 0.035,
            }),
            ..ShapeStyle::default()
        },
    )];
    if let Some(icon) = icon {
        commands.push(shape(at, 3.0, "Subscribe icon", icon));
    }
    commands.push(text(
        at,
        3.0,
        Title {
            tracking: 0.008,
            shadow: false,
            ..title(label, "Montserrat", 0.07, 900.0, Color::WHITE)
        },
        Some(if commands.len() > 1 { 0.085 } else { 0.0 }),
    ));
    commands
}

/// A small white figure for a Subscribe button's icon.
fn button_icon(kind: ShapeKind) -> ShapeStyle {
    ShapeStyle {
        kind,
        width: 0.15,
        fill: Some(Color::WHITE),
        ..ShapeStyle::default()
    }
}

impl Studio {
    /// Lay a built-in template down at the playhead. The id is the
    /// Templates page card's; an id this build does not know does
    /// nothing.
    pub fn add_builtin_template(&mut self, id: &str) {
        let at = f64::from(self.playhead.max(0.0));
        let commands = match id {
            "intro-title" => vec![
                shape(
                    at,
                    3.0,
                    "Intro bar",
                    ShapeStyle {
                        width: 0.9,
                        height: 0.045,
                        corner_radius: 1.0,
                        fill: Some(rgb(0xc6, 0xf4, 0x32)),
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    3.0,
                    title("YOUR TITLE", "Archivo Black", 0.13, 400.0, Color::WHITE),
                    Some(-0.14),
                ),
                text(
                    at,
                    3.0,
                    title(
                        "A subtitle goes here",
                        "Inter",
                        0.045,
                        600.0,
                        rgb(0xe8, 0xec, 0xf1),
                    ),
                    Some(0.13),
                ),
            ],
            "outro-thanks" => vec![
                text(
                    at,
                    4.0,
                    title(
                        "Thanks for watching",
                        "Montserrat",
                        0.1,
                        800.0,
                        Color::WHITE,
                    ),
                    Some(-0.06),
                ),
                text(
                    at,
                    4.0,
                    title(
                        "See you in the next video",
                        "Inter",
                        0.045,
                        600.0,
                        rgb(0xc6, 0xf4, 0x32),
                    ),
                    Some(0.1),
                ),
            ],
            "countdown" => {
                let mut commands = vec![shape(
                    at,
                    3.0,
                    "Countdown ring",
                    ShapeStyle {
                        kind: ShapeKind::Circle,
                        width: 0.55,
                        fill: None,
                        stroke: Some(Color::WHITE),
                        stroke_width: 0.02,
                        ..ShapeStyle::default()
                    },
                )];
                for (index, digit) in ["3", "2", "1"].iter().enumerate() {
                    commands.push(text(
                        at + index as f64,
                        1.0,
                        title(digit, "Archivo Black", 0.3, 400.0, Color::WHITE),
                        None,
                    ));
                }
                commands
            }
            "subscribe" => vec![
                shape(
                    at,
                    3.0,
                    "Subscribe button",
                    ShapeStyle {
                        width: 0.85,
                        height: 0.22,
                        corner_radius: 1.0,
                        fill: Some(rgb(0xd9, 0x04, 0x29)),
                        shadow: Some(ShapeShadow {
                            color: Color {
                                a: 120,
                                ..Color::BLACK
                            },
                            angle: 90.0,
                            distance: 0.012,
                            blur: 0.03,
                        }),
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    3.0,
                    Title {
                        tracking: 0.01,
                        shadow: false,
                        ..title("SUBSCRIBE", "Montserrat", 0.075, 900.0, Color::WHITE)
                    },
                    None,
                ),
            ],
            "lower-third-name" => vec![
                text(
                    at,
                    4.0,
                    Title {
                        align: TextAlign::Left,
                        plate: Some(rgb(0x14, 0x18, 0x1d)),
                        shadow: false,
                        ..title("Your Name", "Inter", 0.055, 800.0, Color::WHITE)
                    },
                    Some(0.3),
                ),
                text(
                    at,
                    4.0,
                    Title {
                        align: TextAlign::Left,
                        plate: Some(rgb(0xc6, 0xf4, 0x32)),
                        shadow: false,
                        ..title(
                            "Your role or channel",
                            "Inter",
                            0.04,
                            700.0,
                            rgb(0x10, 0x16, 0x0a),
                        )
                    },
                    Some(0.4),
                ),
            ],
            "chapter" => vec![
                text(
                    at,
                    3.0,
                    Title {
                        tracking: 0.03,
                        ..title(
                            "CHAPTER 1",
                            "Space Grotesk",
                            0.06,
                            700.0,
                            rgb(0xc6, 0xf4, 0x32),
                        )
                    },
                    Some(-0.12),
                ),
                shape(
                    at,
                    3.0,
                    "Chapter rule",
                    ShapeStyle {
                        kind: ShapeKind::Line,
                        width: 0.7,
                        stroke: Some(Color::WHITE),
                        stroke_width: 0.008,
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    3.0,
                    title(
                        "The story begins",
                        "DM Serif Display",
                        0.09,
                        400.0,
                        Color::WHITE,
                    ),
                    Some(0.12),
                ),
            ],
            "quote" => vec![
                text(
                    at,
                    5.0,
                    Title {
                        italic: true,
                        max_width: 0.7,
                        ..title(
                            "\u{201c}Your quote goes here.\u{201d}",
                            "DM Serif Display",
                            0.085,
                            400.0,
                            Color::WHITE,
                        )
                    },
                    Some(-0.05),
                ),
                text(
                    at,
                    5.0,
                    title("— Who said it", "Inter", 0.04, 600.0, rgb(0xc6, 0xf4, 0x32)),
                    Some(0.16),
                ),
            ],
            "credits" => vec![text(
                at,
                6.0,
                Title {
                    line_height: 1.6,
                    ..title(
                        "Directed by\nYour Name\n\nEdited by\nYour Name\n\nMusic\nArtist — Song",
                        "Inter",
                        0.045,
                        600.0,
                        Color::WHITE,
                    )
                },
                None,
            )],
            "promo-sale" => vec![
                shape(
                    at,
                    3.0,
                    "Sale badge",
                    ShapeStyle {
                        kind: ShapeKind::Star,
                        points: 12,
                        inner_radius: 0.78,
                        width: 0.62,
                        fill: Some(rgb(0xff, 0xd4, 0x00)),
                        gradient: Some(Gradient {
                            color: rgb(0xff, 0x8a, 0x00),
                            angle: 90.0,
                            radial: false,
                        }),
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    3.0,
                    Title {
                        shadow: false,
                        ..title(
                            "SALE\n50% OFF",
                            "Archivo Black",
                            0.085,
                            400.0,
                            rgb(0x1a, 0x10, 0x00),
                        )
                    },
                    None,
                ),
            ],
            "breaking-news" => vec![
                text(
                    at,
                    4.0,
                    Title {
                        align: TextAlign::Left,
                        plate: Some(rgb(0xd9, 0x04, 0x29)),
                        shadow: false,
                        ..title("BREAKING NEWS", "Archivo Black", 0.055, 400.0, Color::WHITE)
                    },
                    Some(0.32),
                ),
                text(
                    at,
                    4.0,
                    Title {
                        align: TextAlign::Left,
                        plate: Some(Color::WHITE),
                        shadow: false,
                        ..title(
                            "The headline goes here",
                            "Inter",
                            0.045,
                            700.0,
                            rgb(0x14, 0x18, 0x1d),
                        )
                    },
                    Some(0.42),
                ),
            ],
            "podcast" => vec![
                shape(
                    at,
                    4.0,
                    "Podcast disc",
                    ShapeStyle {
                        kind: ShapeKind::Circle,
                        width: 0.5,
                        fill: Some(rgb(0x15, 0x5e, 0xef)),
                        gradient: Some(Gradient {
                            color: rgb(0x7c, 0x3a, 0xed),
                            angle: 45.0,
                            radial: false,
                        }),
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    4.0,
                    Title {
                        shadow: false,
                        ..title("PODCAST", "Montserrat", 0.08, 900.0, Color::WHITE)
                    },
                    Some(-0.04),
                ),
                text(
                    at,
                    4.0,
                    Title {
                        shadow: false,
                        ..title("Episode 1 — Title", "Inter", 0.04, 600.0, Color::WHITE)
                    },
                    Some(0.08),
                ),
            ],
            "gaming-intro" => vec![
                shape(
                    at,
                    3.0,
                    "Play mark",
                    ShapeStyle {
                        kind: ShapeKind::Triangle,
                        width: 0.3,
                        fill: Some(rgb(0x00, 0xc2, 0xff)),
                        shadow: Some(ShapeShadow {
                            color: Color {
                                r: 0x00,
                                g: 0xc2,
                                b: 0xff,
                                a: 160,
                            },
                            angle: 90.0,
                            distance: 0.0,
                            blur: 0.06,
                        }),
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    3.0,
                    Title {
                        stroke_width: 0.008,
                        stroke_color: rgb(0xff, 0x2e, 0xa6),
                        ..title("GAME ON", "Archivo Black", 0.12, 400.0, Color::WHITE)
                    },
                    Some(0.24),
                ),
            ],
            "spectrum-ring" => vec![
                Command::AddLayerClip {
                    start: doc_view::tick(at),
                    len: Some(doc_view::len(5.0)),
                    package: "gaskan.ring-blue-green".to_owned(),
                    name: "Spectrum Ring".to_owned(),
                    sound: false,
                    lane: None,
                },
                text(
                    at,
                    5.0,
                    Title {
                        tracking: 0.02,
                        ..title("GASKAN BRO", "Montserrat", 0.07, 900.0, Color::WHITE)
                    },
                    None,
                ),
            ],

            "subscribe-red" => subscribe(
                at,
                rgb(0xff, 0x7a, 0x6b),
                rgb(0xc1, 0x12, 0x1f),
                "SUBSCRIBE",
                None,
            ),
            "subscribe-pink" => subscribe(
                at,
                rgb(0xff, 0x9e, 0xd6),
                rgb(0xd6, 0x33, 0x9e),
                "SUBSCRIBE",
                None,
            ),
            "subscribe-blue" => subscribe(
                at,
                rgb(0x6b, 0xb8, 0xff),
                rgb(0x15, 0x5e, 0xef),
                "SUBSCRIBE",
                None,
            ),
            "subscribe-purple" => subscribe(
                at,
                rgb(0xc4, 0x9e, 0xff),
                rgb(0x6d, 0x28, 0xd9),
                "SUBSCRIBE",
                None,
            ),
            "subscribe-lime" => subscribe(
                at,
                rgb(0xe6, 0xff, 0x9e),
                rgb(0x4d, 0x9e, 0x00),
                "SUBSCRIBE",
                None,
            ),
            "subscribed" => subscribe(
                at,
                rgb(0x9a, 0xa7, 0xb5),
                rgb(0x4b, 0x55, 0x63),
                "Subscribed",
                Some(button_icon(ShapeKind::Check)),
            ),
            "subscribe-heart" => subscribe(
                at,
                rgb(0xff, 0x7a, 0x6b),
                rgb(0xc1, 0x12, 0x1f),
                "SUBSCRIBE",
                Some(button_icon(ShapeKind::Heart)),
            ),
            "trend-like" => subscribe(
                at,
                rgb(0x6b, 0xb8, 0xff),
                rgb(0x15, 0x5e, 0xef),
                "LIKE",
                Some(button_icon(ShapeKind::Thumb)),
            ),
            "trend-share" => subscribe(
                at,
                rgb(0x7e, 0xe0, 0x81),
                rgb(0x12, 0x80, 0x3c),
                "SHARE",
                Some(button_icon(ShapeKind::Hand)),
            ),
            "trend-komentar" => subscribe(
                at,
                rgb(0xff, 0xc4, 0x6b),
                rgb(0xd9, 0x66, 0x0d),
                "KOMENTAR",
                None,
            ),
            "subscribe-bell" => subscribe(
                at,
                rgb(0xff, 0x9e, 0xd6),
                rgb(0xd6, 0x33, 0x9e),
                "SUBSCRIBE",
                Some(button_icon(ShapeKind::Bell)),
            ),
            "subscribe-thumb" => subscribe(
                at,
                rgb(0x6b, 0xb8, 0xff),
                rgb(0x15, 0x5e, 0xef),
                "SUBSCRIBE",
                Some(button_icon(ShapeKind::Thumb)),
            ),
            "subscribe-cursor" => subscribe(
                at,
                rgb(0xc4, 0x9e, 0xff),
                rgb(0x6d, 0x28, 0xd9),
                "SUBSCRIBE",
                Some(button_icon(ShapeKind::Hand)),
            ),
            "like" => vec![
                shape(
                    at,
                    3.0,
                    "Like thumb",
                    ShapeStyle {
                        kind: ShapeKind::Thumb,
                        width: 0.42,
                        fill: Some(rgb(0xa8, 0xe6, 0xff)),
                        gradient: Some(Gradient {
                            color: rgb(0x15, 0x5e, 0xef),
                            angle: 90.0,
                            radial: false,
                        }),
                        stroke: Some(Color::WHITE),
                        stroke_width: 0.012,
                        shadow: Some(ShapeShadow {
                            color: Color {
                                r: 0,
                                g: 0,
                                b: 0,
                                a: 110,
                            },
                            angle: 90.0,
                            distance: 0.018,
                            blur: 0.035,
                        }),
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    3.0,
                    title("Like", "Montserrat", 0.09, 900.0, Color::WHITE),
                    Some(0.3),
                ),
            ],
            "thank-you" => vec![
                shape(
                    at,
                    4.0,
                    "Thank you heart",
                    ShapeStyle {
                        kind: ShapeKind::Heart,
                        width: 0.2,
                        fill: Some(rgb(0xff, 0x8f, 0xa3)),
                        gradient: Some(Gradient {
                            color: rgb(0xd9, 0x04, 0x29),
                            angle: 90.0,
                            radial: false,
                        }),
                        stroke: Some(Color::WHITE),
                        stroke_width: 0.012,
                        ..ShapeStyle::default()
                    },
                ),
                text(
                    at,
                    4.0,
                    Title {
                        stroke_width: 0.008,
                        stroke_color: rgb(0xff, 0x2e, 0xa6),
                        ..title("Thank You", "Pacifico", 0.13, 400.0, Color::WHITE)
                    },
                    Some(0.2),
                ),
            ],
            // Kang's three: Subscribe on red with white words, and
            // Like and Follow in cyan-blue words with a white edge.
            "subscribe-red-white" => subscribe(
                at,
                rgb(0xff, 0x2e, 0x2e),
                rgb(0xc1, 0x12, 0x1f),
                "SUBSCRIBE",
                None,
            ),
            "like-cyan" => vec![text(
                at,
                3.0,
                Title {
                    stroke_width: 0.012,
                    stroke_color: Color::WHITE,
                    shadow: false,
                    ..title("Like", "Montserrat", 0.14, 900.0, rgb(0x00, 0xc2, 0xff))
                },
                None,
            )],
            "follow-cyan" => vec![text(
                at,
                3.0,
                Title {
                    stroke_width: 0.012,
                    stroke_color: Color::WHITE,
                    shadow: false,
                    ..title("Follow", "Montserrat", 0.14, 900.0, rgb(0x00, 0xc2, 0xff))
                },
                None,
            )],
            _ => return,
        };
        let created = self.apply_making(Command::Batch { commands });
        if let Some(id) = created {
            self.selection = vec![id];
        }
    }
}
