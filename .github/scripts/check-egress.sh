#!/usr/bin/env bash
set -u

exit_node="${TAILSCALE_IP:?TAILSCALE_IP is not set}"
deadline=$((SECONDS + 180))
attempt=0

while (( SECONDS < deadline )); do
  attempt=$((attempt + 1))
  status="$(sudo tailscale status || true)"
  line="$(printf '%s\n' "$status" | awk -v ip="$exit_node" '$1 == ip { print; exit }')"
  connected=0
  if printf '%s\n' "$line" | grep -q 'active; exit node'; then
    connected=1
  fi
  echo "attempt $attempt: connected=$connected"

  if (( connected == 1 )); then
    info="$(curl -4 --max-time 15 -sS https://ipinfo.io/json || true)"
    ip="$(printf '%s\n' "$info" | sed -n 's/.*"ip": "\([^"]*\)".*/\1/p')"
    country="$(printf '%s\n' "$info" | sed -n 's/.*"country": "\([^"]*\)".*/\1/p')"
    echo "country: ${country:-<failed>}"
    if [[ "$country" == "TH" && "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "exit node connected and IP is in Thailand"
      exit 0
    fi
    echo "IP is not confirmed in Thailand; retrying"
  else
    echo "exit node is not connected yet; retrying"
  fi
  sleep 2
done

echo "timed out waiting for the exit node connection and a Thailand IP"
exit 1
