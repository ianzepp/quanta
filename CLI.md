# Headless Quanta

The [Faber driver](CLI/src/main.fab) validates the target list, executes every model × target pair with the quantization encoder library and records per-conversion durations. The [Python launcher](quanta) stages files, invokes Faber, waits for all conversions, and optionally starts the same local inference service as the app. There is no Swift dependency.

## Setup

Use Python 3.9+ for the launcher, a Faber 1.41 compiler with the requested device backend, and a local checkout of the quantization encoder library. The launcher stages the conversion driver without its main block and tests as a sibling module in a temporary Faber package. This keeps the conversion implementation in that library. The driver uses its package-internal API, so use the tested revision below.

```sh
mkdir -p .build/providers
# Place the quantization encoder library at .build/providers/gradus
# Tested revision: a7bf9cead243fedee1b3a8e8b6ec86b90b73af6a
export FABER_BIN=faber-danger-zone
./quanta --help
```

An existing checkout also works via `--library-home /path/to/providers` where the provider directory contains `gradus/`. The command uses `faber run` and the Cranelift JIT. Compiler startup is outside the per-conversion measurements.

## Convert and test

```sh
./quanta benchmark --device cpu --threads 4 \
  --model ./models/small --model ./models/other/model.safetensors \
  --format affine-4bit --format affine-6bit --format mxfp4 \
  --group-size 64 --scale-dtype BF16 --output ./runs/comparison \
  --backend mlx --python /path/to/mlx/bin/python \
  --prompt "Explain why the sky looks blue." --steps 64 --trials 3
```

- **quantize** accepts the conversion options alone. Choose `affine-4bit`, `affine-6bit`, `affine-8bit`, `mxfp4` or `nvfp4`. Add `--verify` for reconstruction statistics, `--keep-embeddings` or `--quantize-head` for policy changes. A file argument selects just that file. Use a folder for indexed model shards. Input staging uses hard links where possible and copies otherwise.
- **benchmark** converts first and then benchmarks all outputs. Use `--raw` for prompts without a chat template. Input model folders need local architecture and tokenizer files.
- **measure** reruns inference on an existing batch. Supply `--output`, `--backend`, `--prompt` and optional timing or interpreter flags. No Faber build or conversion is needed.

### Memory and output

The converter pads each matrix to strips of 1,048,576 elements. Host scratch allocations can accumulate during a JIT run. Quanta defaults to a budget of 48 strips per pass. A larger input is partitioned at tensor boundaries, keeping NVFP4’s single scale per matrix. One Faber process handles all model, partition and format combinations. Each pass runs in a child arena so scratch allocations can be released without restarting the compiler or the device session.

For partitioned inputs, allow space in the temporary directory for the staged input partitions and the converted batch. Partitions are staged once and reused across formats. Set `TMPDIR` to a filesystem with enough capacity. If staging hard links are unavailable, the launcher may also need a copy of the source.

The batch directory includes `timing.json`. Its `wallSeconds` covers setup, staging, compilation, conversion and final indexing. Its `gradusSeconds` sums elapsed time around driver calls, including their host I/O, allocations and device work. These are nested timers. Both exclude inference. Inspect their difference before attributing a slow run to the kernels.

`--chunk-budget N` controls this tradeoff. Lower it if host memory is limited. A single matrix must fit the budget, and the budget is a workload estimate rather than a byte limit. Increase it only with sufficient RAM. Zero disables partitioning within a source. Each model and format still gets its own arena. Benchmark workers can load the indexed output directly.

Use a fresh output directory for each conversion. Quanta keeps the numbered model folders, conversion receipts, batch manifest and JSON reports. The manifest appears only after the whole conversion succeeds. Failed conversions can leave partial files. Use a new directory to retry. Reports contain the prompt, per-trial outputs and times, and median tokens per second. Treat the reports as private if the prompts are private.

## Linux and GPU workers

Conversion and inference have independent device settings. Faber selects the conversion target via `--device cpu|cuda|amd|metal`; `--partitions` requests virtual partitions. The compiler must include support for the selected backend. A device refusal is surfaced to the caller.

For inference select `mlx` on Apple Silicon with MLX-LM or use `torch-cpu` / `torch-cuda` with PyTorch, Transformers, Accelerate and SafeTensors. Install a PyTorch build suited to the host. Point `--python` or `QUANTA_PYTHON` at that environment. The [PyTorch reference](Runtime/torch_backend.py) retains packed weights and expands tiles as needed. Its measured time includes unpacking. It is useful for testing the saved layout and is not a fused CUDA inference benchmark. Each model must fit on one device. There is no CPU fallback when CUDA is requested.

For example, on a CUDA host with a suitable Faber build, convert on one GPU and split inference jobs between two independent workers using a shared output directory.

```sh
CUDA_VISIBLE_DEVICES=0 ./quanta quantize --device cuda \
  --model ./models/small --format affine-4bit --format nvfp4 --output ./runs/gpu
# After successful conversion, run one command per worker.
CUDA_VISIBLE_DEVICES=0 ./quanta measure --backend torch-cuda --output ./runs/gpu \
  --workers 2 --rank 0 --prompt "Explain the water cycle."
CUDA_VISIBLE_DEVICES=1 ./quanta measure --backend torch-cuda --output ./runs/gpu \
  --workers 2 --rank 1 --prompt "Explain the water cycle."
```

Rank assignment uses every Nth entry of the completed batch. These commands distribute independent comparisons. They do not split a single model across GPUs or provision a cluster. CPU conversion and both MLX and PyTorch CPU inference were exercised on macOS. The Linux CUDA path was exercised on one RTX 5070 with Faber 1.41, PyTorch 2.11 with CUDA 13 and Transformers 4.57.3. A SmolLM2-135M-Instruct BF16 checkpoint converted to 4-bit affine in five passes, then ran through the PyTorch CUDA backend. Multi-node execution is unverified. Direct Faber Metal dispatch requires a compatible KIR printer. The desktop uses bundled, pre-generated Metal kernels.


## Check the CLI

From a source checkout with the quantization encoder library installed, generate a small synthetic model using a Python environment with MLX and tokenizers. Then exercise conversion and both loading paths as appropriate for the host.

```sh
python3 Tools/benchmark_fixture.py .build/fixtures
./quanta benchmark --device cpu --threads 2 --verify --chunk-budget 8 \
  --model .build/fixtures/test-bf16 --format affine-4bit --output .build/cli-test-run \
  --backend mlx --steps 8 --trials 2 --prompt "Explain why the sky looks blue."
```

Run `python3 Tools/test_cli_batches.py` to compare split and unsplit outputs on two generated inputs with two formats. It uses the Faber CPU device and checks the shard index, payloads, job count and timing totals.

Run `python3 Tools/packed_check.py torch-cpu` or `python3 Tools/packed_check.py torch-cuda` in the PyTorch environment to check every affine code and bit alignment against an independent bitstream.
