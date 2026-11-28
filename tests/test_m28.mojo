"""M28 agentic roles and world-model tests."""

from std.testing import assert_equal, assert_true, assert_false, TestSuite
from hyperforge.agentic.full import role_names, run_swarm, SWARM_SCHEMA
from hyperforge.worldmodel.full import run_world_model, WORLD_SCHEMA, model_index


def test_roles_and_swarm() raises:
    var roles = role_names()
    assert_equal(len(roles), 9)
    var outcome = run_swarm(UInt64(42), 4)
    assert_equal(len(outcome.passes), 9)
    assert_true(outcome.reproduced)
    assert_true(outcome.accepted)
    assert_false(outcome.falsified)
    var again = run_swarm(UInt64(42), 4)
    assert_equal(len(again.passes), len(outcome.passes))
    assert_true(SWARM_SCHEMA.byte_length() > 0)


def test_world_model() raises:
    var outcome = run_world_model(UInt64(42), 48)
    assert_equal(outcome.states, 16)
    assert_equal(outcome.actions, 4)
    assert_true(outcome.training_transitions >= 8)
    assert_true(outcome.heldout_transitions >= 8)
    assert_true(outcome.coverage > 0.0)
    assert_true(outcome.transition_accuracy >= 0.0)
    assert_true(outcome.reward_mae >= 0.0)
    assert_true(outcome.model_entries > 0)
    assert_true(WORLD_SCHEMA.byte_length() > 0)
    assert_equal(model_index(16, 3, 2), 14)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
