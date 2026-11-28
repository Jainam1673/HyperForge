"""Full AutoTransformers breadth: HPO, architectural search, latency, seeds."""

from std.time import perf_counter
from hyperforge.core.rng import SplitMix64, derive_seed
from hyperforge.scit.task import TaskSpec, default_task
from hyperforge.autotrans.model import (
    TransformerConfig, TransformerModel, init_model, valid_config, parameter_count,
)
from hyperforge.autotrans.trainer import (
    train, evaluate, inference_latency, range_indices, median,
)

comptime FULL_TRANS_SCHEMA = "hyperforge-autotrans-full-v1"


struct TransOutcome(Copyable, Movable):
    var policy: String
    var budget: Int
    var seeds: Int
    var config: TransformerConfig
    var parameters: Int
    var validation_mse: Float64
    var test_mse: Float64
    var latency: Float64
    var trained: Int
    var distinct: Int
    var promotions: Int
    var wall_seconds: Float64
    var detail: String

    def __init__(
        out self,
        policy: String, budget: Int, seeds: Int, config: TransformerConfig,
        parameters: Int, validation_mse: Float64, test_mse: Float64,
        latency: Float64, trained: Int, distinct: Int, promotions: Int,
        wall_seconds: Float64, detail: String,
    ):
        self.policy = policy
        self.budget = budget
        self.seeds = seeds
        self.config = config.copy()
        self.parameters = parameters
        self.validation_mse = validation_mse
        self.test_mse = test_mse
        self.latency = latency
        self.trained = trained
        self.distinct = distinct
        self.promotions = promotions
        self.wall_seconds = wall_seconds
        self.detail = detail


def make_config(d_model: Int, heads: Int, ff: Int, layers: Int, history: Int, seed: UInt64) raises -> TransformerConfig:
    var config = TransformerConfig(d_model, heads, ff, layers, history, seed)
    if not valid_config(config):
        raise Error("invalid transformer config")
    return config^


def grid_configs(budget: Int, seed: UInt64) raises -> List[TransformerConfig]:
    if budget < 1:
        raise Error("budget must be positive")
    var out = List[TransformerConfig]()
    for d in [4, 8]:
        for heads in [1, 2]:
            if d % heads != 0:
                continue
            for ff in [4, 8, 16]:
                for layers in [1, 2]:
                    for history in [2, 3]:
                        if len(out) >= budget:
                            return out^
                        out.append(make_config(d, heads, ff, layers, history, seed))
    return out^


def random_config(seed: UInt64, index: Int) raises -> TransformerConfig:
    var rng = SplitMix64(derive_seed(seed, "autotrans-random", UInt64(index)))
    var d = [4, 8][Int(rng.next_below(UInt64(2)))]
    var heads = [1, 2][Int(rng.next_below(UInt64(2)))]
    var ff = [4, 8, 16][Int(rng.next_below(UInt64(3)))]
    var layers = [1, 2][Int(rng.next_below(UInt64(2)))]
    var history = [2, 3][Int(rng.next_below(UInt64(2)))]
    return make_config(d, heads, ff, layers, history, seed)


def mutate_config(parent: TransformerConfig, seed: UInt64, index: Int) raises -> TransformerConfig:
    var rng = SplitMix64(derive_seed(seed, "autotrans-mutate", UInt64(index)))
    var config = parent.copy()
    var choice = Int(rng.next_below(UInt64(5)))
    if choice == 0:
        config.d_model = [4, 8][Int(rng.next_below(UInt64(2)))]
    elif choice == 1:
        config.heads = [1, 2][Int(rng.next_below(UInt64(2)))]
    elif choice == 2:
        config.ff_hidden = [4, 8, 16][Int(rng.next_below(UInt64(3)))]
    elif choice == 3:
        config.layers = [1, 2][Int(rng.next_below(UInt64(2)))]
    else:
        config.history = [2, 3][Int(rng.next_below(UInt64(2)))]
    if not valid_config(config):
        return parent.copy()
    return config^


def config_signature(config: TransformerConfig) raises -> String:
    return String(config.d_model) + "x" + String(config.heads) + "x" + String(config.ff_hidden) + "x" + String(config.layers) + "x" + String(config.history)


def proposals(policy: String, budget: Int, seed: UInt64) raises -> List[TransformerConfig]:
    if policy == "grid":
        return grid_configs(budget, seed)
    if policy != "random" and policy != "adaptive" and policy != "multifidelity":
        raise Error("unknown transformer policy: " + policy)
    var out = List[TransformerConfig]()
    var best = random_config(seed, 0)
    for i in range(budget):
        var config = random_config(seed, i) if policy == "random" else (best.copy() if i == 0 else mutate_config(best, seed, i))
        out.append(config^)
    return out^


def run_full_trans(
    policy: String, species: TaskSpec, budget: Int, seed: UInt64, seeds: Int
) raises -> TransOutcome:
    if budget < 2 or seeds < 1:
        raise Error("budget >=2 and seeds >=1 required")
    var started = perf_counter()
    var configs = proposals(policy, budget, seed)
    var best = configs[0].copy()
    var best_validation = 1e300
    var trained = 0
    var signatures = List[String]()
    var promotions = 0

    var screened = List[TransformerConfig]()
    for i in range(len(configs)):
        var config = configs[i].copy()
        var local = species.copy()
        local.history = config.history
        var model = init_model(config)
        _ = train(model, local, range_indices(local.train_count), 1, 0.03)
        var validation_pair = evaluate(model, local, range_indices(local.test_count, 100), False)
        var validation = validation_pair[0]
        trained += 1
        var signature = config_signature(config)
        var seen = False
        for j in range(len(signatures)):
            if signatures[j] == signature:
                seen = True
                break
        if not seen:
            signatures.append(signature)
        screened.append(config.copy())
        if policy == "multifidelity" and validation < best_validation:
            best_validation = validation
            best = config.copy()

    var final = screened.copy()
    if policy == "multifidelity":
        var promoted = List[TransformerConfig]()
        var keep = len(screened) // 2
        if keep < 1:
            keep = 1
        for i in range(keep):
            promoted.append(screened[i].copy())
            promotions += 1
        final = promoted^
        best_validation = 1e300

    var best_latency = 0.0
    for i in range(len(final)):
        var config = final[i].copy()
        var local = species.copy()
        local.history = config.history
        var model = init_model(config)
        _ = train(model, local, range_indices(local.train_count), 3, 0.03)
        var validation_pair = evaluate(model, local, range_indices(local.test_count, 100), False)
        var validation = validation_pair[0]
        if validation < best_validation:
            best_validation = validation
            best = config.copy()
            best_latency = inference_latency(model, local, 100, 7)

    var total_test = 0.0
    for s in range(seeds):
        var config = best.copy()
        config.seed = derive_seed(seed, "autotrans-repeat", UInt64(s))
        var local = species.copy()
        local.history = config.history
        var model = init_model(config)
        _ = train(model, local, range_indices(local.train_count), 3, 0.03)
        var test_pair = evaluate(model, local, range_indices(local.test_count, 200), False)
        total_test += test_pair[0]
    var test_mse = total_test / Float64(seeds)

    return TransOutcome(
        policy, budget, seeds, best, parameter_count(best), best_validation,
        test_mse, best_latency, trained, len(signatures), promotions,
        perf_counter() - started,
        policy + " search; latency measured on the selected model",
    )
