// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors

//! The Loop page: a masked motion loop on the selected clip, the Visual
//! camera/colour controls, and the full-screen overlays.
//!
//! The loop itself is one effect package, `gaskan.loop-motion`, in the
//! clip's picture chain. Its parameters carry the whole setting - the
//! motion, the sliders, the mask shapes the Mask Objek tools drew, the
//! anchor and hold points, and the lamp points - so preview and export
//! read the same numbers and the project file keeps them. Editing writes
//! on the echo like every inspector gesture: Lihat loop hides the marks
//! and plays, Terapkan loop commits, Batalkan puts the echo back to the
//! last applied state.

use super::*;

/// The package the Loop page writes.
pub const LOOP_ID: &str = "gaskan.loop-motion";
/// The package the Visual section writes.
pub const VISUAL_ID: &str = "gaskan.visual";
/// The package the Overlay section lays down.
pub const OVERLAY_ID: &str = "gaskan.overlay";

/// The painted mask is a grid over the picture, 24 cells to a parameter
/// word, so any number of strokes fits.
const COLS: usize = 128;
const ROWS: usize = 72;
const WORDS: usize = COLS * ROWS / 24;
/// How many separate eyes the blink finds in a mask.
const MAX_EYES: usize = 4;
/// Shapes an older project may hold, read once into the grid.
const OLD_SHAPES: usize = 64;
/// How many lamp points the package's parameters hold.
const MAX_LAMPS: usize = 24;
/// How many objects one clip can move, each its own loop effect.
const MAX_OBJECTS: usize = 6;
/// How many hold points the package's parameters hold: every click
/// of the Jangkar tool adds one, up to this many.
const MAX_HOLDS: usize = 12;

/// One mask shape: kind 1 ellipse add, 2 box add, 3 ellipse subtract,
/// 4 box subtract; centre and size as percents of the picture.
#[derive(Clone, Copy, PartialEq, Debug)]
pub struct LoopShape {
    pub kind: i32,
    pub x: f64,
    pub y: f64,
    pub w: f64,
    pub h: f64,
}

/// The painted area: empty while nothing has been painted, which means
/// the whole picture.
#[derive(Clone, PartialEq, Debug, Default)]
pub struct LoopMask(Vec<u32>);

/// The middle of a cell, in percents of the picture.
fn cell_at(col: usize, row: usize) -> (f64, f64) {
    (
        (col as f64 + 0.5) * 100.0 / COLS as f64,
        (row as f64 + 0.5) * 100.0 / ROWS as f64,
    )
}

impl LoopMask {
    pub fn is_none(&self) -> bool {
        self.0.is_empty()
    }

    fn get(&self, col: usize, row: usize) -> bool {
        let at = row * COLS + col;
        self.0
            .get(at / 24)
            .is_some_and(|word| word >> (at % 24) & 1 == 1)
    }

    fn set(&mut self, col: usize, row: usize, on: bool) {
        if self.0.is_empty() {
            self.0 = vec![0; WORDS];
        }
        let at = row * COLS + col;
        if on {
            self.0[at / 24] |= 1 << (at % 24);
        } else {
            self.0[at / 24] &= !(1 << (at % 24));
        }
    }

    /// Paints or erases every cell whose middle `inside` accepts.
    fn fill(&mut self, on: bool, inside: impl Fn((f64, f64)) -> bool) {
        for row in 0..ROWS {
            for col in 0..COLS {
                if inside(cell_at(col, row)) {
                    self.set(col, row, on);
                }
            }
        }
    }

    fn add_shape(&mut self, shape: &LoopShape) {
        let (rx, ry) = ((shape.w / 2.0).max(0.4), (shape.h / 2.0).max(0.7));
        let ellipse = matches!(shape.kind, 1 | 3);
        self.fill(matches!(shape.kind, 1 | 2), |p| {
            let (x, y) = ((p.0 - shape.x) / rx, (p.1 - shape.y) / ry);
            if ellipse {
                x * x + y * y <= 1.0
            } else {
                x.abs() <= 1.0 && y.abs() <= 1.0
            }
        });
    }

    /// The closed outline, even-odd, so it follows any drawn shape.
    fn add_polygon(&mut self, points: &[(f64, f64)]) {
        self.fill(true, |p| {
            let mut inside = false;
            for i in 0..points.len() {
                let (a, b) = (points[i], points[(i + 1) % points.len()]);
                if (a.1 <= p.1) != (b.1 <= p.1)
                    && p.0 < a.0 + (p.1 - a.1) / (b.1 - a.1) * (b.0 - a.0)
                {
                    inside = !inside;
                }
            }
            inside
        });
    }

    /// The same area moved by `(dx, dy)` percents, in whole cells.
    fn shifted(&self, dx: f64, dy: f64) -> Self {
        if self.is_none() {
            return Self::default();
        }
        let dc = (dx * COLS as f64 / 100.0).round() as isize;
        let dr = (dy * ROWS as f64 / 100.0).round() as isize;
        let mut moved = Self(vec![0; WORDS]);
        for row in 0..ROWS {
            for col in 0..COLS {
                let (c, r) = (col as isize + dc, row as isize + dr);
                if self.get(col, row)
                    && (0..COLS as isize).contains(&c)
                    && (0..ROWS as isize).contains(&r)
                {
                    moved.set(c as usize, r as usize, true);
                }
            }
        }
        moved
    }

    /// Each separate painted patch as `(x, y, w, h)`, largest first.
    fn patches(&self) -> Vec<[f64; 4]> {
        let mut seen = vec![false; COLS * ROWS];
        let mut found: Vec<(usize, [f64; 4])> = Vec::new();
        for start in 0..COLS * ROWS {
            if seen[start] || !self.get(start % COLS, start / COLS) {
                continue;
            }
            seen[start] = true;
            let mut stack = vec![start];
            let (mut c0, mut c1, mut r0, mut r1, mut count) = (COLS, 0, ROWS, 0, 0);
            while let Some(at) = stack.pop() {
                let (col, row) = (at % COLS, at / COLS);
                (c0, c1) = (c0.min(col), c1.max(col));
                (r0, r1) = (r0.min(row), r1.max(row));
                count += 1;
                let near = [
                    (col > 0).then(|| at - 1),
                    (col + 1 < COLS).then(|| at + 1),
                    (row > 0).then(|| at - COLS),
                    (row + 1 < ROWS).then(|| at + COLS),
                ];
                for next in near.into_iter().flatten() {
                    if !seen[next] && self.get(next % COLS, next / COLS) {
                        seen[next] = true;
                        stack.push(next);
                    }
                }
            }
            let w = (c1 - c0 + 1) as f64 * 100.0 / COLS as f64;
            let h = (r1 - r0 + 1) as f64 * 100.0 / ROWS as f64;
            let x = c0 as f64 * 100.0 / COLS as f64 + w / 2.0;
            let y = r0 as f64 * 100.0 / ROWS as f64 + h / 2.0;
            found.push((count, [x, y, w, h]));
        }
        found.sort_by(|a, b| b.0.cmp(&a.0));
        found.into_iter().map(|(_, patch)| patch).collect()
    }

