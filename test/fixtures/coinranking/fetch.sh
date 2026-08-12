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

fetch "${BASE_URL}/coins?limit=10" "${OUT_DIR}/coins_list.json"
fetch "${BASE_URL}/coin/Qwsogvtv82FCd" "${OUT_DIR}/coin_detail_btc.json"
fetch "${BASE_URL}/coin/Qwsogvtv82FCd/history?timePeriod=24h" "${OUT_DIR}/coin_history_btc.json"
