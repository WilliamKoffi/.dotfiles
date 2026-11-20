#!/usr/bin/env bash
# Start the remote relay once: local HTTP server + one cloudflared quick tunnel.
# Usage: bash relay.sh <slug>
# Serves /tmp/<slug>/remote/scripts/*.sh, stores reports in /tmp/<slug>/remote/reports/.
set -uo pipefail

SLUG="${1:?usage: relay.sh <slug>}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="/tmp/$SLUG/remote"
PORT="${PORT:-$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1])')}"
TOKEN="${TOKEN:-$(python3 -c 'import secrets;print(secrets.token_urlsafe(12))')}"

[ -e "/tmp/$SLUG" ] && [ ! -O "/tmp/$SLUG" ] && { echo "/tmp/$SLUG not owned by $USER"; exit 1; }
mkdir -p "$BASE/scripts" "$BASE/reports" && chmod 700 "/tmp/$SLUG" "$BASE"
command -v cloudflared >/dev/null || { echo "cloudflared not found"; exit 1; }

cleanup() {
  kill "${RELAY_PID:-}" "${TUNNEL_PID:-}" 2>/dev/null
  rm -f "$BASE/url"
  command -v notify-send >/dev/null && notify-send "$SLUG relay" "stopped"
}
trap cleanup EXIT INT TERM

python3 "$HERE/relay.py" "$BASE" "$PORT" "$TOKEN" &
RELAY_PID=$!

cloudflared tunnel --no-autoupdate --url "http://127.0.0.1:$PORT" >"$BASE/tunnel.log" 2>&1 &
TUNNEL_PID=$!

URL=""
for _ in $(seq 1 60); do
  URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$BASE/tunnel.log" | head -n1)
  [ -n "$URL" ] && break
  sleep 1
done
[ -z "$URL" ] && { echo "no tunnel URL; see $BASE/tunnel.log"; exit 1; }

echo "$URL/$TOKEN" > "$BASE/url"
cat <<EOF

Relay up. Scripts: $BASE/scripts   Reports: $BASE/reports

On the remote, once:
  R=$URL/$TOKEN

Then per script (only the name changes):
  curl -fsSL \$R/run/<name> | bash

List available scripts:
  curl -fsSL \$R/

Ctrl-C here stops the relay.
EOF

wait "$RELAY_PID"
