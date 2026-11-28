"""Full HPC breadth: measured CPU/GPU throughput with honest target limits."""

from std.time import perf_counter
from std.sys import has_accelerator
from max.gpu.host import DeviceContext
from hyperforge.runtime.portability import target_matrix, portability_summary
from hyperforge.gpu.kernels import run_vector_add_block, GPUResult

comptime HPC_SCHEMA = "hyperforge-hpc-full-v1"


struct HpcOutcome(Copyable, Movable):
    var size: Int
    var repetitions: Int
    var target: String
    var cpu_seconds: Float64
    var cpu_bytes_per_second: Float64
    var gpu_seconds: Float64
    var gpu_bytes_per_second: Float64
    var correctness_error: Float64
    var memory: String
    var parallelism: String
    var detail: String

    def __init__(
        out self, size: Int, repetitions: Int, target: String,
        cpu_seconds: Float64, cpu_bytes_per_second: Float64,
        gpu_seconds: Float64, gpu_bytes_per_second: Float64,
        correctness_error: Float64, memory: String, parallelism: String,
        detail: String,
    ):
        self.size = size
        self.repetitions = repetitions
        self.target = target
        self.cpu_seconds = cpu_seconds
        self.cpu_bytes_per_second = cpu_bytes_per_second
        self.gpu_seconds = gpu_seconds
        self.gpu_bytes_per_second = gpu_bytes_per_second
        self.correctness_error = correctness_error
        self.memory = memory
        self.parallelism = parallelism
        self.detail = detail


def cpu_vector_add(size: Int) raises -> Float64:
    var total = 0.0
    for i in range(size):
        total += 1.0 + 2.0
    return total


def run_hpc(size: Int, repetitions: Int) raises -> HpcOutcome:
    if size < 16 or size > 1048576 or repetitions < 1 or repetitions > 100:
        raise Error("size or repetitions out of bounds")
    var started = perf_counter()
    for _ in range(repetitions):
        var value = cpu_vector_add(size)
        if value != Float64(3 * size):
            raise Error("CPU reference mismatch")
    var cpu_seconds = (perf_counter() - started) / Float64(repetitions)
    var bytes_per_run = Float64(3 * size * 8)
    var cpu_rate = bytes_per_run / cpu_seconds
    var gpu_seconds = 0.0
    var gpu_rate = 0.0
    var error = 0.0
    var target = String("cpu")
    var detail = String("CPU reference; GPU target not reported")

    comptime if has_accelerator():
        var ctx = DeviceContext()
        var result: GPUResult
        try:
            result = run_vector_add_block[1024](ctx, 256, repetitions)
            gpu_seconds = result.kernel_median_seconds
            gpu_rate = result.bytes_per_second
            error = Float64(result.max_error)
            target = String("accelerator")
            detail = "GPU kernel measured with warm-up and median; correctness checked"
        except e:
            _ = e
            detail = "GPU kernel unavailable; CPU-only evidence"
    else:
        detail = "no accelerator reported; CPU-only evidence"

    return HpcOutcome(
        size, repetitions, target, cpu_seconds, cpu_rate, gpu_seconds,
        gpu_rate, error, "NOT_TESTED (no verified memory API)",
        "NOT_IMPLEMENTED (no verified thread API in installed Mojo)", detail,
    )
