# Build GASKAN untuk Windows (x86_64) di komputer sendiri.
#
# Skrip ini meniru langkah CI upstream Concat (.github/workflows/
# build-gaskan-windows.yml, adaptasi build-app.yml v0.2.14): dependensi
# diunduh persis seperti CI lewat scripts/ci/fetch.sh dan diverifikasi
# SHA-256-nya terhadap scripts/ci/deps.lock (FFmpeg BtbN lgpl-shared
# 8.1.3, LLVM 21.1.0, Vulkan SDK 1.4.309.0, ONNX Runtime 1.28.0).
#
# Pemakaian:
#   .\Build-GASKAN-Windows.ps1              periksa + siapkan + build + installer
#   .\Build-GASKAN-Windows.ps1 -CekSaja     hanya periksa prasyarat
#   .\Build-GASKAN-Windows.ps1 -TanpaMsi    lewati .msi (WiX), cukup setup.exe
#
# Jalankan dari folder source GASKAN (folder yang berisi src\Cargo.toml).
# Hasil akhir: stage\GASKAN-0.2.14-windows-x86_64-setup.exe (dan .msi).
#
# Prasyarat yang TIDAK dipasang skrip ini (pasang sendiri sekali):
#   - Rust 1.95.0 (rustup) target x86_64-pc-windows-msvc
#   - Visual Studio 2022 / Build Tools: workload C++ (MSVC) + Windows SDK
#   - cmake + Ninja di PATH, Git for Windows, Inno Setup 6, Python, 7-Zip
#   - .NET SDK (hanya untuk .msi/WiX)
# RAM: puncak compile crate jendela sekitar 20 GB menurut komentar CI
# upstream. Tutup aplikasi berat lain; build bisa makan waktu lama.

param(
    [switch]$CekSaja,
    [switch]$TanpaMsi
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
if (-not (Test-Path (Join-Path $Root "src\Cargo.toml"))) {
    Write-Host "ERROR: Jalankan skrip ini dari folder source GASKAN (yang berisi src\Cargo.toml)." -ForegroundColor Red
    exit 1
}
Set-Location $Root

$script:Kurang = @()
function Cek($Nama, $Ada, $Petunjuk) {
    if ($Ada) {
        Write-Host ("  [OK]    " + $Nama)
    } else {
        Write-Host ("  [KURANG] " + $Nama) -ForegroundColor Yellow
        Write-Host ("           -> " + $Petunjuk)
        $script:Kurang += $Nama
    }
}
function Ada-Perintah($Nama) {
    return [bool](Get-Command $Nama -ErrorAction SilentlyContinue)
}

Write-Host "=== Memeriksa prasyarat build GASKAN ==="

$rustc = Get-Command rustc -ErrorAction SilentlyContinue
Cek "Rust (rustc + cargo)" ([bool]$rustc -and (Ada-Perintah cargo)) `
    "Pasang rustup dari https://rustup.rs lalu: rustup toolchain install 1.95.0; rustup target add x86_64-pc-windows-msvc"
if ($rustc) {
    $versi = (& rustc --version)
    Write-Host "           $versi (yang dipakai: 1.95.0, dari src\rust-toolchain.toml)"
}

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = $null
if (Test-Path $vswhere) {
    $vs = & $vswhere -latest -products * -property installationPath
}
Cek "Visual Studio 2022 / Build Tools (MSVC + Windows SDK)" ([bool]$vs) `
    "Pasang Visual Studio 2022 atau Build Tools, workload 'Desktop development with C++' + Windows SDK. Skrip butuh rc.exe, dumpbin, dan folder VC\Redist."
if ($vs) { Write-Host "           $vs" }

Cek "cmake" (Ada-Perintah cmake) "Pasang cmake (mis. winget install Kitware.CMake), pastikan masuk PATH."
Cek "Ninja" (Ada-Perintah ninja) "Pasang Ninja (mis. winget install Ninja-build.Ninja), pastikan masuk PATH."
$gitBash = "$env:ProgramFiles\Git\bin\bash.exe"
Cek "Git for Windows" (Test-Path $gitBash) "Pasang Git for Windows di lokasi standar C:\Program Files\Git."
Cek "Python" (Ada-Perintah python) "Pasang Python 3 (dipakai scripts/ci/onnxruntime.sh)."
Cek "7-Zip" (Test-Path "$env:ProgramFiles\7-Zip\7z.exe") "Pasang 7-Zip (winget install 7zip.7zip)."
$iscc = "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
Cek "Inno Setup 6 (untuk setup.exe)" (Test-Path $iscc) `
    "Pasang Inno Setup 6 (winget install JRSoftware.InnoSetup) atau choco install innosetup -y."
if (-not $TanpaMsi) {
    Cek ".NET SDK (untuk .msi/WiX)" (Ada-Perintah dotnet) `
        "Pasang .NET SDK, atau jalankan ulang dengan -TanpaMsi kalau cukup setup.exe."
}

