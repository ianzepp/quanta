# Headless Quanta

The [Faber driver](CLI/src/main.fab) validates the target list, executes every model × target pair with Gradus and records per-conversion durations. The [Python launcher](quanta) stages files, invokes Faber, waits for all conversions, and optionally starts the same local inference service as the app. There is no Swift dependency.

## Setup

Use Python 3.9+ for the launcher, a Faber 1.41 compiler with the requested device backend, and a Gradus checkout containing the quantization example. The launcher stages the Gradus driver without its main block and tests as a sibling module in a temporary Faber package. This keeps the conversion implementation in Gradus. The driver uses its package-internal API, so use the tested revision below.

```sh
mkdir -p .build/providers
git clone https://github.com/faberlang/gradus.git .build/providers/gradus
git -C .build/providers/gradus checkout --detach bf594a24dfd4a95e11a8181483b7329f7487c5a6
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

- **quantize** accepts the conversion options alone. Choose `affine-4bit`, `affine-6bit`, `affine-8bit`, `mxfp4` or `nvfp4`. Add `--verify` for Gradus reconstruction statistics, `--keep-embeddings` or `--quantize-head` for policy changes. A file argument selects just that file. Use a folder for indexed model shards. Input staging uses hard links where possible and copies otherwise.
- **benchmark** converts first and then benchmarks all outputs. Use `--raw` for prompts without a chat template. Input model folders need local architecture and tokenizer files.
- **measure** reruns inference on an existing batch. Supply `--output`, `--backend`, `--prompt` and optional timing or interpreter flags. No Faber build or conversion is needed.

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

Rank assignment uses every Nth entry of the completed batch. These commands distribute independent comparisons. They do not split a single model across GPUs or provision a cluster. CPU conversion and MLX and PyTorch CPU inference were exercised locally on macOS. The Faber driver emitted 86 PTX entries for the SM80 profile. Linux, physical CUDA devices and multi-node execution still need hardware validation. Direct Faber Metal dispatch requires a compatible KIR printer. The desktop uses bundled, pre-generated Metal kernels.
