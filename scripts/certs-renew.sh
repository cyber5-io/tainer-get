#!/bin/sh
# Renews the *.tainer.me certificate with lego and publishes it for certsync
# (every installed tainer fetches it daily from get.tainer.dev/tainer.me/).
# Runs from cron on the get.tainer.dev Enhance site; enhance-build.sh installs
# this script to $HOME/certs-renew.sh on every deploy, so git is the source of
# truth. The Bunny DNS key is NOT in this public repo: it lives in
# $HOME/certs-renew.env (`BUNNY_API_KEY=...`), created by hand on the server.
set -eu

. "$HOME/certs-renew.env"
: "${BUNNY_API_KEY:?BUNNY_API_KEY missing from $HOME/certs-renew.env}"
export BUNNY_API_KEY

LEGO_PATH="$HOME/.lego"
WEBROOT="$HOME/tainer-me-certs"
EMAIL="leni@cyber5.net"

# lego v5 (flags live on the command; `renew` was folded into `run`):
# issues on first use, renews after, and only touches the network
# inside the renewal window
"$HOME/lego" run --accept-tos --email "$EMAIL" --dns bunny \
  --domains '*.tainer.me' --domains 'tainer.me' \
  --path "$LEGO_PATH" --renew-days 30

CRT="$LEGO_PATH/certificates/_.tainer.me.crt"
KEY="$LEGO_PATH/certificates/_.tainer.me.key"

# publish only when content changed
NEW_SHA=$(sha256sum "$CRT" | cut -d' ' -f1)
OLD_SHA=$(sed -n 's/.*"sha256": *"\([0-9a-f]*\)".*/\1/p' "$WEBROOT/fingerprint.json" 2>/dev/null || true)
[ "$NEW_SHA" = "$OLD_SHA" ] && exit 0

NOT_AFTER=$(openssl x509 -in "$CRT" -noout -enddate | cut -d= -f2 | xargs -I{} date -u -d "{}" +%Y-%m-%dT%H:%M:%SZ)
SERIAL=$(openssl x509 -in "$CRT" -noout -serial | cut -d= -f2)
mkdir -p "$WEBROOT"
cp "$CRT" "$WEBROOT/fullchain.pem.tmp" && mv "$WEBROOT/fullchain.pem.tmp" "$WEBROOT/fullchain.pem"
cp "$KEY" "$WEBROOT/privkey.pem.tmp"   && mv "$WEBROOT/privkey.pem.tmp"   "$WEBROOT/privkey.pem"
chmod 644 "$WEBROOT/fullchain.pem"
chmod 644 "$WEBROOT/privkey.pem"
printf '{\n  "sha256": "%s",\n  "notAfter": "%s",\n  "serial": "%s",\n  "generated": "%s"\n}\n' \
  "$NEW_SHA" "$NOT_AFTER" "$SERIAL" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  > "$WEBROOT/fingerprint.json.tmp" && mv "$WEBROOT/fingerprint.json.tmp" "$WEBROOT/fingerprint.json"