    /// The rectangle round everything painted, as `(x, y, w, h)`.
    fn bounds(&self) -> Option<[f64; 4]> {
        self.patches().into_iter().reduce(|a, b| {
            let left = (a[0] - a[2] / 2.0).min(b[0] - b[2] / 2.0);
            let right = (a[0] + a[2] / 2.0).max(b[0] + b[2] / 2.0);
            let top = (a[1] - a[3] / 2.0).min(b[1] - b[3] / 2.0);
            let bottom = (a[1] + a[3] / 2.0).max(b[1] + b[3] / 2.0);
            [
                (left + right) / 2.0,
                (top + bottom) / 2.0,
                right - left,
                bottom - top,
            ]
        })
    }

    /// Rectangles covering the painted cells, for drawing: runs along a
    /// row, joined downward where the next row repeats them.
    fn rects(&self) -> Vec<LoopShape> {
        let mut open: Vec<(usize, usize, usize)> = Vec::new();
        let mut done = Vec::new();
        for row in 0..=ROWS {
            let mut runs = Vec::new();
            let mut col = 0;
            while row < ROWS && col < COLS {
                if self.get(col, row) {
                    let from = col;
                    while col < COLS && self.get(col, row) {
                        col += 1;
                    }
                    runs.push((from, col));
                }
                col += 1;
            }
            open.retain(|&(from, to, top)| {
                let goes_on = runs.contains(&(from, to));
                if !goes_on {
                    done.push((from, to, top, row));
                }
                goes_on
            });
            for (from, to) in runs {
                if !open.iter().any(|o| (o.0, o.1) == (from, to)) {
                    open.push((from, to, row));
                }
            }
        }
        done.into_iter()
            .map(|(from, to, top, bottom)| {
                let w = (to - from) as f64 * 100.0 / COLS as f64;
                let h = (bottom - top) as f64 * 100.0 / ROWS as f64;
                LoopShape {
                    kind: 2,
                    x: from as f64 * 100.0 / COLS as f64 + w / 2.0,
                    y: top as f64 * 100.0 / ROWS as f64 + h / 2.0,
                    w,
                    h,
                }
            })
            .collect()
    }
}

/// The geometry the Mask Objek tools edit: shapes, lamp points, the
/// anchor (yellow) and up to twelve hold points (orange).
#[derive(Clone, PartialEq, Debug, Default)]
pub struct LoopGeometry {
    pub mask: LoopMask,
    pub lamps: Vec<(f64, f64)>,
    pub anchor: (f64, f64),
    pub holds: Vec<(f64, f64)>,
}

/// The Gerakan Loop sliders.
#[derive(Clone, Copy, PartialEq, Debug)]
pub struct LoopSettings {
    pub motion: i32,
    pub strength: f64,
    pub cycles: f64,
    pub speed: f64,
    pub direction: f64,
    pub feather: f64,
}

impl Default for LoopSettings {
    fn default() -> Self {
        Self {
            motion: 17, // Diam
            strength: 40.0,
            cycles: 3.0,
            speed: 100.0,
            direction: 0.0,
            feather: 20.0,
        }
    }
}

/// One object of the clip: its own mask, motion and history.
#[derive(Clone, Debug)]
pub struct LoopObject {
    pub geometry: LoopGeometry,
    pub settings: LoopSettings,
    undo: Vec<LoopGeometry>,
    redo: Vec<LoopGeometry>,
}

impl Default for LoopObject {
    fn default() -> Self {
        Self::new(
            LoopGeometry {
                anchor: (50.0, 100.0),
                ..LoopGeometry::default()
            },
            LoopSettings::default(),
        )
    }
}

impl LoopObject {
    fn new(geometry: LoopGeometry, settings: LoopSettings) -> Self {
        Self {
            geometry,
            settings,
            undo: Vec::new(),
            redo: Vec::new(),
        }
    }
}

/// A pointer gesture in flight on the preview.
#[derive(Clone, Debug)]
enum LoopDrag {
    /// Kursor: moving everything, from the last point.
    Move { last: (f64, f64), moved: bool },
    /// Laso / Seleksi otomatis: the outline's points so far.
    Outline { points: Vec<(f64, f64)> },
    /// Kuas / Penghapus: the stroke's points so far.
    Stroke {
        points: Vec<(f64, f64)>,
        erase: bool,
    },
    /// Kotak / Elips: the corner the drag started from.
    Box { from: (f64, f64), ellipse: bool },
}

/// The Loop page's state. The document holds the applied loop; this is
/// the working copy the page and the preview overlay draw.
pub struct LoopState {
    /// The Loop page is up: the preview overlay takes the pointer.
    pub active: bool,
    /// The Mask Objek tool: 0 kursor, 1 seleksi otomatis, 2 laso,
    /// 3 kuas, 4 penghapus, 5 kotak, 6 elips, 7 titik lampu, 8 jangkar.
    pub tool: i32,
    pub geometry: LoopGeometry,
    pub settings: LoopSettings,
    /// Ukuran kuas, percent of the picture's width.
    pub brush: f64,
    /// Lihat mask: the light-blue area shows.
    pub show_mask: bool,
    /// Lihat loop: marks hidden, the result playing.
    pub previewing: bool,
    /// Bumped by Pas layar; the preview fits itself when it changes.
    pub fit_token: i32,
    /// The clip the working copy belongs to.
    clip: Option<String>,
    /// Every object's last applied geometry and settings, for
    /// Batalkan; empty when nothing was applied.
    applied: Vec<(LoopGeometry, LoopSettings)>,
    /// All the objects. The one being edited lives in the fields
    /// above, and its slot here is brought up to date on write.
    pub objects: Vec<LoopObject>,
    pub object: usize,
    undo: Vec<LoopGeometry>,
    redo: Vec<LoopGeometry>,
    drag: Option<LoopDrag>,
    /// Visual section.
    pub visual_camera: i32,
    pub visual_amount: f64,
    pub visual_brightness: f64,
    pub visual_contrast: f64,
    pub visual_vignette: f64,
    /// Overlay section.
    pub overlay_kind: i32,
    pub overlay_intensity: f64,
    pub overlay_speed: f64,
}

