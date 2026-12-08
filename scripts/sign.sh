#!/usr/bin/env bash
# Signs a rules file into the file Spark downloads.
#
#   SIGNING_KEY=<Ed25519 private key, PEM> scripts/sign.sh <kind> <rules> <published file>
#
# The serial is one more than the one in the file being replaced, so Spark never goes back to older
# rules. The payload is kept as a string, so its bytes are exactly the ones signed.
set -euo pipefail

KIND="$1"
RULES="$2"
PUBLISHED="$3"
: "${SIGNING_KEY:?SIGNING_KEY must hold the private key}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"

bash "$HERE/scripts/check-rules.sh" "$RULES"
PREVIOUS=0
if [ -f "$PUBLISHED" ]; then
  PREVIOUS="$(jq -r '.payload | fromjson | .serial' "$PUBLISHED")"
fi
SERIAL=$((PREVIOUS + 1))

PAYLOAD="$(jq -c \
  --arg kind "$KIND" \
  --argjson serial "$SERIAL" \
  --arg published "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  '{schema: 1, kind: $kind, serial: $serial, published: $published, rules: .}' "$RULES")"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
(umask 077 && printf '%s\n' "$SIGNING_KEY" > "$WORK/key.pem")
printf '%s' "$PAYLOAD" > "$WORK/payload"
openssl pkeyutl -sign -inkey "$WORK/key.pem" -rawin -in "$WORK/payload" -out "$WORK/signature"
# The key must be the one whose public half is published here and built into Spark.
openssl pkeyutl -verify -pubin -inkey "$HERE/keys/signing-key.pub.pem" -rawin \
  -in "$WORK/payload" -sigfile "$WORK/signature" > /dev/null

mkdir -p "$(dirname "$PUBLISHED")"
jq -n --arg payload "$PAYLOAD" --arg signature "$(base64 -w0 "$WORK/signature")" \
  '{payload: $payload, signature: $signature}' > "$PUBLISHED"
echo "Signed $PUBLISHED (serial $SERIAL)"
