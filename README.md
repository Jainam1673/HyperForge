# HyperForge

> A single, native Mojo CLI for reproducible AutoML, scientific discovery, and
> **bounded reciprocal search** — no frontend, no server, no database, and no
> Python application code.

**Status:** M00–M30 complete · Mojo `1.2.0` · MAX `26.7.0` ·
`147` unit tests · `516` integration checks · CLI-only · offline core

The complete implementation history and evidence are in
[`docs/engineering/MILESTONES.md`](docs/engineering/MILESTONES.md). The
authoritative per-keyword status is in
[`docs/engineering/CAPABILITY_MATRIX.md`](docs/engineering/CAPABILITY_MATRIX.md).

---

## Why HyperForge

Most AutoML and "self-improving" demos are notebooks with hard-coded numbers.
HyperForge is built on the opposite rule: **every reported improvement is a
measured result from a real execution, stored with its inputs, checksums, and
baseline.** Its long-term thesis is *Reciprocal Meta-Discovery* — AI discovers
better AI, computing systems discover better computing systems, and a third
loop learns which experiments are worth running.

Four properties make it unusual:

- **Native and deterministic.** First-party logic is `.mojo` only. Runs are
  seeded, replayable, and persist to a versioned local journal.
- **Evidence over narrative.** Candidates face explicit baselines and held-out
  data. Negative results are kept, not hidden.
- **Breadth with boundaries.** Every capability family implements a declared
  finite inventory (`TECH_INVENTORY.md`, `EXPANSION_ROADMAP.md`, `OWNER_SCOPE.md`)
  rather than claiming an infinite algorithm space.
- **Guarded self-improvement.** RSI can only propose configuration values; it
  cannot rewrite its evaluator, run generated code, or accept a change without
  explicit authorization.

## What it is not

- Not a web app, dashboard, REST API, or database service.
- Not a Python application, even though some upstream MAX tooling uses Python.
- Not a claim of local MAX model inference. That boundary is
  `BLOCKED_BY_MAX_INTERFACE`; `hyperforge serve status` and `hyperforge gated status`
  report it honestly. No generation/inference command is registered for an
  unexecutable capability.
- Not a cross-vendor performance claim. Mojo source is portable, but only NVIDIA
  `sm_61` and CPU are `VERIFIED`; AMD and Apple Silicon are `NOT_TESTED`.

---

## Quick start

```bash
pixi install
pixi run build                       # produces ./hyperforge
./hyperforge doctor                  # what this machine can actually do
./hyperforge init ./workspace
cd ./workspace
../hyperforge automl full ../examples/regression_linear.csv y 8 42 3
```

The fixture is synthetic and linear: `y = 2*x1 - 3*x2 + 5`. A full-suite run
looks like:

```text
schema:          hyperforge-automl-full-v1
task:            regression
candidates:      8
winner:          linear_gd (full-...)
validation:      ...
cv_folds:        3
test_rmse:       ...
note:            selection used validation + k-fold; test evaluated once
```

Legacy `automl run` remains available for the original four-model slice;
`automl full` is the complete surface. Inspect evidence with `automl show`,
`report`, `automl replay`, and `experiment replay`.

---

## Capability map