impl Default for LoopState {
    fn default() -> Self {
        Self {
            active: false,
            tool: 6,
            geometry: LoopGeometry {
                mask: LoopMask::default(),
                lamps: Vec::new(),
                anchor: (50.0, 100.0),
                holds: Vec::new(),
            },
            settings: LoopSettings::default(),
            brush: 12.0,
            show_mask: true,
            previewing: false,
            fit_token: 0,
            clip: None,
            applied: Vec::new(),
            objects: vec![LoopObject::default()],
            object: 0,
            undo: Vec::new(),
            redo: Vec::new(),
            drag: None,
            visual_camera: 0,
            visual_amount: 50.0,
            visual_brightness: 0.0,
            visual_contrast: 0.0,
            visual_vignette: 0.0,
            overlay_kind: 0,
            overlay_intensity: 50.0,
            overlay_speed: 100.0,
        }
    }
}

fn clamp_pct(value: f64) -> f64 {
    value.clamp(0.0, 100.0)
}

impl Studio {
    /// The Loop page came up or went away.
    pub fn loop_page_shown(&mut self, shown: bool) {
        self.loop_state.active = shown;
        if shown {
            self.loop_load();
        } else {
            self.loop_state.previewing = false;
            self.loop_state.drag = None;
        }
    }

    /// The clip the Loop page works on: the sole selection, when it is a
    /// picture.
    fn loop_clip(&self) -> Option<String> {
        let id = self.sole_selection()?;
        let clip = self.clip(&id)?;
        matches!(
            self.kind(clip),
            Kind::Video | Kind::Image | Kind::Text | Kind::Shape | Kind::Layer
        )
        .then_some(id)
    }

    /// Reads the working copy from the selected clip's loop effect, or
    /// starts a fresh one when the clip has none.
    fn loop_load(&mut self) {
        let clip = self.loop_clip();
        if clip == self.loop_state.clip {
            return;
        }
        self.loop_state.clip = clip.clone();
        let found: Vec<(LoopGeometry, LoopSettings)> = clip
            .as_deref()
            .and_then(|id| self.clip(id))
            .map(|item| {
                doc_view::chain_owned(&item.effects)
                    .into_iter()
                    .filter(|effect| effect.package == LOOP_ID)
                    .take(MAX_OBJECTS)
                    .map(|effect| read_loop(&effect))
                    .collect()
            })
            .unwrap_or_default();
        let many = found.len() > 1;
        let state = &mut self.loop_state;
        state.objects = found
            .into_iter()
            .map(|(geometry, mut settings)| {
                // An object waiting for its mask was written still.
                if many && geometry.mask.is_none() && settings.strength == 0.0 {
                    settings.strength = LoopSettings::default().strength;
                }
                LoopObject::new(geometry, settings)
            })
            .collect();
        state.applied = state
            .objects
            .iter()
            .map(|object| (object.geometry.clone(), object.settings))
            .collect();
        if state.objects.is_empty() {
            state.objects.push(LoopObject::default());
        }
        state.object = 0;
        self.loop_show_object(0);
    }

    /// Brings the edited object's slot up to date.
    fn loop_park(&mut self) {
        let state = &mut self.loop_state;
        if let Some(slot) = state.objects.get_mut(state.object) {
            slot.geometry = state.geometry.clone();
            slot.settings = state.settings;
            slot.undo = state.undo.clone();
            slot.redo = state.redo.clone();
        }
    }

    /// Takes one object into the edited fields.
    fn loop_show_object(&mut self, index: usize) {
        let state = &mut self.loop_state;
        let Some(object) = state.objects.get(index).cloned() else {
            return;
        };
        state.object = index;
        state.geometry = object.geometry;
        state.settings = object.settings;
        state.undo = object.undo;
        state.redo = object.redo;
        state.drag = None;
    }

    /// Whether the page has a clip to work on, for the panel's note.
    pub fn loop_has_clip(&self) -> bool {
        self.loop_clip().is_some()
    }

    pub fn loop_tool(&mut self, tool: i32) {
        self.loop_load();
        self.loop_state.tool = tool.clamp(0, 8);
        self.loop_state.previewing = false;
    }

    pub fn loop_motion(&mut self, motion: i32) {
        self.loop_load();
        self.loop_state.settings.motion = motion.clamp(0, 18);
        self.loop_write();
    }

    /// One slider of the page, by key.
    pub fn loop_set(&mut self, key: &str, value: f32) {
        let value = f64::from(value);
        let state = &mut self.loop_state;
        match key {
            "strength" => state.settings.strength = value.clamp(0.0, 100.0),
            "cycles" => state.settings.cycles = value.clamp(1.0, 12.0),
            "speed" => state.settings.speed = value.clamp(0.0, 300.0),
            "direction" => state.settings.direction = value.clamp(0.0, 360.0),
            "feather" => state.settings.feather = value.clamp(0.0, 100.0),
            "brush" => {
                state.brush = value.clamp(2.0, 40.0);
                return;
            }
            "visual-amount" => {
                state.visual_amount = value.clamp(0.0, 100.0);
                return;
            }
            "visual-brightness" => {
                state.visual_brightness = value.clamp(-100.0, 100.0);
                return;
            }
            "visual-contrast" => {
                state.visual_contrast = value.clamp(-100.0, 100.0);
                return;
            }
            "visual-vignette" => {
                state.visual_vignette = value.clamp(0.0, 100.0);
                return;
            }
            "overlay-intensity" => {
                state.overlay_intensity = value.clamp(0.0, 100.0);
                return;
            }
            "overlay-speed" => {
                state.overlay_speed = value.clamp(0.0, 300.0);
                return;
            }
            _ => return,
        }
        self.loop_write();
    }

    /// Posisi jangkar's quick picks: 0 bawah, 1 atas, 2 kiri, 3 kanan,
    /// 4 tengah.
    pub fn loop_anchor_preset(&mut self, preset: i32) {
        let geometry = &self.loop_state.geometry;
        let [cx, cy, bw, bh] = geometry.mask.bounds().unwrap_or([50.0, 50.0, 50.0, 50.0]);
        let (w, h) = (bw / 2.0, bh / 2.0);
        self.loop_push_undo();
        self.loop_state.geometry.anchor = match preset {
            1 => (cx, clamp_pct(cy - h)),
            2 => (clamp_pct(cx - w), cy),
            3 => (clamp_pct(cx + w), cy),
            4 => (cx, cy),
            _ => (cx, clamp_pct(cy + h)),
        };
        self.loop_write();
    }

    fn loop_push_undo(&mut self) {
        self.loop_state.undo.push(self.loop_state.geometry.clone());
        if self.loop_state.undo.len() > 60 {
            self.loop_state.undo.remove(0);
        }
        self.loop_state.redo.clear();
    }

