#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

godot_command="${GODOT:-godot}"
test_port="${NEXORIA_TEST_PORT:-17860}"
test_root="$(mktemp -d)"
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
mkdir -p "$XDG_DATA_HOME"
base=(--headless --max-fps 60 --path . --script tests/academy_08.gd -- "--port=$test_port" "--save-dir=$test_root/progress")
server_args=()
client_args=()
case "${NEXORIA_TRANSPORT:-enet}" in
  enet) ;;
  wss)
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$test_root/key.pem" -out "$test_root/cert.pem" \
      -days 1 -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
    server_args+=("--tls-key=$test_root/key.pem" "--tls-cert=$test_root/cert.pem")
    client_args+=("--remote=wss://localhost:$test_port" "--tls-ca=$test_root/cert.pem")
    ;;
  *) exit 2 ;;
esac

start_server() {
  "$godot_command" "${base[@]}" --server "${server_args[@]}" >"$1" 2>&1 &
  server_pid="$!"
  pids+=("$server_pid")
  for ((attempt=0; attempt<100; attempt++)); do
    if [[ -f "$1" ]] && rg -q 'servidor (ENet|WSS) ouvindo' "$1"; then return; fi
    if ! kill -0 "$server_pid" 2>/dev/null; then break; fi
    sleep 0.1
  done
  cat "$1"
  return 1
}

status=0
start_server "$test_root/server"
"$godot_command" "${base[@]}" --join "${client_args[@]}" >"$test_root/lead" 2>&1 &
lead="$!"
pids+=("$lead")
"$godot_command" "${base[@]}" --join --other "${client_args[@]}" >"$test_root/other" 2>&1 &
other="$!"
pids+=("$other")
wait "$lead" || status=1
wait "$other" || status=1
if [[ "$status" == 0 ]]; then
  kill "$server_pid"
  wait "$server_pid" || true
  start_server "$test_root/restarted"
  "$godot_command" "${base[@]}" --join --reconnect "${client_args[@]}" >"$test_root/reconnect" 2>&1 || status=1
fi
cat "$test_root"/{server,lead,other}
if [[ -f "$test_root/reconnect" ]]; then
  cat "$test_root"/{restarted,reconnect}
fi
if rg -q --glob '!*.cfg' 'SCRIPT ERROR|^ERROR:' "$test_root"/{server,lead,other}; then
  status=1
fi
if [[ -f "$test_root/reconnect" ]] && rg -q 'SCRIPT ERROR|^ERROR:' "$test_root"/{restarted,reconnect}; then
  status=1
fi
exit "$status"