| Family | What is implemented | Entry point | Evidence |
|---|---|---|---|
| CLI + evidence | versioned HFJ1 journal, checksums, tail recovery, strict input limits | `doctor`, `init`, `experiment`, `report` | `CLI_SPEC.md`, `RELEASE.md` |
| **AutoML** | 18 model kinds (linear/ridge/lasso/elastic/Huber, polynomial, PCA, kNN, trees/forests/boosting, logistic, naive Bayes, k-means), regression + classification, full metrics, k-fold CV, grid/random search | `automl full` | `AUTOML_FULL.md` |
| Adaptive optimization | feedback-connected search vs matched random baseline | `optimize run` | `TEST_RESULTS.md` |
| **AutoDL** | grid/random/adaptive/multifidelity HPO + structural NAS, early stopping, repeated seeds | `autodl full` | `AUTODL_FULL.md` |
| **AutoTransformers** | grid/random/adaptive/multifidelity architecture search, measured latency, repeated seeds | `autotransformers full` | `AUTOTRANS_FULL.md` |
| **AutoRL** | Q-learning, SARSA, double-Q, value iteration, random; two environments; safe actions; held-out wall layout | `autorl full` | `AUTORL_FULL.md` |
| **AutoLLM** | full first-party PreTrain → MidTrain → PostTrain → Infer lifecycle with checksummed checkpoints and lineage | `autollm pretrain\|midtrain\|posttrain\|infer` | `AUTOLLM_LIFECYCLE.md` |
| AutoGenAI | gated status only | `gated status` | `MAX_READINESS.md` |
| **SINN** | physics-informed PDE solve with jet derivatives and reference solver | `sinn solve` | `SCIENTIFIC_VALIDATION.md` |
| **SciTransformers** | tiny scientific transformer with tape gradients | `sci-transformers train` | `SCIENTIFIC_VALIDATION.md` |
| **SciML / SciDL / SciRL** | inverse problems, scientific field models, bounded solver-selection control | `sciml`, `scidl`, `scirl` | `SCIML_VALIDATION.md`, `SCIDL_VALIDATION.md`, `SCIRL_VALIDATION.md` |
| **SciAI breadth** | three analytic problems; SciML+UQ, SciDL baselines, SciRL selection, jet gradient checks, operator spike | `sciai full` | `SCIAI_FULL.md` |
| SciLLM / SciGenAI | gated status only | `gated status` | `MAX_READINESS.md` |
| **Scientific Looper** | validated experiment state machine | `looper run\|show` | `LOOPER_VALIDATION.md` |
| **Reciprocal discovery** | genome v2, systems search, allocation economy, causal graph, joint AI×compute benchmark with ablations | `discover`, `systems`, `meta`, `joint` | `RECIPROCAL_DISCOVERY.md`, `SYSTEMS_SEARCH.md`, `META_ECONOMY.md`, `JOINT_BENCHMARK.md` |
| **Agentic + World Models** | nine contracted specialist role passes; learned transition model vs held-out simulator | `swarm`, `worldmodel` | `AGENTIC_WORLD.md` |
| **RSI** | protected baseline/evaluator, config-only candidates, holdout gate, independent verifier, `--apply`, rollback | `rsi` | `RSI.md` |
| **GPU kernels** | compiled Mojo kernels with CPU-reference correctness, warm-up + median benchmarks | `hardware probe`, `benchmark kernel`, `systems search` | `GPU_CATALOGUE.md` |
| **MAX readiness / portability** | honest adapter, verification checklist, four-vendor target matrix | `serve status` | `MAX_READINESS.md` |
| **HPC** | measured CPU/GPU throughput; memory and parallelism explicitly unimplemented where no API exists | `hpc full` | `HPC_FULL.md` |

A concept-by-concept inventory of every keyword and its boundaries is in
[`docs/engineering/TECH_INVENTORY.md`](docs/engineering/TECH_INVENTORY.md).

---

## Guided workflows

### Native AutoML (18 algorithms)

```bash
./hyperforge automl inspect examples/regression_linear.csv y
./hyperforge automl full examples/regression_linear.csv y 8 42 3
./hyperforge automl full examples/classification_binary.csv y 8 42 3
./hyperforge automl compare <exp-a> <exp-b>
```

### Architecture and policy search

```bash
./hyperforge autodl full random 8 42 2
./hyperforge autotransformers full multifidelity 6 42 2
./hyperforge optimize run examples/regression_linear.csv y 8 42
```

### RL and scientific control

```bash
./hyperforge autorl full sarsa grid_4x4 40 8 42 2
./hyperforge scirl run 40 10
```

### Scientific discovery

```bash
./hyperforge sinn solve poisson_1d 42 200
./hyperforge sci-transformers train 42 3
./hyperforge sciml solve 42
./hyperforge scidl run 42
./hyperforge sciai full 42
```

### Reciprocal discovery loops

```bash
./hyperforge discover run 8 42
./hyperforge systems search 4 42        # accelerator required
./hyperforge meta run 4 42              # accelerator required
./hyperforge meta graph
./hyperforge joint run 6 42 7 123       # nine policies, three seeds
```

### AutoLLM lifecycle

```bash
./hyperforge autollm pretrain examples/autollm/corpus_pre.txt 6
./hyperforge autollm midtrain examples/autollm/corpus_mid.txt 6
./hyperforge autollm posttrain examples/autollm/pairs.tsv 6
./hyperforge autollm infer "the " 8 1.0
./hyperforge autollm status
```

