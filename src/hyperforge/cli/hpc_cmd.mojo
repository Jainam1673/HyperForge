"""CLI for full HPC breadth."""
from std.pathlib import Path
from std.sys import stderr
from hyperforge.core.exit_codes import EXIT_OK, EXIT_USAGE, EXIT_FAILURE
from hyperforge.evidence.record import Field
from hyperforge.evidence.journal import append_record, journal_path, next_sequence, read_journal
from hyperforge.hpc.full import HPC_SCHEMA, run_hpc
from hyperforge.runtime.portability import target_matrix, portability_summary

def workspace_ready(workspace: String) raises -> Bool:
    return Path(workspace + "/hyperforge.toml").exists() and Path(workspace + "/experiments").is_dir()

def run_hpc_cmd(workspace: String, size: Int, repetitions: Int) raises -> Int:
    var err = stderr
    if not workspace_ready(workspace):
        err.write("hyperforge: workspace is not initialized; run 'hyperforge init .'\n")
        return EXIT_USAGE
    try:
        var outcome = run_hpc(size, repetitions)
        append_record(journal_path(workspace), next_sequence(read_journal(journal_path(workspace)).records), "hpc_outcome", [
            Field("schema", HPC_SCHEMA),
            Field("size", String(size)),
            Field("repetitions", String(repetitions)),
            Field("target", outcome.target),
            Field("cpu_seconds", String(outcome.cpu_seconds)),
            Field("cpu_bytes_per_second", String(outcome.cpu_bytes_per_second)),
            Field("gpu_seconds", String(outcome.gpu_seconds)),
            Field("gpu_bytes_per_second", String(outcome.gpu_bytes_per_second)),
            Field("correctness_error", String(outcome.correctness_error)),
            Field("memory", outcome.memory),
            Field("parallelism", outcome.parallelism),
        ])
        print("schema:            " + HPC_SCHEMA)
        print("size/repetitions:  " + String(size) + "/" + String(repetitions))
        print("target:            " + outcome.target)
        print("cpu_seconds:       " + String(outcome.cpu_seconds))
        print("cpu_bytes_per_second:" + String(outcome.cpu_bytes_per_second))
        print("gpu_seconds:       " + String(outcome.gpu_seconds))
        print("gpu_bytes_per_second:" + String(outcome.gpu_bytes_per_second))
        print("correctness_error: " + String(outcome.correctness_error))
        print("memory:            " + outcome.memory)
        print("parallelism:       " + outcome.parallelism)
        print("portability:       " + portability_summary())
        for target in target_matrix():
            print("  " + target.target + "  [" + target.status + "]  " + target.evidence)
        print("note:              " + outcome.detail)
        return EXIT_OK
    except e:
        err.write("hyperforge: HPC run failed: " + String(e) + "\n")
        return EXIT_FAILURE
