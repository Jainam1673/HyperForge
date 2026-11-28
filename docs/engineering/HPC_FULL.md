# M30 — Full HPC breadth and gated family status

`hyperforge hpc full [size] [repetitions]` measures CPU reference throughput and, when an accelerator is available, GPU kernel median latency/throughput with a correctness check. Results are journaled as `hpc_outcome`. Memory is reported `NOT_TESTED` (no verified memory API) and parallelism `NOT_IMPLEMENTED` (no verified thread API in installed Mojo) — neither is claimed.

The target matrix is explicit: NVIDIA `sm_61` and CPU `VERIFIED`; other NVIDIA, AMD, and Apple Silicon `NOT_TESTED`. At size 1024 the CPU reference was faster than the GPU kernel on this host — a genuine result, not a tuned win.

`hyperforge gated status` reports AutoGenAI, SciLLM, and SciGenAI as `BLOCKED_BY_MAX_INTERFACE` with their prerequisites and reasons. No generation or inference command is registered for them; no fake execution path exists.

`test_m30` 2 tests and `test-hpc` 17 checks pass. Total verification: 147 unit tests and 516 integration checks.
