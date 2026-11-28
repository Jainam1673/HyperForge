"""M30 HPC breadth and gated-family status tests."""
from std.testing import assert_equal, assert_true, TestSuite
from hyperforge.hpc.full import run_hpc, HPC_SCHEMA
from hyperforge.runtime.portability import target_matrix
from hyperforge.cli.gated_cmd import status_for

def test_hpc() raises:
    var outcome = run_hpc(1024, 3)
    assert_equal(outcome.size, 1024)
    assert_equal(outcome.repetitions, 3)
    assert_true(outcome.cpu_seconds > 0.0)
    assert_true(outcome.cpu_bytes_per_second > 0.0)
    assert_true(outcome.correctness_error == outcome.correctness_error)
    assert_true(outcome.memory.startswith("NOT_TESTED"))
    assert_true(outcome.parallelism.startswith("NOT_IMPLEMENTED"))
    assert_true(HPC_SCHEMA.byte_length() > 0)
    assert_true(len(target_matrix()) == 5)

def test_gated() raises:
    for name in ["AutoGenAI", "SciLLM", "SciGenAI"]:
        assert_true(status_for(name) == "BLOCKED_BY_MAX_INTERFACE")

def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
