"""CLI for bounded agentic swarm and world-model experiments."""

from std.pathlib import Path
from std.sys import stderr
from hyperforge.core.exit_codes import EXIT_OK, EXIT_USAGE, EXIT_FAILURE
from hyperforge.evidence.record import Field
from hyperforge.evidence.journal import append_record, journal_path, next_sequence, read_journal
from hyperforge.agentic.full import SWARM_SCHEMA, ROLES, run_swarm
from hyperforge.worldmodel.full import WORLD_SCHEMA, run_world_model


def workspace_ready(workspace: String) raises -> Bool:
    return Path(workspace + "/hyperforge.toml").exists() and Path(
        workspace + "/experiments"
    ).is_dir()


def append(
    workspace: String, kind: String, fields: List[Field]
) raises -> None:
    append_record(
        journal_path(workspace),
        next_sequence(read_journal(journal_path(workspace)).records),
        kind, fields,
    )


def run_swarm_cmd(workspace: String, budget: Int, seed: UInt64) raises -> Int:
    var err = stderr
    if not workspace_ready(workspace):
        err.write("hyperforge: workspace is not initialized; run 'hyperforge init .'\n")
        return EXIT_USAGE
    if budget < 1 or budget > 64:
        err.write("hyperforge: budget must be between 1 and 64\n")
        return EXIT_USAGE
    var outcome = run_swarm(seed, budget)
    var fields = List[Field]()
    fields.append(Field("schema", SWARM_SCHEMA))
    fields.append(Field("seed", String(seed)))
    fields.append(Field("budget", String(budget)))
    fields.append(Field("accepted", String(outcome.accepted).lower()))
    fields.append(Field("falsified", String(outcome.falsified).lower()))
    fields.append(Field("reproduced", String(outcome.reproduced).lower()))
    fields.append(Field("passes", String(len(outcome.passes))))
    fields.append(Field("detail", outcome.detail))
    append(workspace, "swarm_outcome", fields)
    print("schema:          " + SWARM_SCHEMA)
    print("roles:           " + ROLES)
    print("seed:            " + String(seed))
    print("budget:          " + String(budget))
    print("accepted:        " + String(outcome.accepted).lower())
    print("falsified:       " + String(outcome.falsified).lower())
    print("reproduced:      " + String(outcome.reproduced).lower())
    for i in range(len(outcome.passes)):
        ref role = outcome.passes[i]
        print("  " + role.role + "  [" + role.terminal_state + "]  " + role.action)
        append(workspace, "swarm_role", [
            Field("schema", SWARM_SCHEMA),
            Field("role", role.role),
            Field("input_ids", role.input_ids),
            Field("output_id", role.output_id),
            Field("budget", String(role.budget)),
            Field("action", role.action),
            Field("terminal_state", role.terminal_state),
            Field("evidence", role.evidence),
        ])
    print("note:            sequential role passes; no parallel agents or model-driven roles")
    return EXIT_OK


def run_world_cmd(workspace: String, seed: UInt64, limit: Int) raises -> Int:
    var err = stderr
    if not workspace_ready(workspace):
        err.write("hyperforge: workspace is not initialized; run 'hyperforge init .'\n")
        return EXIT_USAGE
    if limit < 8:
        err.write("hyperforge: transition limit must be at least 8\n")
        return EXIT_USAGE
    try:
        var outcome = run_world_model(seed, limit)
        append(workspace, "world_outcome", [
            Field("schema", WORLD_SCHEMA),
            Field("seed", String(seed)),
            Field("states", String(outcome.states)),
            Field("actions", String(outcome.actions)),
            Field("training_transitions", String(outcome.training_transitions)),
            Field("heldout_transitions", String(outcome.heldout_transitions)),
            Field("transition_accuracy", String(outcome.transition_accuracy)),
            Field("reward_mae", String(outcome.reward_mae)),
            Field("coverage", String(outcome.coverage)),
            Field("model_entries", String(outcome.model_entries)),
            Field("detail", outcome.detail),
        ])
        print("schema:            " + WORLD_SCHEMA)
        print("seed:              " + String(seed))
        print("states/actions:    " + String(outcome.states) + "/" + String(outcome.actions))
        print("training/heldout:  " + String(outcome.training_transitions) + "/" + String(outcome.heldout_transitions))
        print("coverage:          " + String(outcome.coverage))
        print("transition_accuracy:" + String(outcome.transition_accuracy))
        print("reward_mae:        " + String(outcome.reward_mae))
        print("model_entries:     " + String(outcome.model_entries))
        print("note:              " + outcome.detail)
        return EXIT_OK
    except e:
        err.write("hyperforge: world model failed: " + String(e) + "\n")
        return EXIT_FAILURE
