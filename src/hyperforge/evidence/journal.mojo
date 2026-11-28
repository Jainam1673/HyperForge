"""Local append-only experiment journal with versioning and tail recovery.

This is a project-owned file format. It requires no database or service.
Recovery policy: an invalid **last** record (truncated line, bad checksum,
unknown version, bad sequence, or duplicate ID) is dropped and the validated
prefix is rewritten. An invalid record in the middle is a hard error and the
file is left untouched. Atomic rename is unavailable in installed Mojo 1.2.0,
so the rewrite is a plain full-file write; this limitation is documented.
"""

from std.pathlib import Path
from hyperforge.evidence.record import (
    Field,
    JournalRecord,
    JOURNAL_MAGIC,
    RECORD_EXPERIMENT,
    RECORD_EVENT,
    RECORD_TRIAL,
    RECORD_OPTIMIZER,
    RECORD_SCIENTIFIC,
    RECORD_SCIT,
    RECORD_DISCOVERY,
    RECORD_AUTOML_DL,
    RECORD_AUTORL,
    RECORD_AUTOTRANS,
    RECORD_AUTOLLM,
    RECORD_SCIML,
    RECORD_SCIDL,
    RECORD_SCIRL,
    RECORD_LOOPER,
    RECORD_GPU_BENCH,
    RECORD_SYSTEMS_TRIAL,
    RECORD_META_ECONOMY,
    RECORD_CAUSAL_EDGE,
    RECORD_JOINT_OUTCOME,
    RECORD_RSI_BASELINE,
    RECORD_RSI_PROTOCOL,
    RECORD_RSI_DECISION,
    RECORD_FULL_TRIAL,
    RECORD_FULL_SUMMARY,
    RECORD_AUTOLLM_STAGE,
    RECORD_AUTOLLM_RESPONSE,
    RECORD_SERVE_STATUS,
    RECORD_AUTODL_FULL,
    RECORD_AUTORL_FULL,
    RECORD_SCIAI_OUTCOME,
    RECORD_SWARM_OUTCOME,
    RECORD_SWARM_ROLE,
    RECORD_WORLD_OUTCOME,
    RECORD_AUTOTRANS_FULL,
    RECORD_HPC_OUTCOME,
    RECORD_GATED_STATUS,
    parse_record,
    serialize_record,
)


struct JournalReadResult:
    var records: List[JournalRecord]
    var status: String
    var reason: String
    var good_content: String

    def __init__(
        out self,
        var records: List[JournalRecord],
        status: String,
        reason: String,
        good_content: String,
    ):
        self.records = records^
        self.status = status
        self.reason = reason
        self.good_content = good_content


def journal_path(workspace: String) raises -> String:
    return workspace + "/experiments/hf-journal.hfj"


