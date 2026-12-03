#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

godot_command="${GODOT:-godot}"
test_port="${NEXORIA_TEST_PORT:-17890}"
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
base=(--headless --max-fps 60 --path . --script tests/campaign_network_09.gd -- "--port=$test_port" "--save-dir=$test_root/progress")
if [[ "${NEXORIA_TEAM_SITE:-academy}" == cistern ]]; then base+=(--cisterna); fi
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
  "$godot_command" "${base[@]}" --server "${server_args[@]}" "${@:2}" >"$1" 2>&1 &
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
"$godot_command" "${base[@]}" --join "${client_args[@]}" >"$test_root/west" 2>&1 &
west="$!"
pids+=("$west")
"$godot_command" "${base[@]}" --join --other "${client_args[@]}" >"$test_root/east" 2>&1 &
east="$!"
pids+=("$east")
wait "$west" || status=1
wait "$east" || status=1
if [[ "$status" == 0 ]]; then
  kill "$server_pid"
  wait "$server_pid" || true
  start_server "$test_root/restarted" --reconnect
  "$godot_command" "${base[@]}" --join --reconnect "${client_args[@]}" >"$test_root/west-restored" 2>&1 || status=1
  "$godot_command" "${base[@]}" --join --reconnect --other "${client_args[@]}" >"$test_root/east-restored" 2>&1 || status=1
fi
for log in "$test_root"/{server,west,east,restarted,west-restored,east-restored}; do
  if [[ -f "$log" ]]; then
    cat "$log"
    if rg -q 'SCRIPT ERROR|^ERROR:' "$log"; then status=1; fi
  fi
done
exit "$status"
