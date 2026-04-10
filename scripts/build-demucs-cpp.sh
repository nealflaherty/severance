#!/bin/bash
set -e

# Build script for demucs.cpp integration with Xcode
# This script is called during the Xcode build phase

echo "🔨 Building demucs.cpp..."

# Get the project root directory
PROJECT_ROOT="$SRCROOT"
DEMUCS_DIR="$PROJECT_ROOT/demucs.cpp"
BUILD_DIR="$DEMUCS_DIR/build"

# Create build directory if it doesn't exist
if [ ! -d "$BUILD_DIR" ]; then
    echo "📁 Creating build directory..."
    mkdir -p "$BUILD_DIR"
fi

# Run CMake if needed (check if Makefile exists)
if [ ! -f "$BUILD_DIR/Makefile" ]; then
    echo "⚙️  Running CMake configuration..."
    cd "$BUILD_DIR"
    cmake .. -DCMAKE_BUILD_TYPE=Release
fi

# Build the binary
echo "🔧 Compiling demucs.cpp.main..."
cd "$BUILD_DIR"
make -j8 demucs.cpp.main

# Verify the binary was created
if [ ! -f "$BUILD_DIR/demucs.cpp.main" ]; then
    echo "❌ Error: demucs.cpp.main binary not found"
    exit 1
fi

# Copy binary to app Resources
echo "📦 Copying binary to app bundle..."
RESOURCES_DIR="$BUILT_PRODUCTS_DIR/$PRODUCT_NAME.app/Contents/Resources"
mkdir -p "$RESOURCES_DIR"
cp "$BUILD_DIR/demucs.cpp.main" "$RESOURCES_DIR/demucs.cpp.main"

# Sign the binary with the same identity as the app
if [ -n "$CODE_SIGN_IDENTITY" ] && [ "$CODE_SIGN_IDENTITY" != "-" ]; then
    echo "✍️  Signing binary..."
    codesign --force --sign "$CODE_SIGN_IDENTITY" "$RESOURCES_DIR/demucs.cpp.main"
fi

echo "✅ demucs.cpp build complete!"