def required_fields_present(record: JournalRecord) raises -> Bool:
    var required = List[String]()
    if record.kind == RECORD_EXPERIMENT:
        required.append("id")
        required.append("name")
        required.append("seed")
        required.append("state")
        required.append("config_artifact")
        required.append("config_checksum")
        required.append("trial_seeds")
    elif record.kind == RECORD_EVENT:
        required.append("exp_id")
        required.append("kind")
        required.append("detail")
        required.append("state")
    elif record.kind == RECORD_TRIAL:
        required.append("exp_id")
        required.append("candidate_id")
        required.append("model_kind")
        required.append("index")
        required.append("split")
        required.append("mae")
        required.append("rmse")
        required.append("r2")
        required.append("state")
        required.append("detail")
    elif record.kind == RECORD_OPTIMIZER:
        required.append("exp_id")
        required.append("observed")
        required.append("succeeded")
        required.append("failed")
        required.append("invalid")
        required.append("best_rmse")
        required.append("best_candidate")
        required.append("policy")
        required.append("search_seconds")
    elif record.kind == RECORD_SCIENTIFIC:
        required.append("exp_id")
        required.append("problem")
        required.append("seed")
        required.append("iters")
        required.append("initial_loss")
        required.append("final_loss")
        required.append("residual")
        required.append("boundary")
        required.append("exact_l2")
        required.append("fd_l2")
        required.append("state")
        required.append("detail")
        required.append("runtime")
    elif record.kind == RECORD_SCIT:
        required.append("exp_id")
        required.append("task")
        required.append("seed")
        required.append("epochs")
        required.append("initial_loss")
        required.append("final_loss")
        required.append("model_mse")
        required.append("persistence_mse")
        required.append("mean_mse")
        required.append("linear_mse")
        required.append("drift")
        required.append("state")
        required.append("detail")
        required.append("runtime")
    elif record.kind == RECORD_DISCOVERY:
        required.append("seed")
        required.append("budget")
        required.append("policy")
        required.append("best_rmse")
        required.append("best_latency")
        required.append("wall_seconds")
        required.append("evaluations")
        required.append("discoveries")
        required.append("pareto_count")
        required.append("detail")
    elif record.kind == RECORD_AUTOML_DL:
        required.append("artifact_id")
        required.append("seed")
        required.append("budget")
        required.append("policy")
        required.append("candidate_id")
        required.append("depth")
        required.append("width")
        required.append("activation")
        required.append("learning_rate")
        required.append("batch_size")
        required.append("val_loss")
        required.append("test_loss")
        required.append("test_accuracy")
        required.append("trained")
        required.append("distinct_architectures")
        required.append("wall_seconds")
        required.append("detail")
    elif record.kind == RECORD_AUTORL:
        required.append("env")
        required.append("episodes")
        required.append("selected")
        required.append("test_mean")
        required.append("test_std")
        required.append("ci95")
        required.append("random_mean")
        required.append("optimal_mean")
        required.append("improvement")
        required.append("seeds")
        required.append("state")
        required.append("config_checksum")
    elif record.kind == RECORD_AUTOTRANS:
        required.append("policy")
        required.append("budget")
        required.append("d_model")
        required.append("heads")
        required.append("ff_hidden")
        required.append("layers")
        required.append("parameters")
        required.append("validation_mse")
        required.append("test_mse")
        required.append("latency")
        required.append("config_checksum")
    elif record.kind == RECORD_AUTOLLM:
        required.append("kind")
    elif record.kind == RECORD_SCIML:
        required.append("problem")
        required.append("seed")
        required.append("estimated_parameter")
        required.append("parameter_error")
        required.append("parameter_std")
        required.append("inverse_exact_l2")
        required.append("hybrid_exact_l2")
        required.append("constant_exact_l2")
        required.append("finite_difference_l2")
    elif record.kind == RECORD_SCIDL:
        required.append("seed")
        required.append("train_rmse")
        required.append("learned_rmse")
        required.append("linear_rmse")
        required.append("fd_rmse")
        required.append("state")
    elif record.kind == RECORD_SCIRL:
        required.append("episodes")
        required.append("learned_mean")
        required.append("random_mean")
        required.append("heuristic_mean")
        required.append("improvement_random")
        required.append("state")
    elif record.kind == RECORD_LOOPER:
        required.append("run_id")
        required.append("sequence")
        required.append("from_state")
        required.append("to_state")
        required.append("actor")
        required.append("reason")
        required.append("final_state")
    elif record.kind == RECORD_GPU_BENCH:
        required.append("kernel")
        required.append("size")
        required.append("error")
        required.append("median")
        required.append("state")
        required.append("checksum")
    elif record.kind == RECORD_SYSTEMS_TRIAL:
        required.append("policy")
        required.append("genome_id")
        required.append("block_size")
        required.append("error")
        required.append("kernel_median")
        required.append("end_to_end_median")
        required.append("state")
    elif record.kind == RECORD_META_ECONOMY:
        required.append("policy")
        required.append("seed")
        required.append("budget")
        required.append("total_gain")
        required.append("ai_evaluations")
        required.append("compute_evaluations")
        required.append("state")
    elif record.kind == RECORD_CAUSAL_EDGE:
        required.append("source")
        required.append("target")
        required.append("relation")
        required.append("evidence")
    elif record.kind == RECORD_JOINT_OUTCOME:
        required.append("policy")
        required.append("seed")
        required.append("budget")
        required.append("best_rmse")
        required.append("best_latency")
        required.append("ai_evaluations")
        required.append("compute_evaluations")
        required.append("discoveries")
    elif record.kind == RECORD_RSI_BASELINE:
        required.append("schema")
        required.append("canonical")
        required.append("model_kind")
        required.append("iterations")
        required.append("regularization")
        required.append("k")
        required.append("checksum")
    elif record.kind == RECORD_RSI_PROTOCOL:
        required.append("schema")
        required.append("canonical")
        required.append("checksum")
        required.append("min_relative_rmse_gain")
        required.append("max_test_rmse_regression")
        required.append("max_trials")
        required.append("max_wall_seconds")
        required.append("max_recursion_depth")
        required.append("max_candidate_bytes")
    elif record.kind == RECORD_RSI_DECISION:
        required.append("candidate_id")
        required.append("decision")
        required.append("candidate_config")
        required.append("validation_rmse")
        required.append("test_rmse")
        required.append("baseline_validation_rmse")
        required.append("baseline_test_rmse")
        required.append("reason")
        required.append("authorized")
        required.append("baseline_checksum")
        required.append("protocol_checksum")
    elif record.kind == RECORD_FULL_TRIAL:
        required.append("candidate_id")
        required.append("kind")
        required.append("task")
        required.append("seed")
        required.append("validation_score")
        required.append("valid")
    elif record.kind == RECORD_SWARM_OUTCOME:
        required.append("schema")
        required.append("seed")
        required.append("budget")
        required.append("accepted")
        required.append("falsified")
        required.append("reproduced")
        required.append("passes")
    elif record.kind == RECORD_SWARM_ROLE:
        required.append("schema")
        required.append("role")
        required.append("input_ids")
        required.append("output_id")
        required.append("budget")
        required.append("action")
        required.append("terminal_state")
        required.append("evidence")
    elif record.kind == RECORD_HPC_OUTCOME:
        required.append("schema")
        required.append("size")
        required.append("repetitions")
        required.append("target")
        required.append("cpu_seconds")
        required.append("cpu_bytes_per_second")
        required.append("gpu_seconds")
        required.append("gpu_bytes_per_second")
        required.append("correctness_error")
        required.append("memory")
        required.append("parallelism")
    elif record.kind == RECORD_GATED_STATUS:
        required.append("schema")
        required.append("capability")
        required.append("status")
        required.append("prerequisite")
        required.append("reason")
    elif record.kind == RECORD_AUTOTRANS_FULL:
        required.append("schema")
        required.append("policy")
        required.append("seed")
        required.append("budget")
        required.append("seeds")
        required.append("d_model")
        required.append("heads")
        required.append("ff_hidden")
        required.append("layers")
        required.append("history")
        required.append("parameters")
        required.append("validation_mse")
        required.append("test_mse")
        required.append("latency")
        required.append("trained")
        required.append("distinct")
        required.append("promotions")
    elif record.kind == RECORD_WORLD_OUTCOME:
        required.append("schema")
        required.append("seed")
        required.append("states")
        required.append("actions")
        required.append("training_transitions")
        required.append("heldout_transitions")
        required.append("transition_accuracy")
        required.append("reward_mae")
        required.append("coverage")
        required.append("model_entries")
    elif record.kind == RECORD_SCIAI_OUTCOME:
        required.append("schema")
        required.append("problem")
        required.append("seed")
        required.append("true_parameter")
        required.append("estimated_parameter")
        required.append("parameter_std")
        required.append("interval_low")
        required.append("interval_high")
        required.append("field_rmse")
        required.append("linear_rmse")
        required.append("analytic_gradient_error")
        required.append("jet_gradient_error")
        required.append("bandit_return")
        required.append("random_return")
        required.append("operator_error")
    elif record.kind == RECORD_AUTORL_FULL:
        required.append("schema")
        required.append("algorithm")
        required.append("environment")
        required.append("seed")
        required.append("episodes")
        required.append("seeds")
        required.append("mean_return")
        required.append("return_std")
        required.append("success_rate")
        required.append("holdout_return")
        required.append("optimal_return")
        required.append("regret")
        required.append("safety_violations")
    elif record.kind == RECORD_AUTODL_FULL:
        required.append("schema")
        required.append("policy")
        required.append("seed")
        required.append("budget")
        required.append("seeds")
        required.append("candidate_id")
        required.append("validation_loss")
        required.append("test_loss")
        required.append("test_accuracy")
        required.append("trained")
        required.append("distinct_architectures")
        required.append("fidelity_promotions")
    elif record.kind == RECORD_SERVE_STATUS:
        required.append("adapter_schema")
        required.append("portability_schema")
        required.append("boundary_status")
        required.append("serve_enabled")
        required.append("serve_decision")
        required.append("current_target")
        required.append("portability")
    elif record.kind == RECORD_AUTOLLM_STAGE:
        required.append("schema")
        required.append("stage")
        required.append("epochs")
        required.append("checksum")
        required.append("lineage")
        required.append("detail")
        required.append("loss")
    elif record.kind == RECORD_AUTOLLM_RESPONSE:
        required.append("schema")
        required.append("prompt")
        required.append("response")
        required.append("lineage")
        required.append("model_checksum")
        required.append("seed")
        required.append("max_tokens")
        required.append("temperature")
    elif record.kind == RECORD_FULL_SUMMARY:
        required.append("schema")
        required.append("task")
        required.append("winner_id")
        required.append("winner_kind")
        required.append("seed")
        required.append("budget")
        required.append("folds")
        required.append("test_rmse")
        required.append("test_accuracy")
        required.append("test_f1")
        required.append("test_auc")
    else:
        return False
    for key in required:
        if String(key) not in record.fields:
            return False
    return True


