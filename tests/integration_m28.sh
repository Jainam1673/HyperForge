#!/usr/bin/env bash
# M30 integration: agentic swarm and world models.
# Run with: pixi run test-agentic-world
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN="$ROOT/hyperforge"
TMPD="$(mktemp -d /tmp/opencode/hf-agentic-world.XXXXXX 2>/dev/null || mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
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
check_status 0 "swarm" "$BIN" swarm run 8 42
check_output "hyperforge-agentic-swarm-v1" "swarm schema"
check_output "Research Planner,AutoML/SciAI specialist,Algorithm Engineer,Systems Optimizer,Experiment Economist,Skeptic/Red Team,Reproducer,Integrator,Orchestrator" "all roles"
check_output "accepted:        true" "accept decision"
check_output "reproduced:      true" "reproduction"
check_output "falsified:       false" "skeptic result"
check_output "sequential role passes; no parallel agents or model-driven roles" "agent honesty"
check_status 0 "world model" "$BIN" worldmodel run 42 48
check_output "hyperforge-world-model-v1" "world schema"
check_output "transition_accuracy:" "transition accuracy"
check_output "coverage:" "coverage"
check_output "reward_mae:" "reward model"
check_output "held-out simulator transitions; no extrapolation" "world honesty"
check_status 0 "version" "$BIN" --version
check_output "hyperforge 0.1.0 (M30)" "version text"
check_status 2 "bad swarm" "$BIN" swarm nonsense
check_status 2 "bad world" "$BIN" worldmodel nonsense
roles=$(grep -c '|swarm_role|' "$TMPD/workspace/experiments/hf-journal.hfj" || true)
if [ "$roles" -eq 9 ]; then pass=$((pass+1)); else echo "FAIL [journal]: expected 9 roles, got $roles"; fail=$((fail+1)); fi
echo "agentic/world integration: $pass passed, $fail failed"
if [ "$fail" -ne 0 ]; then exit 1; fi
