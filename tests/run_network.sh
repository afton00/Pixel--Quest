#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

godot_command="${GODOT:-godot}"
test_port="${NEXORIA_TEST_PORT:-17450}"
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

"$godot_command" --headless --path . -- --server "--port=$test_port" >"$log_dir/server" 2>&1 &
pids+=("$!")
for ((attempt=0; attempt<60; attempt++)); do
  if rg -q 'servidor ENet ouvindo' "$log_dir/server"; then
    break
  fi
  if ! kill -0 "${pids[0]}" 2>/dev/null; then
    break
  fi
  sleep 0.1
done
if ! rg -q 'servidor ENet ouvindo' "$log_dir/server"; then
  cat "$log_dir/server" >&2
  exit 1
fi

"$godot_command" --headless --path . --script tests/network_client.gd -- --join "--port=$test_port" --lead >"$log_dir/lead" 2>&1 &
pids+=("$!")
for ((attempt=0; attempt<60; attempt++)); do
  if rg -q 'cliente .* conectado' "$log_dir/server"; then
    break
  fi
  sleep 0.1
done
"$godot_command" --headless --path . --script tests/network_client.gd -- --join "--port=$test_port" >"$log_dir/observer" 2>&1 &
pids+=("$!")

status=0
wait "${pids[1]}" || status=1
wait "${pids[2]}" || status=1
cat "$log_dir/server" "$log_dir/lead" "$log_dir/observer"
if rg -q 'SCRIPT ERROR|^ERROR:' "$log_dir/server" "$log_dir/lead" "$log_dir/observer"; then
  exit 1
fi
exit "$status"
