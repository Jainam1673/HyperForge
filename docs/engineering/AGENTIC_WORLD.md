# M28 — Agentic swarm roles and World Models

`hyperforge swarm run [budget] [seed]` executes nine bounded specialist roles as deterministic sequential passes. Each role has an explicit contract: input IDs, allowed action, budget, output schema evidence, and terminal state. No parallel agents or model-driven roles are claimed.

| Role | Real action |
|---|---|
| Research Planner | defines task, metric, holdout, and budget |
| AutoML/SciAI specialist | proposes a config-only candidate |
| Algorithm Engineer | actually fits the candidate and computes validation RMSE |
| Systems Optimizer | measures real wall-clock fit time |
| Experiment Economist | allocates by transparent gain-per-cost rule |
| Skeptic/Red Team | audits for holdout leakage and fabricated metrics |
| Reproducer | recomputes RMSE from recorded seed/config and compares |
| Integrator | accepts only when reproduced and not falsified |
| Orchestrator | maintains the ledger and terminal decision |

Every pass is journaled as `swarm_role` with a `swarm_outcome` summary.

`hyperforge worldmodel run [seed] [limit]` learns a tabular transition/reward model from sampled grid-world transitions and evaluates it on **disjoint held-out transitions** from the validated simulator. Observed result (seed 42, 48 transitions): 38 training / 33 held-out, coverage 0.606, transition accuracy 1.0, reward MAE 0.0. No extrapolation claim is made.

`test_m28` (2 tests) and `test-agentic-world` (18 checks) pass.

## Boundaries

No parallel workers, no LLM-driven agents, no generated-code execution, no learned deep world model, and no claim that role passes constitute independent human review. The skeptic and reproducer are explicit deterministic code paths, not autonomous agents.