    /// The selected clip's footprint: where its fitted picture lands
    /// in the output frame. The loop shader works in the picture's
    /// own percents, so a click on the stage - a frame percent -
    /// must be carried into the picture before it is stored, or the
    /// point lands beside the thing clicked whenever the picture
    /// does not fill the frame (a 16:9 still in a 9:16 edit, a
    /// scaled or turned clip). That was Kang's "titik meleset".
    fn loop_footprint(&self) -> Option<Footprint> {
        let id = self.loop_clip()?;
        let clip = self.clip(&id)?;
        Some(self.footprint(clip))
    }

    /// A stage fraction as picture percents, unclamped: the inverse
    /// of the footprint, turn undone first.
    fn loop_from_stage(&self, x: f64, y: f64) -> (f64, f64) {
        let Some(footprint) = self.loop_footprint() else {
            return (x * 100.0, y * 100.0);
        };
        let (width, height) = self.output_size();
        let (width, height) = (f64::from(width.max(1)), f64::from(height.max(1)));
        let dx = (x - footprint.cx) * width;
        let dy = (y - footprint.cy) * height;
        let (sin, cos) = footprint.rotation.to_radians().sin_cos();
        let along = dx * cos + dy * sin;
        let down = -dx * sin + dy * cos;
        (
            (along / (footprint.w * width).max(1e-6) + 0.5) * 100.0,
            (down / (footprint.h * height).max(1e-6) + 0.5) * 100.0,
        )
    }

    /// A picture percent as a stage percent, for the overlay: the
    /// footprint applied, so a stored point is drawn where the
    /// shader holds it.
    fn loop_to_stage(&self, point: (f64, f64)) -> (f64, f64) {
        let Some(footprint) = self.loop_footprint() else {
            return point;
        };
        let (width, height) = self.output_size();
        let (width, height) = (f64::from(width.max(1)), f64::from(height.max(1)));
        let along = (point.0 / 100.0 - 0.5) * footprint.w * width;
        let down = (point.1 / 100.0 - 0.5) * footprint.h * height;
        let (sin, cos) = footprint.rotation.to_radians().sin_cos();
        (
            (footprint.cx + (along * cos - down * sin) / width) * 100.0,
            (footprint.cy + (along * sin + down * cos) / height) * 100.0,
        )
    }

    /// A mask shape carried to the stage for drawing: centre through
    /// the footprint, size scaled by it. A turned picture's ellipse
    /// is drawn unturned; the centre, which is what a click aims
    /// at, is exact either way.
    fn loop_shape_on_stage(&self, shape: &LoopShape) -> LoopShape {
        let (x, y) = self.loop_to_stage((shape.x, shape.y));
        let (w, h) = self
            .loop_footprint()
            .map_or((shape.w, shape.h), |footprint| {
                (shape.w * footprint.w, shape.h * footprint.h)
            });
        LoopShape {
            kind: shape.kind,
            x,
            y,
            w,
            h,
        }
    }

    /// A pointer event on the preview overlay. `x`/`y` are stage
    /// fractions; the geometry is stored in picture percents.
    /// `kind`: 0 down, 1 drag, 2 up.
    pub fn loop_pointer(&mut self, kind: i32, x: f32, y: f32) {
        if !self.loop_state.active || self.loop_state.previewing {
            return;
        }
        if kind == 0 {
            // The selection may have moved to another clip while the
            // page stayed open.
            self.loop_load();
        }
        let raw = self.loop_from_stage(f64::from(x), f64::from(y));
        // A lamp or anchor click outside the picture itself - in
        // the letterbox beside it - places nothing, rather than a
        // point clamped to the picture's edge.
        let outside = !(0.0..=100.0).contains(&raw.0) || !(0.0..=100.0).contains(&raw.1);
        if kind == 0 && matches!(self.loop_state.tool, 7 | 8) && outside {
            return;
        }
        let point = (clamp_pct(raw.0), clamp_pct(raw.1));
        match kind {
            0 => self.loop_down(point),
            1 => self.loop_drag(point),
            _ => self.loop_up(point),
        }
    }

    fn loop_down(&mut self, point: (f64, f64)) {
        if self.loop_clip().is_none() {
            self.notify(&t("loop.selectClipFirst"), true);
            return;
        }
        match self.loop_state.tool {
            0 => {
                self.loop_state.drag = Some(LoopDrag::Move {
                    last: point,
                    moved: false,
                });
            }
            1 | 2 => {
                self.loop_state.drag = Some(LoopDrag::Outline {
                    points: vec![point],
                });
            }
            3 | 4 => {
                self.loop_state.drag = Some(LoopDrag::Stroke {
                    points: vec![point],
                    erase: self.loop_state.tool == 4,
                });
            }
            5 | 6 => {
                self.loop_state.drag = Some(LoopDrag::Box {
                    from: point,
                    ellipse: self.loop_state.tool == 6,
                });
            }
            7 => {
                self.loop_push_undo();
                let lamps = &mut self.loop_state.geometry.lamps;
                if let Some(at) = lamps.iter().position(|lamp| dist(*lamp, point) < 1.5) {
                    lamps.remove(at);
                } else if lamps.len() < MAX_LAMPS {
                    lamps.push(point);
                } else {
                    self.notify(&t("loop.lampsFull"), true);
                }
                self.loop_write();
            }
            8 => {
                self.loop_push_undo();
                // Jangkar, as Kang asked: the point lands exactly
                // where the mouse clicked, and every click adds a
                // new hold point - up to twelve - without clearing
                // the ones already there. The first click also sets
                // the yellow anchor the sway turns around; the hold
                // points lock their patch still. Clicking a point
                // that is already there takes that one off, the way
                // the lamp tool does.
                if self.loop_state.geometry.holds.is_empty() {
                    self.loop_state.geometry.anchor = point;
                }
                let holds = &mut self.loop_state.geometry.holds;
                if let Some(at) = holds.iter().position(|hold| dist(*hold, point) < 1.5) {
                    holds.remove(at);
                } else if holds.len() < MAX_HOLDS {
                    holds.push(point);
                } else {
                    self.notify(&t("loop.holdsFull"), true);
                }
                self.loop_write();
            }
            _ => {}
        }
    }

