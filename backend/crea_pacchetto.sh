#!/usr/bin/env bash
# Crea il pacchetto per il mini PC: due binari Linux (arm64 e x64), Dockerfile,
# compose, script di installazione e istruzioni. Nessun SDK o sorgente Dart
# serve sul mini PC.
set -euo pipefail

cd "$(dirname "$0")"

DART=${DART:-dart}
VERSIONE=$(grep '^version:' pubspec.yaml | awk '{print $2}')
USCITA="dist/lumenos-$VERSIONE"
PACCHETTO="dist/lumenos-$VERSIONE-linux.tar.gz"

rm -rf "$USCITA"
mkdir -p "$USCITA/bin" "$USCITA/config"

echo "Compilo per Linux arm64..."
"$DART" compile exe bin/lumenos.dart --target-os=linux --target-arch=arm64 \
  -o "$USCITA/bin/lumenos-linux-arm64" >/dev/null

echo "Compilo per Linux x64..."
"$DART" compile exe bin/lumenos.dart --target-os=linux --target-arch=x64 \
  -o "$USCITA/bin/lumenos-linux-x64" >/dev/null

cp pacchetto/Dockerfile pacchetto/compose.yaml pacchetto/installa.sh "$USCITA/"
cp pacchetto/INSTALLA.md "$USCITA/"
cp pacchetto/config.json "$USCITA/config/config.json"
cp config/config.esempio.json "$USCITA/config/" 2>/dev/null || true
chmod +x "$USCITA/installa.sh"

cd dist
tar -czf "$(basename "$PACCHETTO")" "$(basename "$USCITA")"
cd ..

echo "Pacchetto pronto: backend/$PACCHETTO"
ls -lh "$PACCHETTO"
