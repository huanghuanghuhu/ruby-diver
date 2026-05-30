# Implementation Plan: Packaging RubyDiver for macOS and Windows

This plan outlines the strategies, tools, and steps to package the RubyDiver desktop application into standalone, user-friendly installers for macOS (as a `.dmg` containing a `.app` bundle) and Windows (as a standalone folder or single-file `.exe` installer).

---

## User Review Required

Since Ruby is an interpreted language and Glimmer DSL for LibUI depends on native C library bindings (`libui` dynamic library loaded via Fiddle), packaging native standalone apps requires choosing between two main architectures.

Please review the two proposed strategies below and let us know your preference before we proceed:

> [!NOTE]
> **Why is native packaging for Ruby unique?**
> A standalone application must bundle the Ruby interpreter, all dependent gems (like `glimmer-dsl-libui`), and native library files (like `libui.dylib` on macOS and `libui.dll` on Windows) so that end-users do not need to install Ruby, Bundler, or configure system libraries themselves.

### Strategy Comparison

| Feature | Option A: Portable Ruby Bundle & Native Packaging Tools (Recommended) | Option B: Tebako Virtual FS Compiler |
| :--- | :--- | :--- |
| **How it Works** | Bundles a lightweight, precompiled Ruby runtime and your application inside a standard `.app` directory (macOS) or setup directory (Windows). On Windows, it can use **Ocran** for single-file packaging. On macOS, it follows the **Platypus** approach of wrapping a script and interpreter inside an app bundle. | Compiles the Ruby interpreter, source code, and gems into a single, unified native binary that mounts its code at runtime via a read-only virtual filesystem (DwarFS). |
| **macOS Package** | Standard `RubyDiver.app` in a `.dmg` drag-and-drop installer (using the **Platypus** packaging structure). | Single binary or bundled `RubyDiver.app`. |
| **Windows Package** | Setup installer (via Inno Setup) that installs a standard directory with a clean `RubyDiver.exe` launcher, or a standalone `.exe` using **Ocran**. | Standalone `RubyDiver.exe` binary. |
| **Pros** | 1. **Officially Supported Paths**: Aligns perfectly with Glimmer DSL for LibUI's recommendations (Platypus for Mac, Ocran for Windows).<br>2. **Extremely stable**: Transparent, reliable, and perfectly compatible with the `libui` gem's binary loading.<br>3. **Deterministic**: No compilation steps on the user's OS; works identically on ARM64 and x86_64.<br>4. **Fast startup**: No extraction overhead or memory-mount delays. | 1. **Single file distribution**: Packages into one binary.<br>2. **Clean packaging**: End users only see a single `.exe` or executable file. |
| **Cons** | For manual directory structures, it requires an internal folder structure inside the `.app` package (which is invisible to Mac users). For Ocran on Windows, there can be a slight startup extraction delay. | 1. **Heavy build process**: Requires installing compiler suites, CMake, and active compilation of Ruby and DwarFS.<br>2. **LibUI compatibility risk**: Fiddle binding of bundled dynamic libraries in a virtual FS can occasionally trigger path-resolution issues. |

---

## Proposed Changes

To support packaging without polluting or refactoring the core codebase, we will add dedicated packaging scripts, configuration, and structural builders inside a new `package/` directory.

```
ruby-diver/
├── package/                     # [NEW] Contains all packaging resources
│   ├── macos/                   # macOS specific assets and configurations (using Platypus structure)
│   │   ├── Info.plist           # macOS .app bundle metadata
│   │   └── build.sh             # macOS packaging shell script
│   └── windows/                 # Windows specific assets and configurations (using Ocran / Inno Setup)
│       ├── build.ps1            # Windows packaging PowerShell script
│       └── installer.iss        # Inno Setup installer script
```

---

### Component Details

### 🍏 macOS Packaging (Option A: Platypus-style Portable Bundle)

On macOS, applications are distributed as a `.app` directory (which appears as a single executable double-clickable file to the user) wrapped in a `.dmg` (Disk Image) file. Glimmer DSL for LibUI officially suggests **Platypus** for this, which automates wrapping a shell script launcher and a bundled Ruby interpreter into a standard App bundle. We will automate this structural creation via our build script.