def read_journal(path: String) raises -> JournalReadResult:
    var records = List[JournalRecord]()
    if not Path(path).exists():
        return JournalReadResult(records^, "OK", "", "")

    var content = open(path, "r").read()
    var ends_with_newline = content.endswith("\n")
    var raw_lines = List[String]()
    for span in content.split("\n"):
        var line = String(span)
        if line != "":
            raw_lines.append(line^)

    var good_content = String("")
    var expected: UInt64 = 1
    var seen_ids = List[String]()
    var line_count = len(raw_lines)

    for i in range(line_count):
        var line = raw_lines[i]
        var is_last = i == line_count - 1
        var failure = String("")
        var record = JournalRecord(UInt64(0), "", Dict[String, String]())
        var parsed_ok = False
        try:
            record = parse_record(line)
            parsed_ok = True
        except e:
            failure = String(e)

        if is_last and not ends_with_newline:
            failure = "truncated last record"

        if failure == "" and parsed_ok:
            if record.seq != expected:
                failure = "sequence is not monotonic"
            elif not required_fields_present(record):
                failure = "missing required fields"
            elif record.kind == RECORD_EXPERIMENT:
                var duplicate = False
                for seen in seen_ids:
                    if seen == record.fields["id"]:
                        duplicate = True
                        break
                if duplicate:
                    failure = "duplicate experiment id"
                else:
                    seen_ids.append(record.fields["id"])

        if failure != "":
            if is_last:
                return JournalReadResult(records^, "RECOVERED", failure, good_content)
            return JournalReadResult(records^, "ERROR", failure, good_content)

        records.append(record^)
        good_content += line + "\n"
        expected += 1

    return JournalReadResult(records^, "OK", "", good_content)


def next_sequence(records: List[JournalRecord]) raises -> UInt64:
    if len(records) == 0:
        return 1
    return records[len(records) - 1].seq + 1


def append_record(
    path: String, seq: UInt64, kind: String, fields: List[Field]
) raises -> None:
    var handle = open(path, "a")
    handle.write(serialize_record(seq, kind, fields))
    handle.close()


def rewrite_journal(path: String, content: String) raises -> None:
    """Used only for documented tail recovery."""
    var handle = open(path, "w")
    handle.write(content)
    handle.close()