$ram = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
Write-Host "  RAM terpasang: $ram GB (puncak compile sekitar 20 GB; page file Windows membantu)."
$disk = [math]::Round((Get-PSDrive -Name ($Root.Substring(0,1))).Free / 1GB)
Write-Host "  Ruang disk bebas di drive ini: $disk GB (siapkan puluhan GB untuk target + dependensi)."

if ($CekSaja) {
    if ($script:Kurang.Count -gt 0) {
        Write-Host ""
        Write-Host "Masih kurang: $($script:Kurang -join ', ')" -ForegroundColor Yellow
        exit 1
    }
    Write-Host ""
    Write-Host "Semua prasyarat ada. Jalankan tanpa -CekSaja untuk build."
    exit 0
}
if ($script:Kurang.Count -gt 0) {
    Write-Host ""
    Write-Host "Berhenti: pasang dulu yang kurang di atas, lalu jalankan lagi." -ForegroundColor Red
    exit 1
}

# --- Dependensi ter-pin, persis seperti CI --------------------------------
$env:ORT_VERSION = "1.28.0"
$env:WIX_VERSION = "6.0.2"
$env:GGML_NATIVE = "OFF"
$env:GGML_BACKEND_DL = "ON"
$env:GGML_VULKAN = "ON"
$env:GGML_CPU_ALL_VARIANTS = "ON"
$env:GGML_AVX2 = "OFF"
$env:GGML_FMA = "OFF"
$env:GGML_F16C = "OFF"
$env:GGML_BMI2 = "OFF"

function Fetch($Nama, $Keluar) {
    & $gitBash scripts/ci/fetch.sh $Nama $Keluar
    if ($LASTEXITCODE -ne 0) { throw "Unduhan $Nama gagal (lihat pesan fetch.sh di atas)." }
}

Write-Host ""
Write-Host "=== Menyiapkan LLVM 21.1.0 (C:\llvm) ==="
if (-not (Test-Path "C:\llvm\bin\libclang.dll")) {
    Fetch "llvm-win64" "llvm.exe"
    Start-Process -Wait -FilePath .\llvm.exe -ArgumentList "/S", "/D=C:\llvm"
    Remove-Item llvm.exe -ErrorAction SilentlyContinue
}
if (-not (Test-Path "C:\llvm\bin\libclang.dll")) {
    throw "LLVM tidak terpasang di C:\llvm (mungkin butuh hak administrator). Pasang manual LLVM 21.1.0 win64 ke C:\llvm lalu jalankan lagi."
}
$env:LIBCLANG_PATH = "C:\llvm\bin"

Write-Host "=== Menyiapkan FFmpeg BtbN lgpl-shared 8.1.3 ==="
if (-not ($env:FFMPEG_DIR -and (Test-Path "$env:FFMPEG_DIR\bin\avcodec-*.dll"))) {
    Fetch "ffmpeg-win64" "ffmpeg-win.zip"
    if (Test-Path ffdl) { Remove-Item -Recurse -Force ffdl }
    Expand-Archive -Path ffmpeg-win.zip -DestinationPath ffdl -Force
    $dir = (Get-ChildItem ffdl -Directory | Select-Object -First 1).FullName
    $env:FFMPEG_DIR = $dir
}
$env:PATH = "$env:FFMPEG_DIR\bin;$env:PATH"
Write-Host "FFMPEG_DIR=$env:FFMPEG_DIR"

Write-Host "=== Menyiapkan Vulkan SDK 1.4.309.0 (C:\VulkanSDK) ==="
if (-not (Test-Path "C:\VulkanSDK\Bin\glslc.exe")) {
    Fetch "vulkan-sdk-win64" "vulkan-sdk.exe"
    Start-Process -Wait -FilePath .\vulkan-sdk.exe -ArgumentList "--root", "C:\VulkanSDK", "--accept-licenses", "--default-answer", "--confirm-command", "install"
    Remove-Item vulkan-sdk.exe -ErrorAction SilentlyContinue
}
if (-not (Test-Path "C:\VulkanSDK\Lib\vulkan-1.lib")) {
    throw "Vulkan SDK tidak terpasang di C:\VulkanSDK (mungkin butuh hak administrator)."
}
$env:VULKAN_SDK = "C:\VulkanSDK"
$env:PATH = "C:\VulkanSDK\Bin;$env:PATH"

Write-Host "=== Menyiapkan ONNX Runtime 1.28.0 ==="
& $gitBash scripts/ci/onnxruntime.sh "win-x64"
if ($LASTEXITCODE -ne 0) { throw "Unduhan ONNX Runtime gagal." }
$ortDir = "$Root\onnxruntime-win-x64-$env:ORT_VERSION"
if (-not (Test-Path "$ortDir\lib\onnxruntime.dll")) { throw "$ortDir\lib\onnxruntime.dll tidak ada." }
$env:ORT_LIB_LOCATION = "$ortDir\lib"
$env:ORT_PREFER_DYNAMIC_LINK = "1"
$env:ORT_DIR = $ortDir
$env:PATH = "$ortDir\lib;$env:PATH"

