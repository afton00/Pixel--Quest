#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_command="${GODOT:-godot}"
test_port="${NEXORIA_TEST_PORT:-17454}"
run_dir="$(mktemp -d)"
pids=()
cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  rm -r -- "$run_dir"
}
trap cleanup EXIT
export XDG_DATA_HOME="$run_dir/userdata"
mkdir -p "$XDG_DATA_HOME" "$run_dir/sync"

"$godot_command" --headless --max-fps 60 --path . -- --server "--port=$test_port" "--save-dir=$run_dir/progresso" >"$run_dir/server" 2>&1 &
pids+=("$!")
for ((attempt=0; attempt<80; attempt++)); do
  if rg -q 'servidor ENet ouvindo' "$run_dir/server"; then
    break
  fi
  sleep 0.10
done
if ! rg -q 'servidor ENet ouvindo' "$run_dir/server"; then
  cat "$run_dir/server"
  exit 1
fi
for slot in {1..12}; do
  "$godot_command" --headless --max-fps 60 --path . --script tests/load_client.gd -- "--port=$test_port" "--slot=$slot" "--sync-dir=$run_dir/sync" >"$run_dir/client-$slot" 2>&1 &
  pids+=("$!")
done
status=0
for pid in "${pids[@]:1}"; do
  wait "$pid" || status=1
done
cat "$run_dir/server" "$run_dir"/client-*
if rg -q 'SCRIPT ERROR|^ERROR:|above the MTU' "$run_dir/server" "$run_dir"/client-*; then
  exit 1
fi
exit "$status"
