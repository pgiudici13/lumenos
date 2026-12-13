#!/usr/bin/env bash
# Installa LumenOS sul mini PC. Serve solo Docker.
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v docker >/dev/null 2>&1; then
  echo "Manca Docker. Installalo prima (docs.docker.com/engine/install)." >&2
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Manca il plugin docker compose." >&2
  exit 1
fi

ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64) BINARIO=bin/lumenos-linux-x64 ;;
  aarch64|arm64) BINARIO=bin/lumenos-linux-arm64 ;;
  *)
    echo "Processore non riconosciuto: $ARCH" >&2
    exit 1
    ;;
esac

if [ ! -f "$BINARIO" ]; then
  echo "Manca $BINARIO: il pacchetto è incompleto." >&2
  exit 1
fi

cp "$BINARIO" bin/lumenos
chmod +x bin/lumenos
echo "Binario per $ARCH pronto."

docker compose up -d --build

echo
echo "Attendo che il backend risponda..."
for _ in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${LUMENOS_PORTA:-8080}/salute" >/dev/null 2>&1; then
    echo "Backend acceso."
    break
  fi
  sleep 1
done

IP=$(hostname -I 2>/dev/null | awk '{print $1}')
if [ -z "${IP:-}" ]; then
  IP=$(ip route get 1.1.1.1 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "src") print $(i + 1)}')
fi

echo
echo "Indirizzo per il tablet: http://${IP:-<ip-del-mini-pc>}:${LUMENOS_PORTA:-8080}"
echo "Token (serve al tablet):"
docker compose exec -T lumenos cat /srv/lumenos/config/segreto.txt
echo
echo "Stato del container:"
docker compose ps
