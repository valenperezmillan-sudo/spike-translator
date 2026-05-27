#!/bin/bash
# Compila el spike y lo empaqueta en una .app mínima.
# La .app da una identidad estable para el permiso de Accesibilidad de macOS.
set -e

cd "$(dirname "$0")"

APP_NAME="SpikeTranslator"
APP_DIR="build/${APP_NAME}.app"
MACOS_DIR="${APP_DIR}/Contents/MacOS"

echo "🧹 Limpiando build anterior..."
rm -rf build
mkdir -p "${MACOS_DIR}"

echo "🔨 Compilando..."
swiftc -O Sources/main.swift -o "${MACOS_DIR}/${APP_NAME}" \
    -framework AppKit -framework Carbon -framework Security

echo "📝 Escribiendo Info.plist..."
cat > "${APP_DIR}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>        <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>        <string>com.valentina.spiketranslator</string>
    <key>CFBundleName</key>              <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>       <string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>LSUIElement</key>               <true/>
    <key>LSMinimumSystemVersion</key>    <string>13.0</string>
</dict>
</plist>
PLIST

echo "✍️  Firmando localmente (ad-hoc)..."
codesign --force --deep --sign - "${APP_DIR}"

echo ""
echo "✅ Listo: ${APP_DIR}"
echo "   Para ejecutar y ver logs:"
echo "   ./build/${APP_NAME}.app/Contents/MacOS/${APP_NAME}"
