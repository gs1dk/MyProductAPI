#!/usr/bin/env bash
# Minimal SDP catalogue workflow for GS1 Denmark My Products (UAT).
# Mirrors examples/sync.py: fetch a batch of SDP keys, then hydrate details.
#
# Usage:
#   API_TOKEN=eyJ... ./token.sh
# or let the script log in for you by setting API_USER_EMAIL / API_PASSWORD (and optional API_GLN).
#
# To adapt this workflow to the RDP endpoints, replace the "Sdp" prefix with "Rdp" in the paths below.

set -euo pipefail

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required for this sample" >&2
  exit 1
fi

API_HOST=${API_HOST:-https://uat-productapi.gs1tradesync.dk}
API_TOKEN=${API_TOKEN:-}
API_USER_EMAIL=${API_USER_EMAIL:-}
API_PASSWORD=${API_PASSWORD:-}
API_GLN=${API_GLN:-}
BATCH_SIZE=${BATCH_SIZE:-1000}

ensure_token() {
  if [[ -n $API_TOKEN ]]; then
    return
  fi
  if [[ -z $API_USER_EMAIL || -z $API_PASSWORD ]]; then
    echo "Set API_TOKEN or provide API_USER_EMAIL and API_PASSWORD." >&2
    exit 1
  fi
  local payload
  if [[ -n $API_GLN ]]; then
    payload=$(printf '{"UserEmail":"%s","Password":"%s","Gln":"%s"}' "$API_USER_EMAIL" "$API_PASSWORD" "$API_GLN")
  else
    payload=$(printf '{"UserEmail":"%s","Password":"%s"}' "$API_USER_EMAIL" "$API_PASSWORD")
  fi
  local raw
  raw=$(curl -sS "$API_HOST/Account/Token" \
    -H 'Content-Type: application/json' \
    -d "$payload")
  API_TOKEN=${raw%"}
  API_TOKEN=${API_TOKEN#"}
  if [[ -z $API_TOKEN ]]; then
    echo "Failed to retrieve bearer token" >&2
    exit 1
  fi
}

post_json() {
  local path=$1
  local body=$2
  curl -sS "$API_HOST$path" \
    -H "Authorization: Bearer $API_TOKEN" \
    -H 'Content-Type: application/json' \
    -d "$body"
}

echo "Running SDP workflow (swap Sdp->Rdp to hit recipient endpoints)"
ensure_token

sync_json=$(post_json "/SdpCatalogueItemSync/All" "{\"BatchSize\":$BATCH_SIZE}")
count=$(jq '.Items | length' <<<"$sync_json")
echo "Fetched $count source keys"
next_offset=$(jq -r '.NextOffset // empty' <<<"$sync_json")
if [[ -n $next_offset ]]; then
  echo "Next offset: $next_offset"
fi

ids_json=$(jq '[.Items[].Id] | map(select(. != null))[:5]' <<<"$sync_json")
if [[ $ids_json == '[]' ]]; then
  echo "No SDP items returned; try adjusting BatchSize or filters." >&2
  exit 1
fi

payload=$(jq -n --argjson ids "$ids_json" '{Ids: $ids}')
many_json=$(post_json "/SdpCatalogueItem/Many" "$payload")
Sample_ID=$(jq -r '.Items[0].CatalogueItemInfo.Id // "n/a"' <<<"$many_json")
Sample_GTIN=$(jq -r '.Items[0].TradeItem.Gtin // "n/a"' <<<"$many_json")
echo "Sample SDP item Id: $Sample_ID"
echo "GTIN: $Sample_GTIN"
