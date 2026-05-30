# RubyDiver 💎

A fast, filtering file extraction utility built with Ruby and Glimmer DSL for LibUI. RubyDiver allows you to scan deep directory structures and extract specific files based on extensions, size, date, and naming patterns.

## Features

- **Advanced Filtering**: Filter by multiple extensions, file size (min/max), and modification dates.
- **Naming Patterns**: Support for case-insensitive plain text or Regular Expression (Regex) filename matching.
- **Smart Conflict Resolution**: Flatten nested structures without losing files; collisions are resolved by prepending parent folder names or using short hashes.
- **Extraction Modes**: 
  - **Copy**: Duplicate files to the target.
  - **Move**: Transfer files and delete the source.
  - **Archive**: Pack matched files directly into a ZIP file.
- **Safety First**: "Dry Run" mode to simulate operations and a "Disk Space Check" to prevent halfway failures.
- **Multilingual**: Supports English and 简体中文.
- **History Audit**: Detailed logs of every operation with a searchable UI history tab.
- **Zero Dependency Distribution**: Packaged as standalone native installers for macOS (`.dmg`) and Windows (`.exe`) containing their own portable Ruby runtime—no local Ruby required.

## Getting Started (Development)

### Prerequisites
- Ruby 3.x
- Bundler

### Installation
1. Clone the repository.
2. Install dependencies:
   ```bash
   bundle install
   ```

### Running the App
Execute the main binary:
```bash
ruby bin/ruby-diver
```

## Running Tests
RubyDiver uses RSpec for its test suite:
```bash
bundle exec rspec
```

## Packaging & Distribution

RubyDiver can be compiled and distributed as standalone executables containing their own isolated, portable Ruby runtime. Users do not need Ruby installed on their systems.

### 🍏 macOS Packaging
Build a standard `.app` bundle wrapped in a drag-and-drop `.dmg` installer:
```bash
bundle exec rake package:macos
```
*Output: `build/macos/RubyDiver.dmg` (requires a macOS build machine).*

### 🪟 Windows Packaging
Build a silent desktop shortcut launcher (`RubyDiver.exe`) and a single-file installation wizard (`RubyDiverSetup.exe` via Inno Setup):
Run in Windows PowerShell:
```powershell
PowerShell -ExecutionPolicy Bypass -File package\windows\build.ps1
```
*Output: `build/windows/Output/RubyDiverSetup.exe` (requires a Windows build machine).*

### 🚀 Automated Cloud Releases (CI/CD)
The project includes a pre-configured GitHub Actions pipeline. When you push a tag, it compiles installers for both platforms in the cloud and automatically publishes a GitHub Release:
```bash
# Tag and push to trigger automated dual-platform release
git tag v1.0.0
git push origin --tags
```

## License
This project is open-source and available under the [MIT License](LICENSE).