    fn loop_drag(&mut self, point: (f64, f64)) {
        if let Some(LoopDrag::Move { last, moved: false }) = &self.loop_state.drag
            && *last != point
        {
            self.loop_push_undo();
        }
        match &mut self.loop_state.drag {
            Some(LoopDrag::Move { last, moved }) => {
                if *last == point {
                    return;
                }
                *moved = true;
                let mut delta = (point.0 - last.0, point.1 - last.1);
                let geometry = &mut self.loop_state.geometry;
                if !geometry.mask.is_none() {
                    // The mask moves in whole cells; the points go with it,
                    // and what is left over waits for the next drag event.
                    let cell = (100.0 / COLS as f64, 100.0 / ROWS as f64);
                    delta = (
                        (delta.0 / cell.0).trunc() * cell.0,
                        (delta.1 / cell.1).trunc() * cell.1,
                    );
                    if delta == (0.0, 0.0) {
                        return;
                    }
                    geometry.mask = geometry.mask.shifted(delta.0, delta.1);
                }
                *last = (last.0 + delta.0, last.1 + delta.1);
                for lamp in &mut geometry.lamps {
                    lamp.0 = clamp_pct(lamp.0 + delta.0);
                    lamp.1 = clamp_pct(lamp.1 + delta.1);
                }
                geometry.anchor.0 = clamp_pct(geometry.anchor.0 + delta.0);
                geometry.anchor.1 = clamp_pct(geometry.anchor.1 + delta.1);
                for hold in &mut geometry.holds {
                    hold.0 = clamp_pct(hold.0 + delta.0);
                    hold.1 = clamp_pct(hold.1 + delta.1);
                }
                self.loop_write();
            }
            Some(LoopDrag::Outline { points }) | Some(LoopDrag::Stroke { points, .. }) => {
                if points.last().is_none_or(|last| dist(*last, point) > 1.0) {
                    points.push(point);
                }
                self.request_preview();
            }
            Some(LoopDrag::Box { .. }) => {
                self.request_preview();
            }
            None => {}
        }
        // The in-flight outline/box is drawn from `loop_overlay_path`,
        // which reads the drag; a publish carries it to the window.
        self.loop_drag_point = Some(point);
    }

    fn loop_up(&mut self, point: (f64, f64)) {
        let Some(drag) = self.loop_state.drag.take() else {
            return;
        };
        self.loop_drag_point = None;
        match drag {
            LoopDrag::Move { moved, .. } => {
                if moved {
                    self.loop_write();
                }
            }
            LoopDrag::Outline { points } => {
                if points.len() < 3 {
                    return;
                }
                // Laso follows the drawn outline. Seleksi otomatis stays one
                // ellipse around it: there is no colour separation yet.
                self.loop_push_undo();
                if self.loop_state.tool == 2 {
                    self.loop_state.geometry.mask.add_polygon(&points);
                } else {
                    let ellipse = fitted_ellipse(&points);
                    self.loop_state.geometry.mask.add_shape(&ellipse);
                }
                self.loop_write();
            }
            LoopDrag::Stroke { points, erase } => {
                self.loop_stroke(&points, erase);
            }
            LoopDrag::Box { from, ellipse } => {
                let w = (point.0 - from.0).abs();
                let h = (point.1 - from.1).abs();
                if w < 2.0 || h < 2.0 {
                    return;
                }
                self.loop_push_undo();
                self.loop_add_shape(LoopShape {
                    kind: if ellipse { 1 } else { 2 },
                    x: (from.0 + point.0) / 2.0,
                    y: (from.1 + point.1) / 2.0,
                    w,
                    h,
                });
                self.loop_write();
            }
        }
    }

    /// One Kuas or Penghapus stroke. The eraser also takes off the
    /// Jangkar and lamp points it passes over. A stroke uses only as
    /// many shapes as its length needs, so later strokes still fit.
    fn loop_stroke(&mut self, points: &[(f64, f64)], erase: bool) {
        let brush = self.loop_state.brush;
        let tall = brush * self.loop_picture_aspect();
        let before = self.loop_state.geometry.clone();
        let geometry = &mut self.loop_state.geometry;
        let mut removed = false;
        if erase {
            let aspect_y = brush / tall.max(1e-6);
            let hit = |mark: (f64, f64)| {
                let scaled = (mark.0, mark.1 * aspect_y);
                let path: Vec<(f64, f64)> = points.iter().map(|p| (p.0, p.1 * aspect_y)).collect();
                path.iter().any(|p| dist(*p, scaled) <= brush / 2.0)
                    || path
                        .windows(2)
                        .any(|pair| segment_dist(scaled, pair[0], pair[1]) <= brush / 2.0)
            };
            let count = geometry.holds.len() + geometry.lamps.len();
            geometry.holds.retain(|mark| !hit(*mark));
            geometry.lamps.retain(|mark| !hit(*mark));
            removed = count != geometry.holds.len() + geometry.lamps.len();
        }
        // With no mask painted, erasing a point must not also punch a
        // hole in the whole-picture mask.
        if !erase || !geometry.mask.is_none() || !removed {
            if erase && geometry.mask.is_none() {
                geometry.mask.fill(true, |_| true);
            }
            // Distances in percents of the width, so a dab is round.
            let squash = brush / tall.max(1e-6);
            let path: Vec<(f64, f64)> = points.iter().map(|p| (p.0, p.1 * squash)).collect();
            let radius = (brush / 2.0).max(0.8);
            geometry.mask.fill(!erase, |p| {
                let p = (p.0, p.1 * squash);
                path.iter().any(|at| dist(*at, p) <= radius)
                    || path
                        .windows(2)
                        .any(|pair| segment_dist(p, pair[0], pair[1]) <= radius)
            });
        }
        if self.loop_state.geometry != before {
            self.loop_state.undo.push(before);
            if self.loop_state.undo.len() > 60 {
                self.loop_state.undo.remove(0);
            }
            self.loop_state.redo.clear();
            self.loop_write();
        }
    }

    /// Width over height of the picture as placed, so a brush dab is
    /// round on screen.
    fn loop_picture_aspect(&self) -> f64 {
        let (width, height) = self.output_size();
        let (width, height) = (f64::from(width.max(1)), f64::from(height.max(1)));
        self.loop_footprint().map_or(width / height, |footprint| {
            (footprint.w * width) / (footprint.h * height).max(1e-6)
        })
    }

    fn loop_add_shape(&mut self, shape: LoopShape) {
        self.loop_state.geometry.mask.add_shape(&shape);
    }

