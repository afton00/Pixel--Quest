#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

godot_command="${GODOT:-godot}"
test_port="${NEXORIA_TEST_PORT:-17450}"
transport="${NEXORIA_TRANSPORT:-enet}"
server_project="${NEXORIA_TEST_SERVER_PROJECT:-.}"
client_project="${NEXORIA_TEST_CLIENT_PROJECT:-.}"
log_dir="$(mktemp -d)"
pids=()
cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  rm -r -- "$log_dir"
}
trap cleanup EXIT
export XDG_DATA_HOME="$log_dir/userdata"
mkdir -p "$XDG_DATA_HOME"

server_args=("--port=$test_port" "--save-dir=$log_dir/progresso")
client_args=("--port=$test_port")
if [[ "$transport" == wss ]]; then
  openssl req -x509 -newkey rsa:2048 -nodes -keyout "$log_dir/key.pem" -out "$log_dir/cert.pem"     -days 1 -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
  server_args+=("--tls-cert=$log_dir/cert.pem" "--tls-key=$log_dir/key.pem")
  client_args+=("--remote=wss://localhost:$test_port" "--tls-ca=$log_dir/cert.pem")
elif [[ "$transport" != enet ]]; then
  printf 'Transporte inválido: %s\n' "$transport" >&2
  exit 2
fi

start_server() {
  "$godot_command" --headless --path "$server_project" -- --server "${server_args[@]}" >"$1" 2>&1 &
  server_pid="$!"
  pids+=("$server_pid")
  for ((attempt=0; attempt<60; attempt++)); do
    if rg -q 'servidor .* ouvindo' "$1"; then
      return
    fi
    if ! kill -0 "$server_pid" 2>/dev/null; then
      break
    fi
    sleep 0.1
  done
  cat "$1" >&2
  return 1
}

run_client() {
  local log="$1"
  shift
  "$godot_command" --headless --path "$client_project" --script tests/network_client.gd -- --join "${client_args[@]}" "$@" >"$log" 2>&1 &
  client_pid="$!"
  pids+=("$client_pid")
}

status=0
start_server "$log_dir/server"
run_client "$log_dir/lead" --lead
lead_pid="$client_pid"
for ((attempt=0; attempt<70; attempt++)); do
  if rg -q 'cliente .* conectado' "$log_dir/server"; then
    break
  fi
  sleep 0.1
done
run_client "$log_dir/observer"
wait "$lead_pid" || status=1
wait "$client_pid" || status=1
kill "$server_pid"
wait "$server_pid" || true

if [[ "$status" == 0 ]]; then
  start_server "$log_dir/restarted"
  release_file="$log_dir/duplicate-finished"
  run_client "$log_dir/lead-reconnect" --lead --reconnect --hold-session "--release-file=$release_file"
  lead_pid="$client_pid"
  for ((attempt=0; attempt<70; attempt++)); do
    if rg -q 'mantido para teste' "$log_dir/lead-reconnect"; then
      break
    fi
    sleep 0.1
  done
  run_client "$log_dir/duplicate" --lead --reconnect --expect-rejected
  wait "$client_pid" || status=1
  touch "$release_file"
  wait "$lead_pid" || status=1
  run_client "$log_dir/observer-reconnect" --reconnect
  wait "$client_pid" || status=1
fi
cat "$log_dir"/{server,lead,observer}
if [[ -f "$log_dir/restarted" ]]; then
  cat "$log_dir"/{restarted,lead-reconnect,duplicate,observer-reconnect}
fi
if rg -q --glob '!*.pem' --glob '!*.cfg' 'SCRIPT ERROR|^ERROR:' "$log_dir"; then
  exit 1
fi
exit "$status"
