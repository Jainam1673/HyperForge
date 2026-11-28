# M29 — Full AutoTransformers breadth

`hyperforge autotransformers full <policy> <budget> <seed> [seeds]` implements grid, random, adaptive, and multifidelity search over transformer architecture dimensions (d_model, heads, FFN hidden, layers, history) with measured inference latency and repeated-seed re-evaluation.

Observed (budget 4, seed 42, 2 seeds): grid selected d_model 4 / heads 1 / ff 4 / layers 2 / history 3 (validation MSE 1.33e−4); random, adaptive, and multifidelity selected d_model 8 / heads 2 / ff 4 / layers 1 (validation MSE 6.83e−5). All outcomes journaled as `autotrans_full`.

`test_m29` 2 tests and `test-autotrans-full` 18 checks pass.

## Boundaries
Search is over the supported tiny transformer substrate; no FlashAttention, pretrained weights, or GPU transformer execution is claimed. Latency is measured on this host only.
