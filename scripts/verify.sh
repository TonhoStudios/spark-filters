#!/usr/bin/env bash
# Checks the signature of a published file with the published key and prints what it says.
#
#   scripts/verify.sh published/shield.json
set -euo pipefail

PUBLISHED="$1"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
jq -j '.payload' "$PUBLISHED" > "$WORK/payload"
# Line ends are dropped so jq on Windows (which writes \r\n) works too.
jq -j '.signature' "$PUBLISHED" | tr -d '\r\n' | base64 -d > "$WORK/signature"
openssl pkeyutl -verify -pubin -inkey "$HERE/keys/signing-key.pub.pem" -rawin \
  -in "$WORK/payload" -sigfile "$WORK/signature"
jq . "$WORK/payload"
