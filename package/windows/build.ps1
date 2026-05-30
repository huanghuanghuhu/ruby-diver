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

# 2. Download portable Windows Ruby (RubyInstaller 3.2.2)
$RubyVer = "3.2.2-1"
$RubyExe = "rubyinstaller-$RubyVer-x64.exe"
$RubyUrl = "https://github.com/oneclick/rubyinstaller2/releases/download/RubyInstaller-3.2.2-1/$RubyExe"
$RubyDownloadPath = Join-Path $CacheDir $RubyExe

if (-not (Test-Path $RubyDownloadPath)) {
    Write-Host "[+] Downloading Windows Ruby Installer ($RubyVer)..." -ForegroundColor Yellow
    # Use native curl.exe which is more reliable for large files and redirects on Windows CI
    & curl.exe -sL -o $RubyDownloadPath $RubyUrl
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to download Ruby from $RubyUrl"
    }
} else {
    Write-Host "[*] Using cached Ruby installer..." -ForegroundColor Green
}

# 3. Install Ruby to App Directory
Write-Host "[+] Installing Ruby interpreter to $AppDir\ruby ..." -ForegroundColor Yellow

$RubyExtractDir = Join-Path $AppDir "ruby"
if (Test-Path $RubyExtractDir) {
    Remove-Item -Path $RubyExtractDir -Recurse -Force -ErrorAction SilentlyContinue
}

# Run the installer silently into the target directory
$InstallArgs = @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/DIR=$RubyExtractDir", "/TASKS=nomodpath,noassocfiles")
Write-Host "Running: $RubyDownloadPath $InstallArgs"
$Process = Start-Process -FilePath $RubyDownloadPath -ArgumentList $InstallArgs -Wait -NoNewWindow -PassThru
if ($Process.ExitCode -ne 0) {
    throw "Ruby installer failed with exit code $($Process.ExitCode)"
}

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
bundle config set --local path "vendor/bundle"
bundle config set --local without "development test"
bundle install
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
    $MyOutputDir = Join-Path $BuildDir "Output"
    & $InnoCompiler "/dMyAppDir=$AppDir" "/dMyOutputDir=$MyOutputDir" $IssScript
    if ($LASTEXITCODE -ne 0) {
        throw "Inno Setup compilation failed!"
    }
    Write-Host "[+] Installer created successfully in build\windows\Output!" -ForegroundColor Green
} else {
    Write-Host "[!] Inno Setup 6 not found at $InnoCompiler. Standalone folder is ready at build\windows\RubyDiver" -ForegroundColor Yellow
}

Write-Host "[+] Windows packaging successfully completed!" -ForegroundColor Green