    /// The page's buttons, by name.
    pub fn loop_action(&mut self, action: &str) {
        match action {
            "object-add" => {
                self.loop_load();
                if self.loop_clip().is_none() || self.loop_state.objects.len() >= MAX_OBJECTS {
                    return;
                }
                self.loop_park();
                self.loop_state.objects.push(LoopObject::default());
                self.loop_show_object(self.loop_state.objects.len() - 1);
                self.loop_state.previewing = false;
                self.loop_write();
            }
            "object-remove" => {
                if self.loop_state.objects.len() > 1 {
                    let index = self.loop_state.object;
                    self.loop_state.objects.remove(index);
                    self.loop_show_object(index.min(self.loop_state.objects.len() - 1));
                    self.loop_state.previewing = false;
                    self.loop_write();
                }
            }
            name if name.starts_with("object-") => {
                if let Ok(index) = name["object-".len()..].parse::<usize>()
                    && index < self.loop_state.objects.len()
                    && index != self.loop_state.object
                {
                    self.loop_park();
                    self.loop_show_object(index);
                    self.loop_state.previewing = false;
                }
            }
            "undo" => {
                if let Some(geometry) = self.loop_state.undo.pop() {
                    let current = std::mem::replace(&mut self.loop_state.geometry, geometry);
                    self.loop_state.redo.push(current);
                    self.loop_write();
                }
            }
            "redo" => {
                if let Some(geometry) = self.loop_state.redo.pop() {
                    let current = std::mem::replace(&mut self.loop_state.geometry, geometry);
                    self.loop_state.undo.push(current);
                    self.loop_write();
                }
            }
            "show-mask" => {
                self.loop_state.show_mask = !self.loop_state.show_mask;
            }
            "fit" => {
                self.loop_state.fit_token += 1;
            }
            "clear" => {
                self.loop_push_undo();
                self.loop_state.geometry.mask = LoopMask::default();
                self.loop_state.geometry.lamps.clear();
                self.loop_state.geometry.holds.clear();
                self.loop_state.geometry.anchor = (50.0, 100.0);
                self.loop_write();
            }
            "preview" => {
                // Lihat loop: marks away, the result playing.
                self.loop_state.previewing = !self.loop_state.previewing;
                if self.loop_state.previewing && !self.playing {
                    self.play_toggle();
                }
                self.request_preview();
            }
            "apply" => {
                // Terapkan loop: the echo becomes the document.
                self.loop_write();
                self.commit_targets = self.loop_clip().into_iter().collect();
                self.flush_commit();
                self.clip_commit();
                self.flush_commit();
                self.loop_park();
                self.loop_state.applied = self
                    .loop_state
                    .objects
                    .iter()
                    .map(|object| (object.geometry.clone(), object.settings))
                    .collect();
                self.loop_state.previewing = false;
                self.notify(&t("loop.applied"), false);
            }
            "cancel" => {
                // Batalkan: every object back to what was last applied.
                let applied = self.loop_state.applied.clone();
                let index = self.loop_state.object;
                self.loop_state.objects = applied
                    .iter()
                    .map(|(geometry, settings)| LoopObject::new(geometry.clone(), *settings))
                    .collect();
                if applied.is_empty() {
                    self.loop_state.objects.push(LoopObject::default());
                }
                self.loop_show_object(index.min(self.loop_state.objects.len() - 1));
                self.loop_state.previewing = false;
                if applied.is_empty() {
                    self.loop_discard();
                } else {
                    self.loop_write();
                }
            }
            "visual-camera" => {}
            "visual-apply" => self.visual_apply(),
            "overlay-apply" => self.overlay_apply(),
            _ => {}
        }
    }

    pub fn loop_visual_camera(&mut self, camera: i32) {
        self.loop_state.visual_camera = camera.clamp(0, 3);
    }

    pub fn loop_overlay_kind(&mut self, kind: i32) {
        self.loop_state.overlay_kind = kind.clamp(0, 2);
    }

    /// Writes every object onto the echo: one loop effect each in the
    /// selected clip's chain, in object order.
    fn loop_write(&mut self) {
        let Some(id) = self.loop_clip() else {
            return;
        };
        self.loop_state.clip = Some(id.clone());
        self.loop_park();
        let mut objects: Vec<(LoopGeometry, LoopSettings)> = self
            .loop_state
            .objects
            .iter()
            .map(|object| (object.geometry.clone(), object.settings))
            .collect();
        // With several objects, one with no mask would move the whole
        // picture, the other objects too: it stays still until painted.
        if objects.len() > 1 {
            for (geometry, settings) in &mut objects {
                if geometry.mask.is_none() {
                    settings.strength = 0.0;
                }
            }
        }
        self.commit_targets = vec![id.clone()];
        self.begin_echo();
        self.echo_edit(&id, |clip| {
            let is_loop = |entry: &_| {
                concat_doc::model::Entry::known(entry)
                    .is_some_and(|e: &Effect| e.package == LOOP_ID)
            };
            let held = clip.effects.iter().filter(|entry| is_loop(entry)).count();
            for _ in held..objects.len() {
                clip.effects
                    .push(concat_doc::model::Entry::Known(doc_view::new_effect(
                        LOOP_ID,
                    )));
            }
            let mut seen = 0;
            clip.effects.retain(|entry| {
                if is_loop(entry) {
                    seen += 1;
                    seen <= objects.len()
                } else {
                    true
                }
            });
            let chain = clip
                .effects
                .iter_mut()
                .filter_map(concat_doc::model::Entry::known_mut)
                .filter(|effect| effect.package == LOOP_ID);
            for (effect, (geometry, settings)) in chain.zip(&objects) {
                write_loop(effect, geometry, settings);
            }
        });
        self.request_preview();
    }

    /// Batalkan on a clip with no applied loop: the effect comes off,
    /// rather than staying with defaults that move the whole picture.
    fn loop_discard(&mut self) {
        let Some(id) = self.loop_clip() else {
            return;
        };
        self.commit_targets = vec![id.clone()];
        self.begin_echo();
        self.echo_edit(&id, |clip| {
            clip.effects.retain(|entry| {
                concat_doc::model::Entry::known(entry).is_none_or(|e| e.package != LOOP_ID)
            });
        });
        self.request_preview();
    }

    /// Visual: the camera/colour package on the selected clip.
    fn visual_apply(&mut self) {
        let Some(id) = self.loop_clip() else {
            self.notify(&t("loop.selectClipFirst"), true);
            return;
        };
        let state = &self.loop_state;
        let params = [
            ("camera", f64::from(state.visual_camera)),
            ("amount", state.visual_amount),
            ("brightness", state.visual_brightness),
            ("contrast", state.visual_contrast),
            ("vignette", state.visual_vignette),
        ];
        self.commit_targets = vec![id.clone()];
        self.begin_echo();
        self.echo_edit(&id, |clip| {
            upsert_effect(clip, VISUAL_ID, &params);
        });
        self.clip_commit();
        self.flush_commit();
        self.notify(&t("loop.visualApplied"), false);
    }

    /// Overlay: a full-screen particle layer at the playhead.
    fn overlay_apply(&mut self) {
        let label = match self.loop_state.overlay_kind {
            1 => t("loop.overlayRain"),
            2 => t("loop.overlayGoldDust"),
            _ => t("loop.overlaySnow"),
        };
        let params = [
            ("kind_overlay", f64::from(self.loop_state.overlay_kind)),
            ("amount", self.loop_state.overlay_intensity),
            ("speed", self.loop_state.overlay_speed),
        ];
        self.place_filter_layer(OVERLAY_ID, &label);
        // The layer just laid is selected; its parameters are the panel's.
        if let Some(id) = self.sole_selection() {
            self.commit_targets = vec![id.clone()];
            self.begin_echo();
            self.echo_edit(&id, |clip| {
                upsert_effect(clip, OVERLAY_ID, &params);
            });
            self.clip_commit();
            self.flush_commit();
        }
        self.notify(&t("loop.overlayApplied"), false);
    }

