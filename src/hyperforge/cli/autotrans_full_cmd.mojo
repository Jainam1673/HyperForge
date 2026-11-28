"""CLI for full AutoTransformers breadth."""

from std.pathlib import Path
from std.sys import stderr
from hyperforge.core.exit_codes import EXIT_OK, EXIT_USAGE, EXIT_FAILURE
from hyperforge.evidence.record import Field
from hyperforge.evidence.journal import append_record, journal_path, next_sequence, read_journal
from hyperforge.scit.task import default_task
from hyperforge.autotrans.full import FULL_TRANS_SCHEMA, run_full_trans


def workspace_ready(workspace: String) raises -> Bool:
    return Path(workspace + "/hyperforge.toml").exists() and Path(
        workspace + "/experiments"
    ).is_dir()


def run_autotrans_full(
    workspace: String, policy: String, budget: Int, seed: UInt64, seeds: Int
) raises -> Int:
    var err = stderr
    if not workspace_ready(workspace):
        err.write("hyperforge: workspace is not initialized; run 'hyperforge init .'\n")
        return EXIT_USAGE
    if budget < 2 or seeds < 1:
        err.write("hyperforge: budget must be >=2 and seeds >=1\n")
        return EXIT_USAGE
    try:
        var spec = default_task(seed)
        var outcome = run_full_trans(policy, spec, budget, seed, seeds)
        append_record(journal_path(workspace), next_sequence(read_journal(journal_path(workspace)).records), "autotrans_full", [
            Field("schema", FULL_TRANS_SCHEMA),
            Field("policy", policy),
            Field("seed", String(seed)),
            Field("budget", String(budget)),
            Field("seeds", String(seeds)),
            Field("d_model", String(outcome.config.d_model)),
            Field("heads", String(outcome.config.heads)),
            Field("ff_hidden", String(outcome.config.ff_hidden)),
            Field("layers", String(outcome.config.layers)),
            Field("history", String(outcome.config.history)),
            Field("parameters", String(outcome.parameters)),
            Field("validation_mse", String(outcome.validation_mse)),
            Field("test_mse", String(outcome.test_mse)),
            Field("latency", String(outcome.latency)),
            Field("trained", String(outcome.trained)),
            Field("distinct", String(outcome.distinct)),
            Field("promotions", String(outcome.promotions)),
            Field("wall_seconds", String(outcome.wall_seconds)),
            Field("detail", outcome.detail),
        ])
        print("schema:          " + FULL_TRANS_SCHEMA)
        print("policy:          " + policy)
        print("policies:        grid, random, adaptive, multifidelity")
        print("budget:          " + String(budget))
        print("seeds:           " + String(seeds))
        print("architecture:    d_model=" + String(outcome.config.d_model)
            + " heads=" + String(outcome.config.heads)
            + " ff=" + String(outcome.config.ff_hidden)
            + " layers=" + String(outcome.config.layers)
            + " history=" + String(outcome.config.history))
        print("parameters:      " + String(outcome.parameters))
        print("validation_mse:  " + String(outcome.validation_mse))
        print("test_mse:        " + String(outcome.test_mse))
        print("latency:         " + String(outcome.latency))
        print("distinct:        " + String(outcome.distinct))
        print("promotions:      " + String(outcome.promotions))
        print("note:            " + outcome.detail)
        return EXIT_OK
    except e:
        err.write("hyperforge: autotransformers full failed: " + String(e) + "\n")
        return EXIT_FAILURE
