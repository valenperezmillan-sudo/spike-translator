#!/bin/bash
# Crea un certificado autofirmado para firmar SpikeTranslator de forma estable.
#
# Por qué: con firma ad-hoc (codesign -s -) cada rebuild genera un binario con
# distinta "identidad criptográfica" y macOS invalida el permiso de Accesibilidad.
# Con un certificado estable guardado en el llavero, la firma del bundle es
# consistente entre rebuilds y el permiso persiste.
#
# Esto sólo hay que ejecutarlo UNA VEZ por Mac (o cuando caduque el cert: 10 años).
set -e

CERT_NAME="SpikeTranslator Dev"
LOGIN_KEYCHAIN="${HOME}/Library/Keychains/login.keychain-db"

# 0) Si ya existe una identidad VÁLIDA con ese nombre, no hacemos nada.
if security find-identity -v -p codesigning | grep -q "${CERT_NAME}"; then
    echo "✅ Ya existe una identidad válida \"${CERT_NAME}\" — no hago nada."
    security find-identity -v -p codesigning | grep "${CERT_NAME}"
    exit 0
fi

# Limpieza idempotente: si hay restos de intentos previos (cert sin trust, clave
# huérfana), los borramos antes de crear nuevas entradas.
echo "🧹 Limpiando entradas previas con ese nombre (si las hay)..."
while security delete-identity -c "${CERT_NAME}" "${LOGIN_KEYCHAIN}" 2>/dev/null; do :; done
while security delete-certificate -c "${CERT_NAME}" "${LOGIN_KEYCHAIN}" 2>/dev/null; do :; done

WORK_DIR=$(mktemp -d)
trap "rm -rf '${WORK_DIR}'" EXIT

KEY="${WORK_DIR}/key.pem"
CERT="${WORK_DIR}/cert.pem"
CNF="${WORK_DIR}/ext.cnf"

echo "🔑 Generando clave privada (RSA 2048)..."
openssl genrsa -out "${KEY}" 2048 2>/dev/null

echo "📝 Creando configuración del certificado..."
cat > "${CNF}" <<EOF
[req]
distinguished_name = req_dn
x509_extensions    = v3_codesign
prompt             = no
[req_dn]
CN = ${CERT_NAME}
[v3_codesign]
basicConstraints     = critical,CA:false
keyUsage             = critical,digitalSignature
extendedKeyUsage     = critical,codeSigning
EOF

echo "📜 Generando certificado autofirmado (10 años)..."
openssl req -new -x509 -key "${KEY}" -out "${CERT}" -days 3650 -config "${CNF}"

# Importamos clave y certificado por separado en formato PEM. Evitamos PKCS#12
# porque OpenSSL 3.x lo cifra con providers que `security` de macOS no entiende
# (falla con "MAC verification failed during PKCS12 import" incluso con los
# flags legacy).
echo "📥 Importando clave privada en el llavero login..."
security import "${KEY}" \
    -k "${LOGIN_KEYCHAIN}" \
    -T /usr/bin/codesign \
    -T /usr/bin/security

echo "📥 Importando certificado en el llavero login..."
security import "${CERT}" \
    -k "${LOGIN_KEYCHAIN}" \
    -T /usr/bin/codesign

echo "🤝 Marcando el certificado como confiable para firmar código..."
# trustRoot = "trust this cert as a root CA" (correcto para self-signed).
# Sin -k: las trust settings viven en una DB aparte, no en un llavero concreto.
# Te puede pedir contraseña del Mac para autorizar el cambio de trust settings.
security add-trusted-cert -r trustRoot -p codeSign "${CERT}"

echo ""
echo "✅ Listo. Identidades disponibles para firmar:"
security find-identity -v -p codesigning
echo ""
echo "Siguiente paso: ./build.sh (ya está configurado para usar \"${CERT_NAME}\")."
