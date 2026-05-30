# Windows Packaging PowerShell Script for RubyDiver
# To be executed on a Windows system with PowerShell

$ErrorActionPreference = "Stop"

Write-Host "[*] Starting Windows Packaging for RubyDiver..." -ForegroundColor Cyan

# 1. Define paths
$ProjectDir = (Get-Item -Path $PSScriptRoot).Parent.Parent.FullName
$BuildDir = Join-Path $ProjectDir "build\windows"
$AppDir = Join-Path $BuildDir "RubyDiver"
$AppSourceDir = Join-Path $AppDir "app"
$CacheDir = Join-Path $ProjectDir ".package_cache"

# Clean build directory
if (Test-Path $BuildDir) {
    Remove-Item -Path $BuildDir -Recurse -Force
}
New-Item -ItemType Directory -Path $AppDir -Force > $null
New-Item -ItemType Directory -Path $AppSourceDir -Force > $null
New-Item -ItemType Directory -Path $CacheDir -Force > $null

# 2. Download portable Ruby (RubyInstaller 3.2.2 7-Zip)
$RubyVer = "3.2.2-1"
$Ruby7z = "rubyinstaller-$RubyVer-x64.7z"
$RubyUrl = "https://github.com/oneclick/rubyinstaller2/releases/download/RubyInstaller-3.2.2-1/$Ruby7z"
$RubyDownloadPath = Join-Path $CacheDir $Ruby7z

if (-not (Test-Path $RubyDownloadPath)) {
    Write-Host "[+] Downloading portable Windows Ruby ($RubyVer)..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri $RubyUrl -OutFile $RubyDownloadPath
} else {
    Write-Host "[*] Using cached Ruby archive..." -ForegroundColor Green
}

# 3. Extract Ruby
Write-Host "[+] Extracting Ruby interpreter..." -ForegroundColor Yellow
$RubyExtractDir = Join-Path $AppDir "ruby"
New-Item -ItemType Directory -Path $RubyExtractDir -Force > $null

# Use 7-Zip if available in Path, otherwise fallback to PowerShell expansion
if (Get-Command "7z" -ErrorAction SilentlyContinue) {
    & 7z x $RubyDownloadPath "-o$BuildDir" -y > $null
} else {
    Write-Host "[!] 7-Zip not found in PATH. Attempting extraction via Expand-Archive or fallback." -ForegroundColor Red
    Write-Host "Please ensure 7-Zip is installed for 7z extraction."
    throw "7-Zip is required to extract .7z files. Please install 7-Zip and add to PATH."
}

# Move extracted folder to 'ruby'
$ExtractedFolder = Get-ChildItem -Path $BuildDir -Directory | Where-Object { $_.Name -ne "RubyDiver" } | Select-Object -First 1
Remove-Item -Path $RubyExtractDir -Recurse -Force -ErrorAction SilentlyContinue
Move-Item -Path $ExtractedFolder.FullName -Destination $RubyExtractDir

# 4. Copy app files
Write-Host "[+] Copying application source files..." -ForegroundColor Yellow
Copy-Item -Path (Join-Path $ProjectDir "lib") -Destination $AppSourceDir -Recurse -Force
Copy-Item -Path (Join-Path $ProjectDir "bin") -Destination $AppSourceDir -Recurse -Force
Copy-Item -Path (Join-Path $ProjectDir "config") -Destination $AppSourceDir -Recurse -Force
Copy-Item -Path (Join-Path $ProjectDir "Gemfile") -Destination $AppSourceDir -Force
Copy-Item -Path (Join-Path $ProjectDir "Gemfile.lock") -Destination $AppSourceDir -Force

# 5. Bundle Gems locally inside the app
Write-Host "[+] Bundling RubyGems..." -ForegroundColor Yellow
$Env:PATH = "$RubyExtractDir\bin;" + $Env:PATH

Push-Location $AppSourceDir
& "$RubyExtractDir\bin\bundle.cmd" config set --local path "vendor/bundle"
& "$RubyExtractDir\bin\bundle.cmd" config set --local without "development test"
& "$RubyExtractDir\bin\bundle.cmd" install
Pop-Location

# 6. Compile Launcher.exe
Write-Host "[+] Compiling Launcher executable..." -ForegroundColor Yellow
$LauncherSource = Join-Path $PSScriptRoot "launcher.c"
$LauncherDest = Join-Path $AppDir "RubyDiver.exe"

if (Get-Command "gcc" -ErrorAction SilentlyContinue) {
    & gcc -O2 -mwindows $LauncherSource -o $LauncherDest
    Write-Host "[+] Launcher compiled successfully!" -ForegroundColor Green
} else {
    Write-Host "[!] GCC not found. Copying a PowerShell launcher backup instead." -ForegroundColor Red
    # Create a backup batch file or script launcher using string array to avoid here-string indentation bugs
    $BatchContent = @(
        "@echo off",
        "set GEM_HOME=%~dp0app\vendor\bundle\ruby\3.2.0",
        "set GEM_PATH=%GEM_HOME%",
        "start `"`" `"%~dp0ruby\bin\rubyw.exe`" `"%~dp0app\bin\ruby-diver`""
    )
    $BatchContent | Out-File -FilePath (Join-Path $AppDir "RubyDiver.bat") -Encoding ascii
}

# 7. Package Icon if present
$IconPath = Join-Path $PSScriptRoot "icon.png"
if (Test-Path $IconPath) {
    Copy-Item -Path $IconPath -Destination (Join-Path $AppDir "icon.png") -Force
}

# 8. Trigger Inno Setup compiler if available
$InnoCompiler = "${Env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
if (Test-Path $InnoCompiler) {
    Write-Host "[+] Compiling Inno Setup installer..." -ForegroundColor Yellow
    $IssScript = Join-Path $PSScriptRoot "installer.iss"
    & $InnoCompiler $IssScript
    Write-Host "[+] Installer created successfully in build\windows\Output!" -ForegroundColor Green
} else {
    Write-Host "[!] Inno Setup 6 not found at $InnoCompiler. Standalone folder is ready at build\windows\RubyDiver" -ForegroundColor Yellow
}

Write-Host "[+] Windows packaging successfully completed!" -ForegroundColor Green
