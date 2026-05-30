#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

echo "💎 Starting macOS Packaging for RubyDiver..."

# 1. Define paths
PROJECT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/../.." && pwd )"
BUILD_DIR="$PROJECT_DIR/build/macos"
APP_DIR="$BUILD_DIR/RubyDiver.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
APP_SOURCE_DIR="$RESOURCES_DIR/app"

# Clean build directory
rm -rf "$BUILD_DIR"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"
mkdir -p "$APP_SOURCE_DIR"

# 2. Copy Info.plist
echo "📝 Copying Info.plist..."
cp "$PROJECT_DIR/package/macos/Info.plist" "$CONTENTS_DIR/Info.plist"

# 3. Detect architecture and download precompiled standalone Ruby
RUBY_VER="3.2.2"
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then
    RUBY_ARCH="x64"
else
    RUBY_ARCH="arm64"
fi

RUBY_TAR="ruby-${RUBY_VER}-darwin-${RUBY_ARCH}.tar.gz"
RUBY_URL="https://github.com/ruby/ruby-builder/releases/download/ruby-${RUBY_VER}/${RUBY_TAR}"
CACHE_DIR="$PROJECT_DIR/.package_cache"

mkdir -p "$CACHE_DIR"

if [ ! -f "$CACHE_DIR/$RUBY_TAR" ]; then
    echo "⬇️ Downloading precompiled standalone Ruby ($RUBY_VER for $ARCH)..."
    curl -L "$RUBY_URL" -o "$CACHE_DIR/$RUBY_TAR"
else
    echo "📦 Using cached Ruby tarball..."
fi

echo "📦 Extracting Ruby interpreter..."
mkdir -p "$RESOURCES_DIR/ruby"
tar -xzf "$CACHE_DIR/$RUBY_TAR" -C "$RESOURCES_DIR/ruby" --strip-components=1

# 4. Copy app files
echo "📂 Copying application source files..."
cp -R "$PROJECT_DIR/lib" "$APP_SOURCE_DIR/"
cp -R "$PROJECT_DIR/bin" "$APP_SOURCE_DIR/"
cp -R "$PROJECT_DIR/config" "$APP_SOURCE_DIR/"
cp "$PROJECT_DIR/Gemfile" "$APP_SOURCE_DIR/"
cp "$PROJECT_DIR/Gemfile.lock" "$APP_SOURCE_DIR/"

# 5. Bundle Gems locally inside the app
echo "🧩 Bundling RubyGems..."
export PATH="$RESOURCES_DIR/ruby/bin:$PATH"
export DYLD_LIBRARY_PATH="$RESOURCES_DIR/ruby/lib:$RESOURCES_DIR/ruby/openssl/lib:$DYLD_LIBRARY_PATH"
STDLIB_DIR="$RESOURCES_DIR/ruby/lib/ruby/3.2.0"
PLATFORM_DIR=$(find "$STDLIB_DIR" -maxdepth 1 -name "*-darwin*" | head -n 1)
export RUBYLIB="$STDLIB_DIR:$PLATFORM_DIR"
export SSL_CERT_FILE=/etc/ssl/cert.pem

# Run bundle install inside the packaged app directory pointing to its own local folder
cd "$APP_SOURCE_DIR"

# Strip BUNDLED WITH section from the packaged Gemfile.lock to prevent Bundler version mismatch spawning shebang errors
ruby -e '
  content = File.read("Gemfile.lock")
  if index = content.index("BUNDLED WITH")
    File.write("Gemfile.lock", content[0...index].strip + "\n")
  end
'

ruby -S bundle config set --local path "$RESOURCES_DIR/vendor/bundle"
ruby -S bundle config set --local without 'development test'
ruby -S bundle install

# 6. Create native Launcher script
echo "🚀 Creating native Launcher script..."
cat << 'EOF' > "$MACOS_DIR/RubyDiver"
#!/bin/bash
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
CONTENTS_DIR="$(dirname "$DIR")"

# Set standalone Gem environment variables
export GEM_HOME="$CONTENTS_DIR/Resources/vendor/bundle/ruby/3.2.0"
export GEM_PATH="$GEM_HOME"
export PATH="$CONTENTS_DIR/Resources/ruby/bin:$PATH"

# Ensure LibUI and Ruby can locate their packaged dynamic libraries
export DYLD_LIBRARY_PATH="$CONTENTS_DIR/Resources/ruby/lib:$CONTENTS_DIR/Resources/ruby/openssl/lib:$GEM_HOME/gems/libui-0.1.2/vendor:$DYLD_LIBRARY_PATH"

# Configure local standard library pathing
STDLIB_DIR="$CONTENTS_DIR/Resources/ruby/lib/ruby/3.2.0"
PLATFORM_DIR=$(find "$STDLIB_DIR" -maxdepth 1 -name "*-darwin*" | head -n 1)
export RUBYLIB="$STDLIB_DIR:$PLATFORM_DIR"

# Configure system CA certificate file path for SSL
export SSL_CERT_FILE=/etc/ssl/cert.pem

# Launch application
exec "$CONTENTS_DIR/Resources/ruby/bin/ruby" "$CONTENTS_DIR/Resources/app/bin/ruby-diver"
EOF

chmod +x "$MACOS_DIR/RubyDiver"

# 7. Package Icon if present, else copy empty/default placeholder
ICON_PATH="$PROJECT_DIR/package/macos/icon.icns"
if [ -f "$ICON_PATH" ]; then
    echo "🎨 Adding premium application icon..."
    cp "$ICON_PATH" "$RESOURCES_DIR/icon.icns"
else
    echo "⚠️ Icon file not found at package/macos/icon.icns. Will use standard default."
fi

# 8. Create Disk Image (.DMG)
echo "💿 Creating Drag-and-Drop Disk Image (.dmg)..."
cd "$PROJECT_DIR"
hdiutil create -volname "RubyDiver" -srcfolder "$APP_DIR" -ov -format UDZO "$BUILD_DIR/RubyDiver.dmg"

echo "✅ macOS packaging successfully completed! Output: build/macos/RubyDiver.dmg"
