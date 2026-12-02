#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_command="${GODOT:-godot}"
host="${NEXORIA_TEST_HOST:-127.0.0.1}"
port="${NEXORIA_TEST_PORT:-17476}"
work="$(mktemp -d)"
pids=()
cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  rm -r -- "$work"
}
trap cleanup EXIT
export XDG_DATA_HOME="$work/dados"
mkdir -p "$XDG_DATA_HOME"
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$work/key.pem" -out "$work/cert.pem"   -days 1 -subj /CN=Nexoria-Teste -addext "subjectAltName=IP:$host" >/dev/null 2>&1

"$godot_command" --headless --max-fps 60 --path . -- --server "--port=$port" "--bind=$host"   "--tls-cert=$work/cert.pem" "--tls-key=$work/key.pem" "--save-dir=$work/servidor" >"$work/server" 2>&1 &
pids+=("$!")
for ((attempt=0; attempt<65; attempt++)); do
  if rg -q 'servidor WSS ouvindo' "$work/server"; then break; fi
  sleep .10
done
if ! rg -q 'servidor WSS ouvindo' "$work/server"; then
  cat "$work/server"
  exit 1
fi

for side in west east; do
  action=()
  if [[ "$side" == west ]]; then action+=(--lead); fi
  "$godot_command" --headless --max-fps 60 --path . --script tests/cistern_client.gd --     "--endpoint=wss://$host:$port" "--tls-ca=$work/cert.pem" "--fixture=$work/servidor"     "${action[@]}" >"$work/$side" 2>&1 &
  pids+=("$!")
done
status=0
for pid in "${pids[@]:1}"; do
  wait "$pid" || status=1
done
cat "$work"/{server,west,east}
if rg -q 'SCRIPT ERROR|^ERROR:' "$work"/{server,west,east}; then exit 1; fi
exit "$status"