A tiny first-party byte-level model is genuinely trained with reverse-mode
gradients; every stage writes a checksummed checkpoint and lineage record. This
is **not** MAX model inference.

### Agents, world models, HPC, and guarded self-improvement

```bash
./hyperforge swarm run 8 42
./hyperforge worldmodel run 42 48
./hyperforge hpc full 1024 5
./hyperforge serve status
./hyperforge gated status
./hyperforge rsi run 12
./hyperforge rsi run 12 --apply          # explicit authorization to accept
./hyperforge rsi rollback --apply
```

---

## Command reference

`./hyperforge --help` is authoritative. Subcommands with optional arguments
document their usage in the error message.

| Family | Commands |
|---|---|
| Diagnostics | `doctor [--json] [--gpu]`, `hardware probe\|catalogue`, `benchmark kernel`, `serve status`, `gated status` |
| Workspace | `init`, `experiment create\|list\|show\|replay`, `report` |
| AutoML | `automl full\|inspect\|run\|show\|replay\|compare` |
| Optimization | `optimize run` |
| AutoDL | `autodl full\|run\|show\|replay` |
| AutoTransformers | `autotransformers full\|run\|show\|replay` |
| AutoRL | `autorl full\|list-envs\|run\|show\|replay` |
| AutoLLM | `autollm pretrain\|midtrain\|posttrain\|infer\|discover\|evaluate\|status` |
| Scientific | `sinn list-problems\|solve\|show`, `sci-transformers train\|show\|predict`, `sciml list-problems\|solve\|show`, `scidl run\|show`, `scirl run\|show`, `sciai full`, `looper run\|show` |
| Discovery loops | `discover run`, `systems search\|show`, `meta run\|graph`, `joint run\|show` |
| Agents / world / HPC | `swarm run`, `worldmodel run`, `hpc full` |
| Self-improvement | `rsi run\|show\|rollback` |

Exit codes: `0` success · `1` failure · `2` usage · `3` unavailable ·
`70` internal · `130` interrupted. See `CLI_SPEC.md` for the full contract.

---

## Architecture

```text
hyperforge (native Mojo executable)
├── src/main.mojo + cli/          parsing, dispatch, help, exit codes
├── core/                         version, hashes, RNG, numeric primitives
├── experiment/ + automl/         spec → candidate → trial → metrics (18 algorithms)
├── evidence/                     versioned HFJ1 journal, record validation
├── optimization/ + autodiff/     adaptive search and reverse-mode tape
├── discovery/ + meta/ + joint/   genome v2, allocation policy, causal graph, joint benchmark
├── rsi/                          protected baseline/protocol, config-only loop
├── gpu/ + runtime/               compiled kernels, MAX adapter, portability contract
├── agentic/ + worldmodel/ + hpc/  role contracts, learned transitions, measured throughput
├── sciai/                        analytic-problem breadth with UQ and gradient checks
└── sinn/, scit/, sciml/, scidl/, scirl/, autodl/, autorl/, autotrans/, autollm/
                                  scientific and AutoAI capability slices
```

Workspace after `init`: `hyperforge.toml`, `experiments/hf-journal.hfj`,
`artifacts/`, `logs/`.

**Evidence format.** `HFJ1|<seq>|<type>|<checksum>|<payload>` with unambiguous
escaping; checksum is FNV-1a over `seq|type|payload`. A corrupt tail is recovered
as a validated prefix; middle corruption fails loudly. Artifacts stay out of
the journal and are referenced by path and hash. Details:
[`ARCHITECTURE.md`](docs/engineering/ARCHITECTURE.md).

**Three loops, one ledger.** AI-side, systems-side, and meta-policy decisions
write to the same evidence model. Coupling is credited only when ablations
isolate it.

---

## Status and honesty

- **Implemented and verified:** every family in the capability map above,
  including full breadth for AutoML, AutoDL, AutoRL, AutoTransformers, AutoLLM,
  SciAI, Agentic, World Models, HPC, and reciprocal discovery.
- **Partial with explicit boundaries:** DiscoveryGenome v2 (AI gene carried but
  unmeasured), meta causal graph (coupling still `hypothesized`), joint
  benchmark (small fixture), RSI (config-only, no runtime consumer), SciAI's
  multi-problem extension of SINN/SciTransformers, and bootstrap (not Bayesian)
  uncertainty intervals.
