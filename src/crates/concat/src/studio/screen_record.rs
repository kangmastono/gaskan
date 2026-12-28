// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors
//! Record: the whole screen, through the bundled ffmpeg's gdigrab
//! input on Windows, as Kang asked. The button beside Import starts
//! it and stops it; the finished file lands in the bin through the
//! ordinary import, so it probes and appears like any other file.
//!
//! The picture only: gdigrab carries no sound, and a microphone
//! input would be a second device to choose and keep in step. The
//! encoder is MPEG-4, the one every ffmpeg build carries - the
//! bundled LGPL build has no libx264, and a recording that fails to
//! start over a missing encoder is worse than a larger file.

use std::io::Write;
use std::path::PathBuf;
use std::process::{Child, Command, Stdio};

use super::*;

/// A screen recording in flight: the ffmpeg child and its file.
pub struct ScreenRecording {
    child: Child,
    path: PathBuf,
}

/// The ffmpeg program beside this one, where the installer puts it;
/// on a developer's machine, whatever the path offers.
fn ffmpeg_program() -> PathBuf {
    if let Ok(exe) = std::env::current_exe()
        && let Some(folder) = exe.parent()
    {
        let beside = folder.join(if cfg!(windows) {
            "ffmpeg.exe"
        } else {
            "ffmpeg"
        });
        if beside.is_file() {
            return beside;
        }
    }
    PathBuf::from(if cfg!(windows) {
        "ffmpeg.exe"
    } else {
        "ffmpeg"
    })
}

impl Studio {
    /// The Record button: start capturing the whole screen, or stop
    /// the capture running and bring its file into the bin.
    pub fn toggle_screen_recording(&mut self) {
        if let Some(recording) = self.screen_recording.take() {
            self.finish_screen_recording(recording);
            return;
        }
        if !cfg!(windows) {
            self.notify(&t("mediaPane.recordWindowsOnly"), true);
            return;
        }
        let Some(project) = self
            .session
            .as_ref()
            .map(|session| PathBuf::from(session.path()))
        else {
            self.notify(&t("mediaPane.recordOpenProject"), true);
            return;
        };
        let stamp = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map(|since| since.as_millis())
            .unwrap_or_default();
        let folder = project.join("video");
        if let Err(error) = std::fs::create_dir_all(&folder) {
            self.notify(&tf("mediaPane.recordFailed", &[&error.to_string()]), true);
            return;
        }
        let path = folder.join(format!("screen-{stamp}.mp4"));
        // gdigrab's desktop is the whole screen, GASKAN's own window
        // included. The mouse is drawn, as a tutorial wants it.
        let child = Command::new(ffmpeg_program())
            .args([
                "-y",
                "-f",
                "gdigrab",
                "-framerate",
                "30",
                "-draw_mouse",
                "1",
                "-i",
                "desktop",
                "-c:v",
                "mpeg4",
                "-q:v",
                "3",
                "-pix_fmt",
                "yuv420p",
            ])
            .arg(&path)
            .stdin(Stdio::piped())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .spawn();
        match child {
            Ok(child) => {
                self.screen_recording = Some(ScreenRecording { child, path });
                self.notify(&t("mediaPane.recordingScreen"), false);
            }
            Err(error) => {
                self.notify(&tf("mediaPane.recordFailed", &[&error.to_string()]), true);
            }
        }
    }

    /// Stop ffmpeg the way it asks to be stopped - `q` on its stdin,
    /// so the file's index is written - then import what it made.
    fn finish_screen_recording(&mut self, mut recording: ScreenRecording) {
        if let Some(stdin) = recording.child.stdin.as_mut() {
            let _ = stdin.write_all(b"q");
            let _ = stdin.flush();
        }
        // A wedged capture must not wedge the window with it.
        let mut waited = 0;
        loop {
            match recording.child.try_wait() {
                Ok(Some(_)) => break,
                Ok(None) if waited < 50 => {
                    std::thread::sleep(std::time::Duration::from_millis(100));
                    waited += 1;
                }
                _ => {
                    let _ = recording.child.kill();
                    let _ = recording.child.wait();
                    break;
                }
            }
        }
        if recording.path.is_file()
            && std::fs::metadata(&recording.path)
                .map(|meta| meta.len() > 0)
                .unwrap_or(false)
        {
            self.notify(&t("mediaPane.recordingSaved"), false);
            self.handle(crate::panes::Msg::Media(
                crate::panes::media_bin::MediaMsg::Import(vec![recording.path]),
            ));
        } else {
            self.notify(&t("mediaPane.recordFailedEmpty"), true);
        }
    }
}
