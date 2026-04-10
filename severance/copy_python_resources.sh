#!/bin/bash
# Copy Python resources to app bundle
# This script is run as part of the Xcode build process
# VERSION: 2.0 - WITH BUNDLED SITE-PACKAGES

echo "📦 Copying Python resources to app bundle... [v2.0]"

RESOURCES_DIR="${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app/Contents/Resources"

# Create Resources directory if it doesn't exist
mkdir -p "${RESOURCES_DIR}"

# Copy Python runtime (using ditto to handle extended attributes properly)
echo "  → Copying Python runtime..."
if [ -d "${SRCROOT}/severance/Resources/python" ]; then
    ditto "${SRCROOT}/severance/Resources/python" "${RESOURCES_DIR}/python"
else
    echo "  ⚠️  Warning: Python runtime not found at ${SRCROOT}/severance/Resources/python"
fi

# Copy bundled site-packages
echo "  → Copying bundled site-packages..."
echo "  DEBUG: Checking path: ${SRCROOT}/severance/Resources/site-packages"
if [ -d "${SRCROOT}/severance/Resources/site-packages" ]; then
    echo "  📦 Copying site-packages (this may take a moment)..."
    ditto "${SRCROOT}/severance/Resources/site-packages" "${RESOURCES_DIR}/site-packages" || echo "  ⚠️  ditto failed with exit code $?"
    echo "  ✅ Copied $(du -sh "${SRCROOT}/severance/Resources/site-packages" 2>/dev/null | cut -f1) of site-packages"
else
    echo "  ⚠️  Warning: site-packages not found at ${SRCROOT}/severance/Resources/site-packages"
    echo "  DEBUG: SRCROOT=${SRCROOT}"
    ls -la "${SRCROOT}/severance/Resources/" 2>&1 | head -10
fi

# Copy Python wrapper script
echo "  → Copying demucs_wrapper.py..."
if [ -f "${SRCROOT}/severance/Resources/demucs_wrapper.py" ]; then
    cp "${SRCROOT}/severance/Resources/demucs_wrapper.py" "${RESOURCES_DIR}/"
else
    echo "  ⚠️  Warning: demucs_wrapper.py not found"
fi

# Copy requirements.txt (not needed anymore but keep for reference)
echo "  → Copying requirements.txt..."
if [ -f "${SRCROOT}/severance/Resources/requirements.txt" ]; then
    cp "${SRCROOT}/severance/Resources/requirements.txt" "${RESOURCES_DIR}/"
else
    echo "  ⚠️  Warning: requirements.txt not found"
fi

echo "✅ Python resources copied successfully"
