#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

godot_command="${GODOT:-godot}"
test_port="${NEXORIA_TEST_PORT:-17855}"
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
args=("--port=$test_port")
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
  *)
    printf 'Transporte inválido\n' >&2
    exit 2
    ;;
esac
start_server() {
  "$godot_command" --headless --max-fps 60 --path . --script tests/world_network_05.gd -- --server "${args[@]}" "${server_args[@]}" "--save-dir=$test_root/progress" >"$1" 2>&1 &
  server_pid="$!"
  pids+=("$server_pid")
  for ((attempt=0; attempt<80; attempt++)); do
    if rg -q 'servidor (ENet|WSS) ouvindo' "$1"; then return; fi
    if ! kill -0 "$server_pid" 2>/dev/null; then break; fi
    sleep 0.1
  done
  cat "$1"
  return 1
}
run_client() {
  local log="$1"
  shift
  "$godot_command" --headless --max-fps 60 --path . --script tests/world_network_05.gd -- --join "${args[@]}" "${client_args[@]}" "$@" >"$log" 2>&1 &
  client_pid="$!"
  pids+=("$client_pid")
}

status=0
start_server "$test_root/server"
run_client "$test_root/vigia" --lead
vigia="$client_pid"
run_client "$test_root/cartografa"
wait "$vigia" || status=1
wait "$client_pid" || status=1
if [[ "$status" == 0 ]]; then
  kill "$server_pid"
  wait "$server_pid" || true
  start_server "$test_root/restarted"
  run_client "$test_root/restored" --lead --reconnect
  wait "$client_pid" || status=1
fi
cat "$test_root"/{server,vigia,cartografa}
if [[ -f "$test_root/restored" ]]; then
  cat "$test_root"/{restarted,restored}
fi
if ! rg -q "Servidor montou a Floresta" "$test_root/server" || ! rg -q "Servidor descarregou a Floresta" "$test_root/server"; then
  echo "FAIL: servidor deve montar e descarregar a região"
  status=1
fi
if rg -q --glob '!*.cfg' 'SCRIPT ERROR|^ERROR:' "$test_root"; then
  status=1
fi
exit "$status"
