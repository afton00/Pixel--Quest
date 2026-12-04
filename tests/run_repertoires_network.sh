#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

test_port="${NEXORIA_TEST_PORT:-18134}"
test_root="$(mktemp -d)"
godot_bin="${GODOT:-godot}"
pids=()
cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  rm -rf -- "$test_root"
}
trap cleanup EXIT
export XDG_DATA_HOME="$test_root/user"
flags=(--headless --max-fps 60 --script tests/repertoires_network.gd -- "--port=$test_port" "--save-dir=$test_root/progress")
server_args=()
client_args=()
if [[ "${NEXORIA_TRANSPORT:-enet}" == wss ]]; then
  openssl req -x509 -newkey rsa:2048 -nodes -keyout "$test_root/key.pem" -out "$test_root/cert.pem" \
    -days 1 -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
  server_args+=("--tls-key=$test_root/key.pem" "--tls-cert=$test_root/cert.pem")
  client_args+=("--remote=wss://localhost:$test_port" "--tls-ca=$test_root/cert.pem")
fi
start() {
  local name="$1" log="$test_root/$1"
  shift
  "$godot_bin" "${flags[@]}" --server "${server_args[@]}" "$@" > "$log" 2>&1 &
  server_pid="$!"
  pids+=("$server_pid")
  for ((i=0; i<80; i++)); do
    if [[ -f "$log" ]] && rg -q 'servidor (ENet|WSS) ouvindo' "$log"; then return; fi
    if ! kill -0 "$server_pid" 2>/dev/null; then break; fi
    sleep .1
  done
  cat "$test_root/$name"
  return 1
}
clients() {
  local label="$1"
  shift
  "$godot_bin" "${flags[@]}" --join --front "${client_args[@]}" "$@" >"$test_root/$label-front" 2>&1 &
  local first="$!"
  pids+=("$first")
  "$godot_bin" "${flags[@]}" --join "${client_args[@]}" "$@" >"$test_root/$label-back" 2>&1 &
  local second="$!"
  pids+=("$second")
  local status=0
  wait "$first" || status=1
  wait "$second" || status=1
  cat "$test_root/$label-front" "$test_root/$label-back"
  return "$status"
}
start server
clients live
kill "$server_pid"
wait "$server_pid" || true
start restarted --restored
clients after --restored
if rg -q 'SCRIPT ERROR|^ERROR:|^FAIL:' "$test_root"/{server,restarted,live-front,live-back,after-front,after-back}; then
  cat "$test_root"/{server,restarted}
  exit 1
fi
