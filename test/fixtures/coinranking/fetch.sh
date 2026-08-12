#!/bin/bash
set -euo pipefail

BASE_URL="https://api.coinranking.com/v2"
OUT_DIR="fixtures/coinranking"
HEADER="x-access-token: ${COINRANKING_API_KEY}"
mkdir -p "$OUT_DIR"

fetch() {
  local url="$1"
  local outfile="$2"
  local status
  status=$(curl -s -o "$outfile" -w "%{http_code}" -H "$HEADER" "$url")
  if [ "$status" != "200" ]; then
    echo "⚠️  HTTP $status for $url — see $outfile"
  else
    echo "✅ $outfile saved (HTTP $status)"
  fi
  sleep 1.5
}

# coin_detail_nulls.json is hand-authored, not fetched: it is a trimmed detail
# payload with null description/websiteUrl/color/iconUrl and a non-numeric
# price, so the defensive DTO paths are tested against a realistic shape.
fetch "${BASE_URL}/coins?limit=10" "${OUT_DIR}/coins_list.json"
fetch "${BASE_URL}/coins?search=bit" "${OUT_DIR}/coins_search.json"
fetch "${BASE_URL}/coin/Qwsogvtv82FCd" "${OUT_DIR}/coin_detail_btc.json"
fetch "${BASE_URL}/coin/Qwsogvtv82FCd/history?timePeriod=24h" "${OUT_DIR}/coin_history_btc.json"
