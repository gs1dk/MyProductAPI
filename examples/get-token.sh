#!/usr/bin/env bash
# Helper to request a bearer token from /Account/Token.
# Usage:
#   USER_EMAIL=you@example.com PASSWORD='secret' ./get-token.sh

set -euo pipefail

API_HOST=${API_HOST:-https://uat-productapi.gs1tradesync.dk}
USER_EMAIL=${USER_EMAIL:?USER_EMAIL is required}
PASSWORD=${PASSWORD:?PASSWORD is required}
GLN=${GLN:-}

if [[ -n $GLN ]]; then
  payload=$(printf '{"UserEmail":"%s","Password":"%s","Gln":"%s"}' "$USER_EMAIL" "$PASSWORD" "$GLN")
else
  payload=$(printf '{"UserEmail":"%s","Password":"%s"}' "$USER_EMAIL" "$PASSWORD")
fi

response=$(curl -sS "$API_HOST/Account/Token" \
  -H 'Content-Type: application/json' \
  -d "$payload")

token=${response%"}
token=${token#"}

echo "$token"
