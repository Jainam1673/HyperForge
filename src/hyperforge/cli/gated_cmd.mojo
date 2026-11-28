"""CLI for honest status of MAX-gated capability families."""
from std.pathlib import Path
from std.sys import stderr
from hyperforge.core.exit_codes import EXIT_OK, EXIT_USAGE
from hyperforge.evidence.record import Field
from hyperforge.evidence.journal import append_record, journal_path, next_sequence, read_journal

comptime GATED_SCHEMA = "hyperforge-gated-status-v1"

def workspace_ready(workspace: String) raises -> Bool:
    return Path(workspace + "/hyperforge.toml").exists() and Path(workspace + "/experiments").is_dir()

def status_for(name: String) raises -> String:
    if name == "AutoGenAI":
        return "BLOCKED_BY_MAX_INTERFACE"
    if name == "SciLLM":
        return "BLOCKED_BY_MAX_INTERFACE"
    return "BLOCKED_BY_MAX_INTERFACE"

def run_gated_status(workspace: String) raises -> Int:
    var err = stderr
    if not workspace_ready(workspace):
        err.write("hyperforge: workspace is not initialized; run 'hyperforge init .'\n")
        return EXIT_USAGE
    var names = List[String]()
    names.append("AutoGenAI")
    names.append("SciLLM")
    names.append("SciGenAI")
    var sequence = next_sequence(read_journal(journal_path(workspace)).records)
    print("schema:          " + GATED_SCHEMA)
    for i in range(len(names)):
        var name = names[i]
        var prerequisite = String("verified native Mojo MAX model-inference boundary")
        var reason = String("no command is registered because no execution path exists")
        if name == "SciGenAI":
            prerequisite = prerequisite + "; domain validators for generated candidates"
        append_record(journal_path(workspace), sequence, "gated_status", [
            Field("schema", GATED_SCHEMA),
            Field("capability", name),
            Field("status", status_for(name)),
            Field("prerequisite", prerequisite),
            Field("reason", reason),
        ])
        sequence += 1
        print(name + "  [" + status_for(name) + "]")
        print("  prerequisite: " + prerequisite)
        print("  reason:       " + reason)
    print("note:            no fake generation or inference command is registered")
    return EXIT_OK
