#!/usr/bin/env bash
set -euo pipefail

CERT_DIR="/home/vagrant/wordpress-rudyi/nginx-conf"
CERT_FILE="${CERT_DIR}/rudyi.crt"
KEY_FILE="${CERT_DIR}/rudyi.key"
DAYS_LEFT_SEC=$((30 * 86400))

if [[ "${1:-}" != "--force" ]] && openssl x509 -checkend "${DAYS_LEFT_SEC}" -noout -in "${CERT_FILE}" >/dev/null 2>&1; then
  echo "[$(date -Is)] Certificate ${CERT_FILE} is still valid for >30 days. Renewal skipped."
  exit 0
fi

echo "[$(date -Is)] Renewing self-signed SSL certificate for rudyi.local..."
openssl req -new -x509 -key "${KEY_FILE}" -out "${CERT_FILE}" -days 365 \
  -subj "/C=UA/ST=Lviv/L=Lviv/O=LPNU/OU=CAD/CN=rudyi.local" \
  -addext "subjectAltName=DNS:rudyi.local,DNS:www.rudyi.local,IP:127.0.0.1,IP:192.168.56.10"
chmod 600 "${KEY_FILE}"

cd /home/vagrant/wordpress-rudyi
docker compose exec -T webserver-rudyi nginx -s reload
echo "[$(date -Is)] Certificate renewed and Nginx reloaded."
