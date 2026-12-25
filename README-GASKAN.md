# GASKAN

Editor video **GASKAN** untuk Windows — fork hasil rebrand dari
[Concat](https://github.com/jub0t/Concat) v0.2.14 (open-source,
AGPL-3.0-or-later). Lihat `NOTICE-GASKAN.md` untuk atribusi dan lisensi.
Ini **bukan** build resmi Concat.

Nama GASKAN sudah sampai ke dalam aplikasi: judul jendela, ikon,
`gaskan.exe`, metadata Windows (ProductName/FileDescription), installer
`GASKAN-0.2.14-windows-x86_64-setup.exe` (+ `.msi`), folder instalasi dan
shortcut Start Menu/Desktop `GASKAN`, string UI di 27 bahasa, dan nama
tampil MCP/API. Project lama tetap kompatibel (`concat.json`, folder data
`app.concat.editor` dipertahankan — lihat `NOTICE-GASKAN.md`).

## Build installer Windows

### Cara 1 — GitHub Actions (tanpa install apa pun di PC)

1. Upload folder source ini ke repo GitHub milikmu (repo baru, misalnya
   `gaskan`). Workflow-nya sudah ikut: `.github/workflows/build-gaskan-windows.yml`.
2. Buka tab **Actions** → **Build GASKAN (Windows)** → **Run workflow**.
3. Tunggu sampai selesai (build Rust + FFmpeg; upstream memberi timeout
   100 menit untuk langkah build-nya).
4. Di halaman run yang selesai, unduh artifact
   **`GASKAN-windows-x86_64`** — isinya
   `GASKAN-0.2.14-windows-x86_64-setup.exe` dan
   `GASKAN-0.2.14-windows-x86_64.msi`.
5. Jalankan setup.exe. Build-nya tidak ditandatangani digital (sama
   seperti rilis upstream), jadi SmartScreen akan bertanya:
   **More info → Run anyway**.

Workflow ini adaptasi `build-app.yml` upstream: matrix dipangkas ke
Windows x86_64 di runner `windows-2022`, semua pin dependensi
(`scripts/ci/deps.lock`: FFmpeg BtbN lgpl-shared 8.1.3, LLVM 21.1.0,
Vulkan SDK 1.4.309.0, ONNX Runtime 1.28.0) dan langkahnya persis upstream.

### Cara 2 — Build lokal di Windows

Pakai paket build yang menyertai source ini (`Build-GASKAN-Windows.bat` /
`.ps1` di paket deliverable): skrip memeriksa prasyarat dan menjelaskan
yang kurang dalam Bahasa Indonesia. Prasyarat persisnya (dari workflow
upstream, bukan tebakan):

- Rust **1.95.0** target `x86_64-pc-windows-msvc` (`src/rust-toolchain.toml`)
- Visual Studio 2022 / Build Tools: workload C++ (MSVC) + Windows SDK
  (`rc.exe`, `dumpbin`, folder Redist CRT)
- cmake + Ninja di PATH, Git for Windows, Inno Setup 6, .NET SDK
  (untuk WiX 6.0.2), Python, 7-Zip
- FFmpeg BtbN **win64-lgpl-shared** 8.1.3 (file persis di
  `scripts/ci/deps.lock`), `FFMPEG_DIR` menunjuk folder hasil unpack
- LLVM 21.1.0 di `C:\llvm` (`LIBCLANG_PATH=C:\llvm\bin`),
  Vulkan SDK 1.4.309.0 (`VULKAN_SDK`), ONNX Runtime 1.28.0
  (`scripts/ci/onnxruntime.sh win-x64`)
- RAM besar: puncak compile crate jendela ±20 GB menurut komentar
  workflow upstream; profile `app` memakai fat LTO.

Perintah intinya sama dengan CI:

```powershell
cd src
cargo build --profile app -p concat --target x86_64-pc-windows-msvc
# hasil: src\target\x86_64-pc-windows-msvc\app\gaskan.exe
```

lalu staging DLL + Inno Setup/WiX seperti langkah Stage/Installers di
`.github/workflows/build-gaskan-windows.yml`.

## Catatan

- Update di dalam aplikasi bersifat **manual**: GASKAN tidak akan
  mengunduh rilis Concat upstream menimpa instalasi GASKAN.
- Model AI (caption/suara/cutout) tidak dibundel di installer; diunduh
  sekali dari Settings saat pertama dipakai, ke folder data yang sama
  dengan Concat (`%LOCALAPPDATA%\app.concat.editor`), jadi model yang
  sudah terunduh tidak perlu diunduh ulang.
