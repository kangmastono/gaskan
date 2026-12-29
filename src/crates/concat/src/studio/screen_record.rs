// SPDX-License-Identifier: AGPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Gaskan Bro contributors
//! Record: the whole screen, through the bundled ffmpeg's gdigrab
//! input on Windows, as Kang asked. The button beside Import starts
//! it and stops it; the finished file lands in the bin through the
//! ordinary import, so it probes and appears like any other file.
//!
//! Sound is the first microphone DirectShow lists; if it will not open,
//! the screen is recorded silently and the person is told. The video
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

/// ffmpeg without a console window flashing up.
fn quiet_ffmpeg() -> Command {
    let mut command = Command::new(ffmpeg_program());
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        const CREATE_NO_WINDOW: u32 = 0x0800_0000;
        command.creation_flags(CREATE_NO_WINDOW);
    }
    command
}

/// The first sound input in ffmpeg's DirectShow listing.
fn first_microphone() -> Option<String> {
    let output = quiet_ffmpeg()
        .args([
            "-hide_banner",
            "-list_devices",
            "true",
            "-f",
            "dshow",
            "-i",
            "dummy",
        ])
        .output()
        .ok()?;
    String::from_utf8_lossy(&output.stderr)
        .lines()
        .filter(|line| line.trim_end().ends_with("(audio)"))
        .find_map(|line| line.split('"').nth(1).map(str::to_owned))
}

/// gdigrab's desktop is the whole screen, GASKAN's own window included,
/// with the mouse drawn, as a tutorial wants it.
fn start_capture(
    path: &std::path::Path,
    log: &std::path::Path,
    microphone: Option<&str>,
) -> std::io::Result<Child> {
    let mut command = quiet_ffmpeg();
    command.args([
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-thread_queue_size",
        "1024",
        "-f",
        "gdigrab",
        "-framerate",
        "30",
        "-draw_mouse",
        "1",
        "-i",
        "desktop",
    ]);
    if let Some(name) = microphone {
        command
            .args(["-thread_queue_size", "1024", "-f", "dshow", "-i"])
            .arg(format!("audio={name}"))
            .args(["-c:a", "aac", "-b:a", "192k"]);
    }
    command
        // Even sides, as yuv420p wants.
        .args([
            "-vf",
            "crop=trunc(iw/2)*2:trunc(ih/2)*2",
            "-c:v",
            "mpeg4",
            "-q:v",
            "3",
            "-pix_fmt",
            "yuv420p",
        ])
        .arg(path)
        .stdin(Stdio::piped())
        .stdout(Stdio::null())
        .stderr(std::fs::File::create(log)?)
        .spawn()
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
        // ffmpeg's own words, kept beside the file so a failure can say why.
        let log = path.with_extension("log");
        let microphone = first_microphone();
        let mut started = start_capture(&path, &log, microphone.as_deref());
        let mut silent = microphone.is_none();
        if !silent {
            // A microphone that will not open ends ffmpeg at once.
            std::thread::sleep(std::time::Duration::from_millis(1200));
            if let Ok(child) = &mut started
                && matches!(child.try_wait(), Ok(Some(_)))
            {
                silent = true;
                started = start_capture(&path, &log, None);
            }
        }
        match started {
            Ok(child) => {
                self.screen_recording = Some(ScreenRecording { child, path });
                if silent {
                    self.notify(&t("mediaPane.recordNoMic"), true);
                } else {
                    self.notify(&t("mediaPane.recordingScreen"), false);
                }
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
            let _ = std::fs::remove_file(recording.path.with_extension("log"));
            self.notify(&t("mediaPane.recordingSaved"), false);
            self.handle(crate::panes::Msg::Media(
                crate::panes::media_bin::MediaMsg::Import(vec![recording.path]),
            ));
        } else {
            let log = std::fs::read(recording.path.with_extension("log")).unwrap_or_default();
            let text = String::from_utf8_lossy(&log);
            match text.lines().rev().find(|line| !line.trim().is_empty()) {
                Some(line) => self.notify(&tf("mediaPane.recordFailed", &[&line]), true),
                None => self.notify(&t("mediaPane.recordFailedEmpty"), true),
            }
        }
    }
}
