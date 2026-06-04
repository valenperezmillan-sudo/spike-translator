#!/bin/bash
# Compila el spike, lo empaqueta en una .app y la instala en /Applications.
#
# - Build local en ./build (útil para inspeccionar).
# - La copia "viva" vive en /Applications/SpikeTranslator.app: ubicación estable,
#   fuera de Google Drive (Drive sync puede tocar metadatos y romper la firma).
# - Si /Applications ya tiene la app, en rebuilds solo se reemplaza el binario
#   interno y se vuelve a firmar. Esto preserva mejor el permiso de Accesibilidad
#   que rehacer el bundle completo.
set -e

cd "$(dirname "$0")"

APP_NAME="SpikeTranslator"
BUILD_APP="build/${APP_NAME}.app"
INSTALL_APP="/Applications/${APP_NAME}.app"
BUILD_BIN="${BUILD_APP}/Contents/MacOS/${APP_NAME}"
SIGN_IDENTITY="SpikeTranslator Dev"  # certificado estable creado por create-codesign-cert.sh

# Buscamos el SHA-1 de la primera identidad válida con ese nombre. Usamos el hash
# en lugar del nombre para evitar el error "ambiguous" si hubiera duplicados en
# el llavero (puede pasar por intentos previos de creación de cert que dejaron restos).
SIGN_HASH=$(security find-identity -v -p codesigning | grep "\"${SIGN_IDENTITY}\"" | head -1 | awk '{print $2}')

if [ -n "${SIGN_HASH}" ]; then
    SIGN_ARG="${SIGN_HASH}"
    echo "🔏 Firmando con identidad estable: ${SIGN_IDENTITY} (${SIGN_HASH})"
else
    SIGN_ARG="-"
    echo "⚠️  No encontré la identidad \"${SIGN_IDENTITY}\" — firmando ad-hoc."
    echo "   Para que el permiso de Accesibilidad persista entre rebuilds, ejecuta:"
    echo "   ./create-codesign-cert.sh"
fi

echo "🧹 Limpiando build local anterior..."
rm -rf build
mkdir -p "${BUILD_APP}/Contents/MacOS"

echo "🔨 Compilando..."
swiftc -O Sources/main.swift -o "${BUILD_BIN}" \
    -framework AppKit -framework Carbon -framework Security

echo "📝 Escribiendo Info.plist..."
cat > "${BUILD_APP}/Contents/Info.plist" <<PLIST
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

echo "✍️  Firmando build local..."
codesign --force --deep --sign "${SIGN_ARG}" "${BUILD_APP}"

# --- Instalación en /Applications -------------------------------------------
if [ -d "${INSTALL_APP}" ]; then
    echo "🔁 /Applications ya tiene la app — cierro instancia y reemplazo binario..."
    pkill -x "${APP_NAME}" 2>/dev/null || true
    sleep 0.3
    cp "${BUILD_BIN}" "${INSTALL_APP}/Contents/MacOS/${APP_NAME}"
    cp "${BUILD_APP}/Contents/Info.plist" "${INSTALL_APP}/Contents/Info.plist"
    codesign --force --sign "${SIGN_ARG}" "${INSTALL_APP}"
    if [ "${SIGN_ARG}" = "-" ]; then
        echo "   (firma ad-hoc: si Accesibilidad se cae, tccutil reset Accessibility com.valentina.spiketranslator)"
    fi
else
    echo "📦 Instalando en /Applications por primera vez..."
    cp -R "${BUILD_APP}" "${INSTALL_APP}"
fi

echo ""
echo "✅ Listo."
echo "   Instalada en: ${INSTALL_APP}"
echo "   Para lanzar:  open \"${INSTALL_APP}\""
echo "   Logs:         ~/Library/Logs/SpikeTranslator.log"