- **Blocked / not registered:** local MAX model inference, AutoGenAI, SciLLM,
  SciGenAI. `gated status` reports prerequisites; no fake command exists.
- **Not implemented:** HyperComputers, quantum, differentiable CFD, world-model
  extrapolation, cross-vendor performance claims, parallel workers.

Negative results are retained: adaptive search losing to random in one fixture,
joint reciprocal search losing in the original proof, the SciDL MLP underperforming
linear/FD baselines, no policy transferring to a held-out wall layout, and the
CPU reference beating the GPU kernel on a tiny workload.

---

## Verification

```bash
pixi run build
pixi run test                       # 147 unit tests
# Integration suites (30, 516 checks total):
pixi run test-cli                   # 24
pixi run test-experiment            # 17
pixi run test-automl                # 21
pixi run test-automl-full           # 17
pixi run test-optimize              # 14
pixi run test-sinn                  # 17
pixi run test-scit                  # 20
pixi run test-gpu                   # 17
pixi run test-gpu-catalogue         # 15
pixi run test-discover              # 15
pixi run test-autodl                # 13
pixi run test-autodl-full           # 17
pixi run test-autorl                # 17
pixi run test-autorl-full           # 21
pixi run test-autotrans             # 14
pixi run test-autotrans-full        # 18
pixi run test-autollm               # 16
pixi run test-autollm-lifecycle     # 30
pixi run test-serve                 # 13
pixi run test-sciml                 # 16
pixi run test-scidl                 # 9
pixi run test-scirl                 # 12
pixi run test-sciai-full            # 17
pixi run test-agentic-world         # 18
pixi run test-hpc                   # 17
pixi run test-looper                # 11
pixi run test-systems               # 11
pixi run test-meta                  # 14
pixi run test-joint                 # 21
pixi run test-rsi                   # 25
pixi run test-hardening             # 9
```

**GPU note.** On pre-Turing NVIDIA devices (MX230 / `sm_61`), bundled CUDA 13
`ptxas` rejects the target. Source `scripts/gpu-env.sh` before invoking GPU
commands directly; pixi tasks already do this via `scripts/mojo.sh`. Benchmark
protocol: `GPU_CATALOGUE.md`. Core CPU paths need no network or model download.

---

## Known limitations

- No verified atomic rename/truncate in Mojo `1.2.0`: journal recovery rewrites
  a validated prefix with a plain file write. FNV-1a is integrity, not security.
- Ctrl-C interception is not implemented; interrupted runs are not auto-marked.
- No verified wall-clock timestamp or memory API in some contexts; loops use
  monotonic sequences and report memory `NOT_TESTED` where relevant.
- No verified thread API: parallelism is `NOT_IMPLEMENTED` in HPC reporting.
- MAX model inference is unavailable; reported, never faked.
- `experiment replay` verifies recorded inputs; `automl replay` recomputes a
  recorded result. Neither re-executes arbitrary code.
- Input hardening rejects empty, over-long, NUL-bearing, and `..`-traversing
  paths and caps CSVs at 16 MiB / 100000 rows / 256 columns; it does not resolve
  symlinks.

---

## Documentation

