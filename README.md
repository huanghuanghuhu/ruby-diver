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

## License
This project is open-source and available under the [MIT License](LICENSE).
