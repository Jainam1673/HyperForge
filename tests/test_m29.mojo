"""M29 full AutoTransformers breadth tests."""
from std.testing import assert_equal, assert_true, TestSuite
from hyperforge.scit.task import default_task
from hyperforge.autotrans.model import valid_config
from hyperforge.autotrans.full import grid_configs, random_config, proposals, run_full_trans, FULL_TRANS_SCHEMA

def test_configs() raises:
    var grid = grid_configs(6, UInt64(42))
    assert_true(len(grid) == 6)
    for i in range(len(grid)):
        assert_true(valid_config(grid[i]))
    for policy in ["grid", "random", "adaptive", "multifidelity"]:
        var items = proposals(policy, 4, UInt64(42))
        assert_true(len(items) >= 2)
        for i in range(len(items)):
            assert_true(valid_config(items[i]))

def test_policies() raises:
    var spec = default_task(UInt64(42))
    for policy in ["random", "multifidelity"]:
        var outcome = run_full_trans(policy, spec, 4, UInt64(42), 2)
        assert_equal(outcome.budget, 4)
        assert_true(valid_config(outcome.config))
        assert_true(outcome.trained >= 1)
        assert_true(outcome.distinct >= 1)
        assert_true(outcome.parameters > 0)
        assert_true(outcome.test_mse > 0.0)
    var mf = run_full_trans("multifidelity", spec, 4, UInt64(42), 1)
    assert_true(mf.promotions >= 1)
    assert_true(FULL_TRANS_SCHEMA.byte_length() > 0)

def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