    /// The mask area as SVG path commands in a 1000x1000 viewbox, for
    /// the preview overlay's light-blue fill. Empty when Lihat mask is
    /// off or Lihat loop is playing.
    pub fn loop_mask_path(&self) -> String {
        if !self.loop_state.active || !self.loop_state.show_mask || self.loop_state.previewing {
            return String::new();
        }
        let mut path = String::new();
        for shape in self.loop_state.geometry.mask.rects() {
            path.push_str(&shape_path(&self.loop_shape_on_stage(&shape)));
        }
        // The gesture in flight, so the area is seen while it is drawn.
        match &self.loop_state.drag {
            Some(LoopDrag::Stroke {
                points,
                erase: false,
            }) => {
                let tall = self.loop_state.brush * self.loop_picture_aspect();
                for at in points {
                    path.push_str(&shape_path(&self.loop_shape_on_stage(&LoopShape {
                        kind: 1,
                        x: at.0,
                        y: at.1,
                        w: self.loop_state.brush,
                        h: tall,
                    })));
                }
            }
            Some(LoopDrag::Outline { points }) => {
                if points.len() > 1 {
                    let first = self.loop_to_stage(points[0]);
                    path.push_str(&format!("M {:.0} {:.0} ", first.0 * 10.0, first.1 * 10.0));
                    for point in &points[1..] {
                        let at = self.loop_to_stage(*point);
                        path.push_str(&format!("L {:.0} {:.0} ", at.0 * 10.0, at.1 * 10.0));
                    }
                    path.push_str("Z ");
                }
            }
            Some(LoopDrag::Box { from, ellipse }) => {
                if let Some(at) = self.loop_drag_point {
                    path.push_str(&shape_path(&self.loop_shape_on_stage(&LoopShape {
                        kind: if *ellipse { 1 } else { 2 },
                        x: (from.0 + at.0) / 2.0,
                        y: (from.1 + at.1) / 2.0,
                        w: (at.0 - from.0).abs(),
                        h: (at.1 - from.1).abs(),
                    })));
                }
            }
            _ => {}
        }
        path
    }

    /// The hold points after the yellow anchor, drawn in orange.
    pub fn loop_holds_path(&self) -> String {
        if !self.loop_state.active || self.loop_state.previewing {
            return String::new();
        }
        let (width, height) = self.output_size();
        let aspect = f64::from(width.max(1)) / f64::from(height.max(1));
        let geometry = &self.loop_state.geometry;
        geometry
            .holds
            .iter()
            .filter(|hold| **hold != geometry.anchor)
            .map(|hold| {
                let (x, y) = self.loop_to_stage(*hold);
                shape_path(&LoopShape {
                    kind: 1,
                    x,
                    y,
                    w: 2.6 / aspect,
                    h: 2.6,
                })
            })
            .collect()
    }

    /// The erased areas, drawn apart from the mask so they show.
    pub fn loop_erase_path(&self) -> String {
        if !self.loop_state.active || !self.loop_state.show_mask || self.loop_state.previewing {
            return String::new();
        }
        // The eraser's stroke while it is drawn; what it took is simply
        // gone from the blue.
        let Some(LoopDrag::Stroke {
            points,
            erase: true,
        }) = &self.loop_state.drag
        else {
            return String::new();
        };
        let tall = self.loop_state.brush * self.loop_picture_aspect();
        points
            .iter()
            .map(|at| {
                shape_path(&self.loop_shape_on_stage(&LoopShape {
                    kind: 1,
                    x: at.0,
                    y: at.1,
                    w: self.loop_state.brush,
                    h: tall,
                }))
            })
            .collect()
    }

    /// The anchor, hold and lamp points as small circles, same viewbox.
    pub fn loop_points_path(&self) -> String {
        if !self.loop_state.active || self.loop_state.previewing {
            return String::new();
        }
        let geometry = &self.loop_state.geometry;
        let (width, height) = self.output_size();
        let aspect = f64::from(width.max(1)) / f64::from(height.max(1));
        let dot = |at: (f64, f64), radius: f64| {
            shape_path(&LoopShape {
                kind: 1,
                x: at.0,
                y: at.1,
                w: radius * 2.0 / aspect,
                h: radius * 2.0,
            })
        };
        let mut path = String::new();
        // The untouched default anchor is not a point the person placed.
        if geometry.anchor != (50.0, 100.0) {
            path.push_str(&dot(self.loop_to_stage(geometry.anchor), 1.6));
        }
        for lamp in &geometry.lamps {
            path.push_str(&dot(self.loop_to_stage(*lamp), 1.1));
        }
        path
    }
}

fn segment_dist(p: (f64, f64), a: (f64, f64), b: (f64, f64)) -> f64 {
    let (dx, dy) = (b.0 - a.0, b.1 - a.1);
    let along =
        (((p.0 - a.0) * dx + (p.1 - a.1) * dy) / (dx * dx + dy * dy).max(1e-9)).clamp(0.0, 1.0);
    dist(p, (a.0 + dx * along, a.1 + dy * along))
}

fn dist(a: (f64, f64), b: (f64, f64)) -> f64 {
    ((a.0 - b.0).powi(2) + (a.1 - b.1).powi(2)).sqrt()
}

/// The ellipse an outline bounds.
fn fitted_ellipse(points: &[(f64, f64)]) -> LoopShape {
    let (mut min_x, mut min_y) = (100.0_f64, 100.0_f64);
    let (mut max_x, mut max_y) = (0.0_f64, 0.0_f64);
    for point in points {
        min_x = min_x.min(point.0);
        min_y = min_y.min(point.1);
        max_x = max_x.max(point.0);
        max_y = max_y.max(point.1);
    }
    LoopShape {
        kind: 1,
        x: (min_x + max_x) / 2.0,
        y: (min_y + max_y) / 2.0,
        w: (max_x - min_x).max(4.0),
        h: (max_y - min_y).max(4.0),
    }
}

