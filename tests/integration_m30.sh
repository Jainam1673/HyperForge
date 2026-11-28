#!/usr/bin/env bash
# M30 integration: HPC breadth and gated families.
# Run with: pixi run test-hpc
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN="$ROOT/hyperforge"
TMPD="$(mktemp -d /tmp/opencode/hf-hpc.XXXXXX 2>/dev/null || mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
# shellcheck source=/dev/null
source "$ROOT/scripts/gpu-env.sh"
pass=0; fail=0
check_status() {
  local expected="$1"; local label="$2"; shift 2
  set +e
  (cd "$TMPD/workspace" && "$@") >"$TMPD/stdout" 2>"$TMPD/stderr"
  local got=$?; set -e
  if [ "$got" -ne "$expected" ]; then
    echo "FAIL [$label]: expected $expected, got $got"; cat "$TMPD/stdout" "$TMPD/stderr"; fail=$((fail+1))
  else pass=$((pass+1)); fi
}
check_output() {
  local pattern="$1"; local label="$2"
  if grep -qF "$pattern" "$TMPD/stdout"; then pass=$((pass+1)); else
    echo "FAIL [$label]: missing '$pattern'"; fail=$((fail+1)); fi
}
bash "$ROOT/scripts/mojo.sh" build -I "$ROOT/src" "$ROOT/src/main.mojo" -o "$BIN"
"$BIN" init "$TMPD/workspace" >/dev/null
check_status 0 "hpc" "$BIN" hpc full 1024 5
check_output "hyperforge-hpc-full-v1" "hpc schema"
check_output "cpu_bytes_per_second:" "cpu throughput"
check_output "memory:            NOT_TESTED" "memory honesty"
check_output "parallelism:       NOT_IMPLEMENTED" "parallelism honesty"
check_output "amd  [NOT_TESTED]" "amd honesty"
check_output "apple_silicon" "apple honesty"
check_status 0 "gated" "$BIN" gated status
check_output "AutoGenAI  [BLOCKED_BY_MAX_INTERFACE]" "autogenai gated"
check_output "SciLLM  [BLOCKED_BY_MAX_INTERFACE]" "scillm gated"
check_output "SciGenAI  [BLOCKED_BY_MAX_INTERFACE]" "scigenai gated"
check_output "no fake generation or inference command is registered" "gated honesty"
check_status 0 "version" "$BIN" --version
check_output "hyperforge 0.1.0 (M30)" "version text"
check_status 2 "bad hpc" "$BIN" hpc nonsense
check_status 2 "bad gated" "$BIN" gated nonsense
count=$(grep -c '|hpc_outcome|' "$TMPD/workspace/experiments/hf-journal.hfj" || true)
if [ "$count" -eq 1 ]; then pass=$((pass+1)); else echo "FAIL [journal]: hpc records $count"; fail=$((fail+1)); fi
echo "hpc/gated integration: $pass passed, $fail failed"
if [ "$fail" -ne 0 ]; then exit 1; fi