| Document | What it answers |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Durable agent contract and non-negotiables |
| [`docs/INDEX.md`](docs/INDEX.md) | Documentation index |
| [`docs/HYPERFORGE_MOJO_MAX_MASTER_BUILD_PROMPT.md`](docs/HYPERFORGE_MOJO_MAX_MASTER_BUILD_PROMPT.md) | Authoritative build directive M00–M21 |
| [`docs/MOJO_MAX_BOOTSTRAP_BLUEPRINT.md`](docs/MOJO_MAX_BOOTSTRAP_BLUEPRINT.md) | Architecture blueprint |
| [`docs/engineering/OWNER_SCOPE.md`](docs/engineering/OWNER_SCOPE.md) | Full-breadth directive and honest constraints |
| [`docs/engineering/EXPANSION_ROADMAP.md`](docs/engineering/EXPANSION_ROADMAP.md) | Monolithic-per-tech expansion plan |
| [`docs/engineering/TECH_INVENTORY.md`](docs/engineering/TECH_INVENTORY.md) | Every tech name, full scope, status, boundary |
| [`docs/engineering/CAPABILITY_MATRIX.md`](docs/engineering/CAPABILITY_MATRIX.md) | Authoritative per-capability status |
| [`docs/engineering/MILESTONES.md`](docs/engineering/MILESTONES.md) | Acceptance criteria and evidence M00–M30 |
| [`docs/engineering/ARCHITECTURE.md`](docs/engineering/ARCHITECTURE.md) | Implemented module map and invariants |
| [`docs/engineering/RELEASE.md`](docs/engineering/RELEASE.md) | Pins, reproduction, licensing, reliability |
| [`docs/engineering/TEST_RESULTS.md`](docs/engineering/TEST_RESULTS.md) | Exact commands, outcomes, fixes |
| [`docs/engineering/DECISIONS.md`](docs/engineering/DECISIONS.md) | Why each scope/dependency decision was made |
| [`docs/engineering/HANDOFF.md`](docs/engineering/HANDOFF.md) | Current state, blockers, next actions |
| [`docs/engineering/CLI_SPEC.md`](docs/engineering/CLI_SPEC.md) | Full CLI contract and exit codes |
| [`docs/engineering/AUTOML_FULL.md`](docs/engineering/AUTOML_FULL.md) | Complete AutoML inventory and results |
| [`docs/engineering/AUTODL_FULL.md`](docs/engineering/AUTODL_FULL.md) | Full AutoDL HPO/NAS breadth |
| [`docs/engineering/AUTOTRANS_FULL.md`](docs/engineering/AUTOTRANS_FULL.md) | Full transformer architecture search |
| [`docs/engineering/AUTORL_FULL.md`](docs/engineering/AUTORL_FULL.md) | Full RL algorithms and held-out evaluation |
| [`docs/engineering/AUTOLLM_LIFECYCLE.md`](docs/engineering/AUTOLLM_LIFECYCLE.md) | Full first-party LLM lifecycle |
| [`docs/engineering/SCIAI_FULL.md`](docs/engineering/SCIAI_FULL.md) | Scientific breadth, UQ, gradients, operator spike |
| [`docs/engineering/AGENTIC_WORLD.md`](docs/engineering/AGENTIC_WORLD.md) | Agentic roles and held-out world models |
| [`docs/engineering/MAX_READINESS.md`](docs/engineering/MAX_READINESS.md) | MAX adapter, checklist, vendor matrix |
| [`docs/engineering/HPC_FULL.md`](docs/engineering/HPC_FULL.md) | HPC measurement and gated family status |
| [`docs/engineering/JOINT_BENCHMARK.md`](docs/engineering/JOINT_BENCHMARK.md) | Nine-policy joint AI×compute benchmark |
| [`docs/engineering/META_ECONOMY.md`](docs/engineering/META_ECONOMY.md) | Allocation policies and causal labels |
| [`docs/engineering/SYSTEMS_SEARCH.md`](docs/engineering/SYSTEMS_SEARCH.md) | Genome v2 and systems search |
| [`docs/engineering/RSI.md`](docs/engineering/RSI.md) | Guarded config-only RSI |
| [`docs/engineering/GPU_CATALOGUE.md`](docs/engineering/GPU_CATALOGUE.md) | Kernel benchmark protocol |
| [`docs/engineering/GPU_BENCHMARK.md`](docs/engineering/GPU_BENCHMARK.md) | GPU measurement methodology |
| [`docs/engineering/AUTOLLM_VALIDATION.md`](docs/engineering/AUTOLLM_VALIDATION.md) | MAX inference blocker evidence |
| [`docs/engineering/ENVIRONMENT.md`](docs/engineering/ENVIRONMENT.md) | Observed host and toolchain facts |
| [`docs/engineering/EXPERIMENT_PROTOCOL.md`](docs/engineering/EXPERIMENT_PROTOCOL.md) | Datasets, metrics, baselines, seeds |
| [`docs/engineering/*_VALIDATION.md`](docs/engineering/) | Per-capability validation records |

Project source is Mojo; dependencies are the pinned Mojo/MAX toolchain. MAX
components follow Modular's license terms. Bundled datasets are project-owned
synthetic fixtures; no third-party model artifacts are downloaded.