# --- Build ------------------------------------------------------------------
$version = (Select-String -Path src\Cargo.toml -Pattern '^version = "(.*)"' |
    Select-Object -First 1).Matches[0].Groups[1].Value
Write-Host ""
Write-Host "=== Build GASKAN $version (profile app, ini lama) ==="

# Path pendek seperti CI: subst T: ke src\target (hindari batas 260 char).
New-Item -ItemType Directory -Force src\target | Out-Null
if (-not (Test-Path "T:\")) {
    subst T: "$Root\src\target"
}
$env:CARGO_TARGET_DIR = "T:\"

Push-Location src
try {
    cargo build --profile app -p concat --target x86_64-pc-windows-msvc
    if ($LASTEXITCODE -ne 0) { throw "cargo build gagal (kode $LASTEXITCODE). Lihat error di atas." }
} finally {
    Pop-Location
}
$exe = "src\target\x86_64-pc-windows-msvc\app\gaskan.exe"
if (-not (Test-Path $exe)) { throw "$exe tidak ada setelah build." }

# --- Stage (sama seperti CI) -------------------------------------------------
Write-Host ""
Write-Host "=== Staging file installer ==="
$name = "GASKAN-$version-windows-x86_64"
$dir = "stage\$name"
New-Item -ItemType Directory -Force $dir | Out-Null
Copy-Item $exe $dir
Copy-Item "$env:FFMPEG_DIR\bin\*.dll" $dir
Copy-Item "$env:ORT_DIR\lib\*.dll" $dir
$built = Get-ChildItem "src\target\x86_64-pc-windows-msvc\app\build\whisper-rs-sys-*\out\bin\ggml-cpu-x64.dll" |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $built) { throw "whisper-rs-sys tidak menghasilkan ggml-cpu-x64.dll." }
Copy-Item "$($built.DirectoryName)\whisper.dll", "$($built.DirectoryName)\ggml*.dll" $dir
foreach ($module in "x64", "sandybridge", "haswell") {
    if (-not (Test-Path "$dir\ggml-cpu-$module.dll")) { throw "ggml-cpu-$module.dll hilang dari build." }
}
if (-not (Test-Path "$dir\ggml-vulkan.dll")) { throw "ggml-vulkan.dll hilang dari build." }
Copy-Item LICENSE, THIRD_PARTY_NOTICES.md, NOTICE-GASKAN.md $dir

$crt = Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC14*.CRT" -Directory |
    Sort-Object FullName -Descending | Select-Object -First 1
if (-not $crt) { throw "Folder redistributable Visual C++ tidak ditemukan di $vs." }
$dumpbin = & $vswhere -latest -products * -find "VC\Tools\MSVC\**\bin\Host*\*\dumpbin.exe" |
    Select-Object -First 1
foreach ($pass in 1, 2) {
    foreach ($pe in Get-ChildItem $dir -File -Include *.exe, *.dll -Recurse) {
        foreach ($line in & $dumpbin /nologo /dependents $pe.FullName) {
            $dll = $line.Trim()
            if ($dll -match "\.dll$" -and (Test-Path "$($crt.FullName)\$dll") -and
                -not (Test-Path "$dir\$dll")) {
                Copy-Item "$($crt.FullName)\$dll" $dir
            }
        }
    }
}
Get-ChildItem $dir | Format-Table Name, Length

Write-Host "=== Smoke test ==="
& scripts\ci\smoke-windows.ps1 -Bundle $dir
if ($LASTEXITCODE -ne 0) { throw "Smoke test gagal; installer tidak dibuat." }

# --- Installer ---------------------------------------------------------------
Write-Host ""
Write-Host "=== Membuat installer ==="
& $iscc "/DVersion=$version" "/DArch=x64compatible" "/DSuffix=x86_64" `
    "/DStage=$Root\stage\$name" "/DOut=$Root\stage" assets\windows\gaskan.iss
if ($LASTEXITCODE -ne 0) { throw "Inno Setup gagal (kode $LASTEXITCODE)." }
if (-not (Test-Path "stage\$name-setup.exe")) { throw "stage\$name-setup.exe tidak ada." }

if (-not $TanpaMsi) {
    dotnet tool install --global wix --version $env:WIX_VERSION | Out-Null
    wix build -arch x64 -pdbtype none "-d" "Version=$version" "-d" "Root=$Root" `
        "-d" "Stage=$Root\stage\$name" -o "stage\$name.msi" assets\windows\gaskan.wxs
    if ($LASTEXITCODE -ne 0) { throw "WiX gagal (kode $LASTEXITCODE)." }
    if (-not (Test-Path "stage\$name.msi")) { throw "stage\$name.msi tidak ada." }
}

Remove-Item -Recurse -Force "stage\$name"
Write-Host ""
Write-Host "SELESAI. Installer GASKAN ada di folder stage\ :" -ForegroundColor Green
Get-ChildItem stage | Format-Table Name, Length
Write-Host "Catatan: build ini tidak ditandatangani digital (sama seperti rilis"
Write-Host "upstream), jadi SmartScreen akan bertanya: More info -> Run anyway."
