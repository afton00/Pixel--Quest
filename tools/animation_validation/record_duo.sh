#!/usr/bin/env bash
set -euo pipefail
revision="${1:?Forneça o diretório da revisão}"
output="${2:?Forneça o diretório das evidências}"
label="${3:?Forneça antes ou depois}"
test_port="${NEXORIA_TEST_PORT:-18196}"
script="$(cd "$(dirname "$0")" && pwd)/capture_duo.gd"
godot_bin="${GODOT:-godot}"
scratch="$(mktemp -d)"
pids=()
cleanup() {
	for pid in "${pids[@]}"; do
		kill "$pid" 2>/dev/null || true
		wait "$pid" 2>/dev/null || true
	done
	rm -rf -- "$scratch"
}
trap cleanup EXIT
export XDG_DATA_HOME="$scratch/user"
base=(--path "$revision" --script "$script")
args=("--port=$test_port" "--save-dir=$scratch/progress")
mkdir -p "$output/$label" "$output/testes"
"$godot_bin" --headless "${base[@]}" -- --server "${args[@]}" > "$output/testes/dupla-$label-servidor.log" 2>&1 &
pids+=("$!")
ready=false
for attempt in {1..80}; do
	if rg -q 'servidor ENet ouvindo' "$output/testes/dupla-$label-servidor.log"; then
		ready=true
		break
	fi
	if ! kill -0 "${pids[0]}" 2>/dev/null; then break; fi
	sleep .10
done
if [[ "$ready" != true ]]; then
	cat "$output/testes/dupla-$label-servidor.log"
	exit 1
fi
"$godot_bin" --headless "${base[@]}" -- --join "${args[@]}" > "$output/testes/dupla-$label-companheiro.log" 2>&1 &
peer="$!"
pids+=("$peer")
"$godot_bin" --audio-driver Dummy --resolution 1024x640 	--write-movie "$output/$label-dupla.avi" --fixed-fps 12 "${base[@]}" -- --join --observer 	"--output=$output/$label/20-15.png" "${args[@]}" > "$output/testes/dupla-$label-observador.log" 2>&1 &
observer="$!"
pids+=("$observer")
status=0
wait "$observer" || status=1
wait "$peer" || status=1
for logfile in "$output"/testes/dupla-"$label"-*.log; do
	if rg -n 'SCRIPT ERROR|^FAIL:|^ERROR:' "$logfile"; then status=1; fi
done
tail -n 12 "$output/testes/dupla-$label-observador.log"
exit "$status"
