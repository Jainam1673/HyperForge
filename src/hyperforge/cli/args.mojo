"""First-party CLI argument parsing.

No third-party parser. The grammar is intentionally small and deterministic:

    hyperforge [--help|--version]
    hyperforge doctor [--json]
    hyperforge init <path>
"""

from std.sys import argv


struct CliArgs:
    """Parsed command line. `error` is non-empty for usage failures."""

    var command: String
    var subcommand: String
    var target: String
    var extra: String
    var args: List[String]
    var json: Bool
    var gpu: Bool
    var apply: Bool
    var help: Bool
    var version: Bool
    var error: String

    def __init__(out self):
        self.command = ""
        self.subcommand = ""
        self.target = ""
        self.extra = ""
        self.args = List[String]()
        self.json = False
        self.gpu = False
        self.apply = False
        self.help = False
        self.version = False
        self.error = ""


def parse_tokens(args: List[String]) raises -> CliArgs:
    """Parse explicit tokens into `CliArgs`. `args[0]` is the program name."""
    var result = CliArgs()

    if len(args) < 2:
        result.help = True
        return result^

    var i = 1
    while i < len(args):
        var token = args[i]

        if token == "--help" or token == "-h":
            result.help = True
        elif token == "--version" or token == "-V":
            result.version = True
        elif token == "--json":
            result.json = True
        elif token == "--gpu":
            result.gpu = True
        elif token == "--apply":
            result.apply = True
        elif token == "doctor":
            if result.command != "":
                result.error = "unexpected command: " + token
                return result^
            result.command = "doctor"
        elif token == "init":
            if result.command != "":
                result.error = "unexpected command: " + token
                return result^
            result.command = "init"
        elif token == "experiment":
            if result.command != "":
                result.error = "unexpected command: " + token
                return result^
            result.command = "experiment"
        elif result.command == "" and (
            token == "automl"
            or token == "report"
            or token == "optimize"
            or token == "sinn"
            or token == "sci-transformers"
            or token == "hardware"
            or token == "benchmark"
            or token == "discover"
            or token == "autodl"
            or token == "autorl"
            or token == "autotransformers"
            or token == "autollm"
            or token == "sciml"
            or token == "scidl"
            or token == "scirl"
            or token == "looper"
            or token == "systems"
            or token == "meta"
            or token == "joint"
            or token == "rsi"
            or token == "serve"
            or token == "sciai"
            or token == "swarm"
            or token == "worldmodel"
            or token == "hpc"
            or token == "gated"
        ):
            result.command = token
        elif token.startswith("-"):
            result.error = "unknown option: " + token
            return result^
        elif (
            result.command == "automl"
            or result.command == "report"
            or result.command == "optimize"
            or result.command == "sinn"
            or result.command == "sci-transformers"
            or result.command == "hardware"
            or result.command == "benchmark"
            or result.command == "discover"
            or result.command == "autodl"
            or result.command == "autorl"
            or result.command == "autotransformers"
            or result.command == "autollm"
            or result.command == "sciml"
            or result.command == "scidl"
            or result.command == "scirl"
            or result.command == "looper"
            or result.command == "systems"
            or result.command == "meta"
            or result.command == "joint"
            or result.command == "rsi"
            or result.command == "serve"
            or result.command == "sciai"
            or result.command == "swarm"
            or result.command == "worldmodel"
            or result.command == "hpc"
            or result.command == "gated"
        ):
            result.args.append(token)
        elif result.command == "init" and result.target == "":
            result.target = token
        elif result.command == "experiment" and result.subcommand == "":
            if (
                token != "create"
                and token != "list"
                and token != "show"
                and token != "replay"
            ):
                result.error = "unknown experiment subcommand: " + token
                return result^
            result.subcommand = token
        elif (
            result.command == "experiment"
            and result.subcommand == "create"
            and result.target == ""
        ):
            result.target = token
        elif (
            result.command == "experiment"
            and result.subcommand == "create"
            and result.extra == ""
        ):
            result.extra = token
        elif (
            result.command == "experiment"
            and (result.subcommand == "show" or result.subcommand == "replay")
            and result.target == ""
        ):
            result.target = token
        elif result.command == "":
            result.error = (
                "unknown command: " + token + "\nRun 'hyperforge --help' for usage."
            )
            return result^
        else:
            result.error = "unexpected argument: " + token
            return result^

        i += 1

    if result.command == "init" and result.target == "":
        result.error = "init requires a target directory\nUsage: hyperforge init <path>"
    if result.command == "experiment" and result.subcommand == "":
        result.error = (
            "experiment requires a subcommand: create|list|show|replay"
        )
    if (
        result.command == "experiment"
        and result.subcommand == "create"
        and result.target == ""
    ):
        result.error = "experiment create requires a name"
    if (
        result.command == "experiment"
        and (result.subcommand == "show" or result.subcommand == "replay")
        and result.target == ""
    ):
        result.error = "experiment " + result.subcommand + " requires an id"

    var machine_ok = result.command == "doctor"
    if (
        result.command == "experiment"
        and (result.subcommand == "list" or result.subcommand == "show")
    ):
        machine_ok = True
    if result.gpu and not (
        result.command == "doctor" or result.command == "hardware"
    ):
        result.error = "--gpu is only valid with 'doctor' or 'hardware probe'"
    if result.command == "hardware" and (
        len(result.args) != 1
        or (result.args[0] != "probe" and result.args[0] != "catalogue")
    ):
        result.error = "usage: hyperforge hardware probe|catalogue"
    if result.command == "benchmark" and (
        len(result.args) < 1
        or len(result.args) > 4
        or result.args[0] != "kernel"
    ):
        result.error = "usage: hyperforge benchmark kernel [name] [size] [repetitions]"
    if result.apply and result.command != "rsi":
        result.error = "--apply is only valid with 'rsi run|rollback'"
    if result.command == "hpc":
        if len(result.args) < 1 or len(result.args) > 3 or result.args[0] != "full":
            result.error = "usage: hyperforge hpc full [size] [repetitions]"
    if result.command == "gated":
        if len(result.args) != 1 or result.args[0] != "status":
            result.error = "usage: hyperforge gated status"
    if result.command == "swarm":
        if len(result.args) < 1 or len(result.args) > 3 or result.args[0] != "run":
            result.error = "usage: hyperforge swarm run [budget] [seed]"
    if result.command == "worldmodel":
        if len(result.args) < 1 or len(result.args) > 3 or result.args[0] != "run":
            result.error = "usage: hyperforge worldmodel run [seed] [limit]"
    if result.command == "sciai":
        if len(result.args) == 0:
            result.error = "sciai requires: full"
        elif len(result.args) > 2:
            result.error = "usage: hyperforge sciai full [seed]"
        elif result.args[0] != "full":
            result.error = "unknown sciai subcommand: " + result.args[0]
    if result.command == "serve":
        if len(result.args) != 1 or result.args[0] != "status":
            result.error = "usage: hyperforge serve status"
    if result.command == "rsi":
        if len(result.args) == 0:
            result.error = "rsi requires: run|show|rollback"
        elif result.args[0] == "run" or result.args[0] == "rollback":
            if len(result.args) > 2:
                result.error = "usage: hyperforge rsi run [trials] [--apply]"
            elif len(result.args) == 2:
                try:
                    _ = Int(result.args[1])
                except e:
                    _ = e
                    result.error = "rsi trials must be an integer"
        elif result.args[0] == "show" and len(result.args) != 1:
            result.error = "usage: hyperforge rsi show"
        elif (
            result.args[0] != "run"
            and result.args[0] != "show"
            and result.args[0] != "rollback"
        ):
            result.error = "unknown rsi subcommand: " + result.args[0]
    if result.command == "joint":
        if len(result.args) == 0:
            result.error = "joint requires: run|show"
        elif result.args[0] == "run":
            for i in range(1, len(result.args)):
                var token = result.args[i]
                try:
                    _ = Int(token)
                except e:
                    _ = e
                    result.error = "joint run: budget and seeds must be integers"
                    break
        elif result.args[0] == "show" and len(result.args) != 1:
            result.error = "usage: hyperforge joint show"
        elif result.args[0] != "run" and result.args[0] != "show":
            result.error = "unknown joint subcommand: " + result.args[0]
    if result.command == "meta":
        if len(result.args) == 0:
            result.error = "meta requires: run|graph"
        elif result.args[0] == "run" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge meta run [budget] [seed]"
        elif result.args[0] == "graph" and len(result.args) != 1:
            result.error = "usage: hyperforge meta graph"
        elif result.args[0] != "run" and result.args[0] != "graph":
            result.error = "unknown meta subcommand: " + result.args[0]
    if result.command == "systems":
        if len(result.args) == 0:
            result.error = "systems requires: search|show"
        elif result.args[0] == "search" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge systems search [budget] [seed]"
        elif result.args[0] == "show" and len(result.args) != 1:
            result.error = "usage: hyperforge systems show"
        elif result.args[0] != "search" and result.args[0] != "show":
            result.error = "unknown systems subcommand: " + result.args[0]
    if result.command == "looper":
        if len(result.args) == 0:
            result.error = "looper requires: run|show"
        elif result.args[0] == "run" and (len(result.args) < 2 or len(result.args) > 3):
            result.error = "usage: hyperforge looper run <hypothesis> [budget]"
        elif result.args[0] == "show" and len(result.args) != 2:
            result.error = "usage: hyperforge looper show <run-id>"
        elif result.args[0] != "run" and result.args[0] != "show":
            result.error = "unknown looper subcommand: " + result.args[0]
    if result.command == "scirl":
        if len(result.args) == 0:
            result.error = "scirl requires: run|show"
        elif result.args[0] == "run" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge scirl run [episodes] [eval-episodes]"
        elif result.args[0] == "show" and len(result.args) != 2:
            result.error = "usage: hyperforge scirl show <id>"
        elif result.args[0] != "run" and result.args[0] != "show":
            result.error = "unknown scirl subcommand: " + result.args[0]
    if result.command == "scidl":
        if len(result.args) == 0:
            result.error = "scidl requires: run|show"
        elif result.args[0] == "run" and (len(result.args) < 1 or len(result.args) > 2):
            result.error = "usage: hyperforge scidl run [seed]"
        elif result.args[0] == "show" and len(result.args) != 2:
            result.error = "usage: hyperforge scidl show <id>"
        elif result.args[0] != "run" and result.args[0] != "show":
            result.error = "unknown scidl subcommand: " + result.args[0]
    if result.command == "sciml":
        if len(result.args) == 0:
            result.error = "sciml requires: list-problems|solve|show"
        elif result.args[0] == "list-problems" and len(result.args) != 1:
            result.error = "usage: hyperforge sciml list-problems"
        elif result.args[0] == "solve" and (len(result.args) < 1 or len(result.args) > 2):
            result.error = "usage: hyperforge sciml solve [seed]"
        elif result.args[0] == "show" and len(result.args) != 2:
            result.error = "usage: hyperforge sciml show <id>"
        elif (
            result.args[0] != "list-problems"
            and result.args[0] != "solve"
            and result.args[0] != "show"
        ):
            result.error = "unknown sciml subcommand: " + result.args[0]
    if result.command == "autollm":
        if len(result.args) == 0:
            result.error = (
                "autollm requires: pretrain|midtrain|posttrain|infer|discover|evaluate|status"
            )
        elif result.args[0] == "pretrain" and (
            len(result.args) < 2 or len(result.args) > 3
        ):
            result.error = "usage: hyperforge autollm pretrain <corpus> [epochs]"
        elif result.args[0] == "midtrain" and (
            len(result.args) < 2 or len(result.args) > 3
        ):
            result.error = "usage: hyperforge autollm midtrain <corpus> [epochs]"
        elif result.args[0] == "posttrain" and (
            len(result.args) < 2 or len(result.args) > 3
        ):
            result.error = "usage: hyperforge autollm posttrain <pairs.tsv> [epochs]"
        elif result.args[0] == "infer" and (
            len(result.args) < 2 or len(result.args) > 4
        ):
            result.error = (
                "usage: hyperforge autollm infer <prompt> [max_tokens] [temperature]"
            )
        elif result.args[0] == "discover" and (len(result.args) < 1 or len(result.args) > 2):
            result.error = "usage: hyperforge autollm discover [model-directory]"
        elif result.args[0] == "evaluate" and len(result.args) != 3:
            result.error = "usage: hyperforge autollm evaluate <suite> <responses>"
        elif result.args[0] == "status" and len(result.args) != 1:
            result.error = "usage: hyperforge autollm status"
        elif (
            result.args[0] != "pretrain"
            and result.args[0] != "midtrain"
            and result.args[0] != "posttrain"
            and result.args[0] != "infer"
            and result.args[0] != "discover"
            and result.args[0] != "evaluate"
            and result.args[0] != "status"
        ):
            result.error = "unknown autollm subcommand: " + result.args[0]
    if result.command == "autotransformers":
        if len(result.args) >= 1 and result.args[0] == "full" and (
            len(result.args) < 4 or len(result.args) > 5
        ):
            result.error = (
                "usage: hyperforge autotransformers full <policy> <budget> <seed> [seeds]"
            )
    if result.command == "autotransformers":
        if len(result.args) == 0:
            result.error = "autotransformers requires: full|run|show|replay"
        elif result.args[0] == "run" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge autotransformers run [budget] [seed]"
        elif (
            (result.args[0] == "show" or result.args[0] == "replay")
            and len(result.args) != 2
        ):
            result.error = "usage: hyperforge autotransformers " + result.args[0] + " <policy>"
        elif (
            result.args[0] != "full"
            and result.args[0] != "run"
            and result.args[0] != "show"
            and result.args[0] != "replay"
        ):
            result.error = "unknown autotransformers subcommand: " + result.args[0]
    if result.command == "autorl":
        if len(result.args) >= 1 and result.args[0] == "full" and (
            len(result.args) < 2 or len(result.args) > 7
        ):
            result.error = (
                "usage: hyperforge autorl full <algorithm> [env] "
                "[episodes] [eval] [seed] [seeds]"
            )
    if result.command == "autorl":
        if len(result.args) == 0:
            result.error = "autorl requires: full|list-envs|run|show|replay"
        elif result.args[0] == "list-envs" and len(result.args) != 1:
            result.error = "usage: hyperforge autorl list-envs"
        elif result.args[0] == "run" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge autorl run [episodes] [eval-episodes]"
        elif (
            (result.args[0] == "show" or result.args[0] == "replay")
            and len(result.args) != 2
        ):
            result.error = "usage: hyperforge autorl " + result.args[0] + " <id>"
        elif (
            result.args[0] != "full"
            and result.args[0] != "list-envs"
            and result.args[0] != "run"
            and result.args[0] != "show"
            and result.args[0] != "replay"
        ):
            result.error = "unknown autorl subcommand: " + result.args[0]
    if result.command == "autodl":
        if len(result.args) >= 1 and result.args[0] == "full" and (
            len(result.args) < 4 or len(result.args) > 5
        ):
            result.error = (
                "usage: hyperforge autodl full <policy> <budget> <seed> [seeds]"
            )
    if result.command == "autodl":
        if len(result.args) == 0:
            result.error = "autodl requires: full|run|show|replay"
        elif result.args[0] == "run" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge autodl run [budget] [seed]"
        elif (
            (result.args[0] == "show" or result.args[0] == "replay")
            and len(result.args) != 2
        ):
            result.error = "usage: hyperforge autodl " + result.args[0] + " <id>"
        elif (
            result.args[0] != "full"
            and result.args[0] != "run"
            and result.args[0] != "show"
            and result.args[0] != "replay"
        ):
            result.error = "unknown autodl subcommand: " + result.args[0]
    if result.command == "discover":
        if len(result.args) == 0:
            result.error = "discover requires: run"
        elif result.args[0] != "run":
            result.error = "unknown discover subcommand: " + result.args[0]
        elif len(result.args) < 1 or len(result.args) > 3:
            result.error = "usage: hyperforge discover run [budget] [seed]"
    if result.json and not machine_ok:
        result.error = "--json is only valid with 'doctor' or 'experiment list|show'"

    if result.command == "sci-transformers":
        if len(result.args) == 0:
            result.error = "sci-transformers requires: train|show|predict"
        elif result.args[0] == "train" and (len(result.args) < 1 or len(result.args) > 3):
            result.error = "usage: hyperforge sci-transformers train [seed] [epochs]"
        elif result.args[0] == "show" and len(result.args) != 2:
            result.error = "usage: hyperforge sci-transformers show <experiment-id>"
        elif result.args[0] == "predict" and (len(result.args) < 2 or len(result.args) > 3):
            result.error = "usage: hyperforge sci-transformers predict <id> [sample]"
        elif (
            result.args[0] != "train"
            and result.args[0] != "show"
            and result.args[0] != "predict"
        ):
            result.error = "unknown sci-transformers subcommand: " + result.args[0]
    if result.command == "sinn":
        if len(result.args) == 0:
            result.error = "sinn requires: list-problems|solve|show"
        elif result.args[0] == "list-problems" and len(result.args) != 1:
            result.error = "usage: hyperforge sinn list-problems"
        elif result.args[0] == "solve" and (len(result.args) < 2 or len(result.args) > 4):
            result.error = "usage: hyperforge sinn solve <problem> [seed] [iterations]"
        elif result.args[0] == "show" and len(result.args) != 2:
            result.error = "usage: hyperforge sinn show <experiment-id>"
        elif (
            result.args[0] != "list-problems"
            and result.args[0] != "solve"
            and result.args[0] != "show"
        ):
            result.error = "unknown sinn subcommand: " + result.args[0]
    if result.command == "optimize":
        if len(result.args) == 0:
            result.error = "optimize requires a subcommand: run"
        elif result.args[0] != "run":
            result.error = "unknown optimize subcommand: " + result.args[0]
        elif len(result.args) < 3 or len(result.args) > 5:
            result.error = "usage: hyperforge optimize run <data.csv> <target> [budget] [seed]"
    if result.command == "report" and len(result.args) != 1:
        result.error = "usage: hyperforge report <experiment-id>"
    if result.command == "automl":
        if len(result.args) == 0:
            result.error = "automl requires: inspect|run|full|show|replay|compare"
        elif result.args[0] == "full" and (
            len(result.args) < 3 or len(result.args) > 7
        ):
            result.error = (
                "usage: hyperforge automl full <data.csv> <target> "
                "[budget] [seed] [folds] [grid]"
            )
        elif result.args[0] == "inspect" and len(result.args) != 3:
            result.error = "usage: hyperforge automl inspect <data.csv> <target>"
        elif result.args[0] == "run" and (len(result.args) < 3 or len(result.args) > 5):
            result.error = "usage: hyperforge automl run <data.csv> <target> [budget] [seed]"
        elif (
            (result.args[0] == "show" or result.args[0] == "replay")
            and len(result.args) != 2
        ):
            result.error = "usage: hyperforge automl " + result.args[0] + " <experiment-id>"
        elif result.args[0] == "compare" and len(result.args) != 3:
            result.error = "usage: hyperforge automl compare <id-a> <id-b>"
        elif (
            result.args[0] != "inspect"
            and result.args[0] != "run"
            and result.args[0] != "full"
            and result.args[0] != "show"
            and result.args[0] != "replay"
            and result.args[0] != "compare"
        ):
            result.error = "unknown automl subcommand: " + result.args[0]

    return result^


def parse_args() raises -> CliArgs:
    """Parse the process arguments into `CliArgs`. Never exits the process."""
    var tokens = List[String]()
    for arg in argv():
        tokens.append(String(arg))
    return parse_tokens(tokens)
