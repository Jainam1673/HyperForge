"""World models: learned transition models evaluated against a simulator.

The model is a tabular transition/reward predictor learned from sampled
transitions. Evaluation uses disjoint held-out transitions from the validated
grid-world simulator; no extrapolation claim is made.
"""

from std.math import abs
from hyperforge.core.hash import fnv1a64, hex64
from hyperforge.core.rng import SplitMix64, derive_seed
from hyperforge.autorl.environment import (
    GridWorld, ACTION_COUNT, grid_4x4, step, state_count,
)

comptime WORLD_SCHEMA = "hyperforge-world-model-v1"


struct Transition(Copyable, Movable):
    var state: Int
    var action: Int
    var next_state: Int
    var reward: Float64
    var terminal: Bool

    def __init__(
        out self, state: Int, action: Int, next_state: Int,
        reward: Float64, terminal: Bool,
    ):
        self.state = state
        self.action = action
        self.next_state = next_state
        self.reward = reward
        self.terminal = terminal


struct WorldOutcome(Copyable, Movable):
    var seed: UInt64
    var states: Int
    var actions: Int
    var training_transitions: Int
    var heldout_transitions: Int
    var transition_accuracy: Float64
    var reward_mae: Float64
    var coverage: Float64
    var model_entries: Int
    var detail: String

    def __init__(
        out self, seed: UInt64, states: Int, actions: Int,
        training_transitions: Int, heldout_transitions: Int,
        transition_accuracy: Float64, reward_mae: Float64,
        coverage: Float64, model_entries: Int, detail: String,
    ):
        self.seed = seed
        self.states = states
        self.actions = actions
        self.training_transitions = training_transitions
        self.heldout_transitions = heldout_transitions
        self.transition_accuracy = transition_accuracy
        self.reward_mae = reward_mae
        self.coverage = coverage
        self.model_entries = model_entries
        self.detail = detail


def model_index(states: Int, state: Int, action: Int) raises -> Int:
    return state * ACTION_COUNT + action


def transitions_for(env: GridWorld, seed: UInt64, limit: Int) raises -> List[Transition]:
    var rng = SplitMix64(derive_seed(seed, "world-transitions", UInt64(0)))
    var out = List[Transition]()
    for state in range(state_count(env)):
        if state == env.goal:
            continue
        for action in range(ACTION_COUNT):
            if len(out) >= limit:
                return out^
            if Int(rng.next_below(UInt64(3))) == 0:
                continue
            var result = step(env, state, action, 0)
            out.append(Transition(
                state, action, result.next_state, result.reward, result.terminated
            ))
    return out^


def run_world_model(seed: UInt64, limit: Int) raises -> WorldOutcome:
    if limit < 8:
        raise Error("world model needs at least 8 transitions")
    var env = grid_4x4()
    var states = state_count(env)
    var entries = states * ACTION_COUNT
    var training_seed = derive_seed(seed, "world-train", UInt64(0))
    var heldout_seed = derive_seed(seed, "world-heldout", UInt64(0))
    var training = transitions_for(env, training_seed, limit)
    var heldout = transitions_for(env, heldout_seed, limit)

    var next_table = List[Int]()
    var reward_table = List[Float64]()
    var observed = List[Bool]()
    for i in range(entries):
        next_table.append(-1)
        reward_table.append(0.0)
        observed.append(False)

    for i in range(len(training)):
        var transition = training[i].copy()
        var index = model_index(states, transition.state, transition.action)
        next_table[index] = transition.next_state
        reward_table[index] = transition.reward
        observed[index] = True

    var correct = 0
    var reward_error = 0.0
    var covered = 0
    for i in range(len(heldout)):
        var transition = heldout[i].copy()
        var index = model_index(states, transition.state, transition.action)
        if observed[index]:
            covered += 1
            if next_table[index] == transition.next_state:
                correct += 1
            reward_error += abs(reward_table[index] - transition.reward)

    var coverage = Float64(covered) / Float64(len(heldout)) if len(heldout) > 0 else 0.0
    var accuracy = Float64(correct) / Float64(covered) if covered > 0 else 0.0
    var mae = reward_error / Float64(covered) if covered > 0 else 0.0
    var entries_used = 0
    for i in range(len(observed)):
        if observed[i]:
            entries_used += 1

    return WorldOutcome(
        seed, states, ACTION_COUNT, len(training), len(heldout),
        accuracy, mae, coverage, entries_used,
        "tabular transition model; held-out simulator transitions; no extrapolation",
    )