#### 1. Directory Layout of `RubyDiver.app`
We will write a build script `package/macos/build.sh` to assemble this structure:
```
RubyDiver.app/
└── Contents/
    ├── Info.plist               # App identity, version, executable name, icon binding
    ├── MacOS/
    │   └── RubyDiver            # Tiny C program or bash launcher script
    └── Resources/
        ├── ruby/                # Portable compiled Ruby interpreter (e.g. from ruby-builder)
        ├── app/                 # App source code (lib, bin, config, Gemfile)
        ├── vendor/bundle/       # Vendored gems for macOS (arm64 and x86_64)
        └── icon.icns            # macOS app icon (compiled from png)
```

#### 2. The Native Launcher (`Contents/MacOS/RubyDiver`)
A launcher script will set environment variables to isolate the execution:
```bash
#!/bin/bash
# Get the directory of the script
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
CONTENTS_DIR="$(dirname "$DIR")"

# Set up environment variables to point to bundled Ruby and gems
export GEM_HOME="$CONTENTS_DIR/Resources/vendor/bundle/ruby/3.2.0"
export GEM_PATH="$GEM_HOME"
export PATH="$CONTENTS_DIR/Resources/ruby/bin:$PATH"

# Run the entry script
exec "$CONTENTS_DIR/Resources/ruby/bin/ruby" "$CONTENTS_DIR/Resources/app/bin/ruby-diver"
```

#### 3. Disk Image Package (.DMG)
Using `create-dmg` (or standard macOS `hdiutil` commands), we will package `RubyDiver.app` into a drag-and-drop `.dmg` installer with a customized link to the `/Applications` folder.

---

### 🔌 Windows Packaging (Option A: Portable Bundle)

On Windows, we will bundle the app with a portable Ruby distribution (like the 7-Zip package from RubyInstaller) and write a custom installer.

#### 1. Directory Layout of the Packaged Directory
We will write `package/windows/build.ps1` to assemble this:
```
RubyDiver/
├── RubyDiver.exe                # Silent launcher that executes rubyw.exe without a console window
├── ruby/                        # Bundled portable Windows Ruby (e.g. 3.2.x / 3.3.x)
└── app/                         # App source code & vendored gems (vendor/bundle)
```

#### 2. Windows Silent Launcher
To prevent an ugly Command Prompt (cmd) window from popping up when the user starts the app, we will use a small C-stub or launcher script that runs `rubyw.exe` (the windowed version of Windows Ruby):
```c
#include <windows.h>
#include <unistd.h>
#include <stdlib.h>

int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPSTR lpCmdLine, int nCmdShow) {
    // Set GEM_HOME, GEM_PATH and PATH relative to directory
    SetEnvironmentVariable("GEM_HOME", "app\\vendor\\bundle\\ruby\\3.2.0");
    SetEnvironmentVariable("GEM_PATH", "app\\vendor\\bundle\\ruby\\3.2.0");
    
    // Execute rubyw.exe pointing to our entry script
    ShellExecute(NULL, "open", "ruby\\bin\\rubyw.exe", "app\\bin\\ruby-diver", NULL, SW_HIDE);
    return 0;
}
```
This C-stub can be compiled easily using MinGW/GCC (we can write the compilation command into the package script).

#### 3. Installer (Inno Setup)
We will write `package/windows/installer.iss` (Inno Setup configuration). When compiled on Windows using the free Inno Setup Compiler, it generates a professional single-file `RubyDiverSetup.exe` that:
- Prompts for installation folder (`C:\Program Files\RubyDiver` or `AppData\Local`).
- Installs all files.
- Creates a Desktop and Start Menu shortcut with the custom app icon.
- Provides a clean uninstaller in Control Panel.

---

## Verification Plan

### Automated Build Checks
We will write test scripts inside `package/` to verify:
1. **App Bundled Integrity**: Ensure all source files, YAML configs, locales, and gem paths are present.
2. **Dynamic Library Checks**: Ensure `libui` dynamic library files exist and load correctly under the isolated environment.

### Manual Verification
1. **On macOS**:
   - Run `package/macos/build.sh` to generate `RubyDiver.app` and `RubyDiver.dmg`.
   - Verify drag-and-drop installation.
   - Run the installed application from `/Applications` and check if all features (pre-scan, copy, move, archive, UI logging) perform properly without the system Ruby.
2. **On Windows**:
   - Execute the PowerShell build script `package/windows/build.ps1` and compile the installer.
   - Run the installer on a Windows computer/VM and verify desktop execution.