fn shape_path(shape: &LoopShape) -> String {
    let (cx, cy) = (shape.x * 10.0, shape.y * 10.0);
    let (rx, ry) = (shape.w * 5.0, shape.h * 5.0);
    if shape.kind == 2 || shape.kind == 4 {
        format!(
            "M {:.0} {:.0} L {:.0} {:.0} L {:.0} {:.0} L {:.0} {:.0} Z ",
            cx - rx,
            cy - ry,
            cx + rx,
            cy - ry,
            cx + rx,
            cy + ry,
            cx - rx,
            cy + ry
        )
    } else {
        // An ellipse as four cubic arcs.
        let k = 0.5523;
        format!(
            "M {:.0} {:.0} C {:.0} {:.0} {:.0} {:.0} {:.0} {:.0} \
             C {:.0} {:.0} {:.0} {:.0} {:.0} {:.0} \
             C {:.0} {:.0} {:.0} {:.0} {:.0} {:.0} \
             C {:.0} {:.0} {:.0} {:.0} {:.0} {:.0} Z ",
            cx + rx,
            cy,
            cx + rx,
            cy + ry * k,
            cx + rx * k,
            cy + ry,
            cx,
            cy + ry,
            cx - rx * k,
            cy + ry,
            cx - rx,
            cy + ry * k,
            cx - rx,
            cy,
            cx - rx,
            cy - ry * k,
            cx - rx * k,
            cy - ry,
            cx,
            cy - ry,
            cx + rx * k,
            cy - ry,
            cx + rx,
            cy - ry * k,
            cx + rx,
            cy
        )
    }
}

/// Creates or updates one package in a clip's picture chain.
fn upsert_effect(clip: &mut Item, package: &str, params: &[(&str, f64)]) {
    if !clip
        .effects
        .iter()
        .filter_map(concat_doc::model::Entry::known)
        .any(|effect| effect.package == package)
    {
        clip.effects
            .push(concat_doc::model::Entry::Known(doc_view::new_effect(
                package,
            )));
    }
    if let Some(effect) = clip
        .effects
        .iter_mut()
        .filter_map(concat_doc::model::Entry::known_mut)
        .find(|effect| effect.package == package)
    {
        for (key, value) in params {
            doc_view::set_param(effect, key, *value);
        }
    }
}

fn param(effect: &Effect, key: &str, fallback: f64) -> f64 {
    effect
        .params
        .get(key)
        .and_then(|param| param.value)
        .unwrap_or(fallback)
}

/// The working copy out of a loop effect's parameters.
fn read_loop(effect: &Effect) -> (LoopGeometry, LoopSettings) {
    let mut mask = LoopMask::default();
    if param(effect, "mask_on", 0.0) > 0.5 {
        mask.0 = (0..WORDS)
            .map(|i| param(effect, &format!("g{i}"), 0.0) as u32)
            .collect();
    } else if param(effect, "mask_v", 0.0) < 0.5 {
        // A project from before the painted mask: paint its shapes.
        let shapes: Vec<LoopShape> = (0..OLD_SHAPES)
            .filter_map(|i| {
                let kind = param(effect, &format!("m{i}_kind"), 0.0).round() as i32;
                (kind != 0).then(|| LoopShape {
                    kind,
                    x: param(effect, &format!("m{i}_x"), 50.0),
                    y: param(effect, &format!("m{i}_y"), 50.0),
                    w: param(effect, &format!("m{i}_w"), 40.0),
                    h: param(effect, &format!("m{i}_h"), 40.0),
                })
            })
            .collect();
        if !shapes.is_empty() {
            if !shapes.iter().any(|shape| matches!(shape.kind, 1 | 2)) {
                mask.fill(true, |_| true);
            }
            for shape in &shapes {
                mask.add_shape(shape);
            }
        }
    }
    let lamp_count = (param(effect, "lamp_count", 0.0).round() as usize).min(MAX_LAMPS);
    let lamps = (0..lamp_count)
        .map(|i| {
            (
                param(effect, &format!("lamp{i}_x"), 50.0),
                param(effect, &format!("lamp{i}_y"), 50.0),
            )
        })
        .collect();
    let hold_count = (param(effect, "hold_count", 0.0).round() as usize).min(MAX_HOLDS);
    let holds = (0..hold_count)
        .map(|i| {
            (
                param(effect, &format!("hold{i}_x"), 50.0),
                param(effect, &format!("hold{i}_y"), 50.0),
            )
        })
        .collect();
    (
        LoopGeometry {
            mask,
            lamps,
            anchor: (
                param(effect, "anchor_x", 50.0),
                param(effect, "anchor_y", 100.0),
            ),
            holds,
        },
        LoopSettings {
            motion: param(effect, "motion", 0.0).round() as i32,
            strength: param(effect, "strength", 40.0),
            cycles: param(effect, "cycles", 3.0),
            speed: param(effect, "speed", 100.0),
            direction: param(effect, "direction", 0.0),
            feather: param(effect, "feather", 20.0),
        },
    )
}

/// The working copy into a loop effect's parameters.
fn write_loop(effect: &mut Effect, geometry: &LoopGeometry, settings: &LoopSettings) {
    let set = |effect: &mut Effect, key: String, value: f64| {
        doc_view::set_param(effect, &key, value);
    };
    set(effect, "motion".into(), f64::from(settings.motion));
    set(effect, "strength".into(), settings.strength);
    set(effect, "cycles".into(), settings.cycles);
    set(effect, "speed".into(), settings.speed);
    set(effect, "direction".into(), settings.direction);
    set(effect, "feather".into(), settings.feather);
    set(effect, "anchor_x".into(), geometry.anchor.0);
    set(effect, "anchor_y".into(), geometry.anchor.1);
    let patches = geometry.mask.patches();
    let [cx, cy, _, _] = geometry.mask.bounds().unwrap_or([50.0, 50.0, 0.0, 0.0]);
    set(effect, "mask_v".into(), 1.0);
    set(
        effect,
        "mask_on".into(),
        f64::from(u8::from(!geometry.mask.is_none())),
    );
    set(effect, "mask_cx".into(), cx);
    set(effect, "mask_cy".into(), cy);
    for i in 0..MAX_EYES {
        let [x, y, w, h] = patches.get(i).copied().unwrap_or([0.0; 4]);
        for (key, value) in [("x", x), ("y", y), ("w", w), ("h", h)] {
            set(effect, format!("eye{i}_{key}"), value);
        }
    }
    for i in 0..WORDS {
        let word = geometry.mask.0.get(i).copied().unwrap_or(0);
        set(effect, format!("g{i}"), f64::from(word));
    }
    set(
        effect,
        "lamp_count".into(),
        geometry.lamps.len().min(MAX_LAMPS) as f64,
    );
    for i in 0..MAX_LAMPS {
        if let Some(lamp) = geometry.lamps.get(i) {
            set(effect, format!("lamp{i}_x"), lamp.0);
            set(effect, format!("lamp{i}_y"), lamp.1);
        }
    }
    set(
        effect,
        "hold_count".into(),
        geometry.holds.len().min(MAX_HOLDS) as f64,
    );
    for i in 0..MAX_HOLDS {
        if let Some(hold) = geometry.holds.get(i) {
            set(effect, format!("hold{i}_x"), hold.0);
            set(effect, format!("hold{i}_y"), hold.1);
        }
    }
}
