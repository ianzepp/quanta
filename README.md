# Quanta

Inspect, quantize and benchmark SafeTensors models on an Apple Silicon Mac. The [command line](CLI.md) also supports headless conversion and testing. Quanta uses SwiftUI for the workspace and runs Faber-compiled Gradus encoders on Metal. All weights stay local.

## Try it

Use an Apple Silicon Mac running macOS 15 or later with Xcode selected as the active developer directory and Python 3 installed. The build uses the included Metal sources and creates a locally signed app with a synthetic checkpoint.

```sh
git clone https://github.com/ianzepp/quanta.git
cd quanta
./build.sh
open dist/Quanta.app
```

Try **File → Open Sample** to explore the synthetic F16 weights. Open your own SafeTensors file with **⌘O** or drag it into the window. Select a tensor to compare source and reconstructed values. Hover over either trace for a numeric readout. Switch between formats to see how the output size and sampled reconstruction error change.

Use **⌘E** to save a new file. Quanta checks the exported directory of tensors, then moves the temporary file into place. It refuses existing names. Cancellation discards the partial output.

## Benchmark a prompt

The Benchmark pane needs a local Python environment with MLX-LM. Use the **MLX environment** control to choose its Python executable, or install one in the default location. Quantize works independently of this environment.

```sh
runtime="$HOME/Library/Application Support/Quanta/runtime"
python3 -m venv "$runtime"
"$runtime/bin/python" -m pip install mlx-lm
```

1. Open **Benchmark**. Add one or more single-file causal language models with a local `config.json` and tokenizer next to each checkpoint. Choose a folder for `model.safetensors` or select the weights directly. The bundled preview sample has no tokenizer or language model.
2. Enter a prompt, choose the target formats, group and scale settings, and set decode steps and trial count. Turn off **Chat template** for plain text models. Affine targets share one group and scale choice per batch. The benchmark quantizes eligible embeddings and preserves separate output heads.
3. Press **⌘R**. All selected conversions finish before the local MLX server starts. The table shows conversion seconds, output size, median prefill and decode tokens per second. Click a row for its answer or error. **Save JSON** includes prompt text, answers and each trial's timings.

The server binds to an ephemeral loopback port, accepts requests from this run and loads one converted model at a time. It uses local tokenizer files and built-in architectures without remote code. Normal completion, cancellation or quitting closes the server and removes the temporary weights. Plan for enough free space to hold the full batch. A conversion error stays on its row and other valid conversions can still run.

Each model gets one untimed warm-up and each trial begins with a new KV cache. Prefill counts prompt tokens through synchronized first-token selection. Decode counts a fixed number of subsequent greedy steps even after EOS so every target does the same amount of work. The displayed answer stops at EOS. Tokenization, model loading, warm-up, HTTP transport and detokenization are excluded. A chat template can change token counts across models. Compare the counts before interpreting throughput.

The [MLX adapter](Runtime/mlx_backend.py) uses packed matrix multiplication and applies the NVFP4 tensor factor before linear projection to avoid overflowing an intermediate F16 result. Tested on SmolLM2-1.7B-Instruct in BF16 and F16. Other architectures depend on MLX-LM support and matching weight names. These measurements describe this backend and workload.

## Formats

| Encoder | Weight bits | Group sizes | Scales |
| --- | --- | --- | --- |
| Group affine | 4, 6, 8 | 32, 64, 128 | BF16, F16 or F32, with matching biases |
| MXFP4 | 4 | 32 | E8M0 |
| NVFP4 | 4 | 16 | E4M3 with an F32 scale per tensor |

The input must contain floating-point weight matrices. Quanta converts F32, F16 and BF16 tensors named with a `.weight` suffix when they have at least 1,024 elements and their last dimension is divisible by the group size. Normalization weights are copied. Embeddings are enabled by default and output heads are opt-in. Inspect the Action column for the exact plan. Hover over a copied tensor for its reason.

Each converted matrix produces U32 packed weights and sibling scales plus affine biases or an NVFP4 global scale as applicable. Quanta writes `quanta.recipe` and `quanta.scale` into the metadata. The file contains weights only. A consumer needs to understand the Gradus layout and use the matching architecture and quantization settings. The Quantize pane exports a single file. Use the Benchmark pane with the original model folder for inference. The CLI can also write converted model directories. Start from floating-point weights in both cases.

The size estimate includes headers and copied tensors. Bits per weight describes the encoded groups. The preview decodes the first 65,536 weights or the entire matrix if smaller, and reports RMSE over that sample. The histogram uses a shared symmetric range based on the 99.9th percentile of absolute values, counting outliers in the outer bins. Values view pages through 96 weights at a time. The NVFP4 global scale uses the entire tensor even for preview.

## Build the kernels

The checked-in Metal sources make a normal build independent of the compiler installation. The English Faber entry points in [Kernels](Kernels) call [Gradus quantization](https://github.com/faberlang/gradus/tree/bf594a24dfd4a95e11a8181483b7329f7487c5a6/src/quant). To regenerate, use Faber 1.41 danger-zone, a compatible Metal KIR printer and a library home containing that Gradus checkout as `gradus/`.

```sh
FABER_BIN=faber-danger-zone METAL_EMITTER=faber-emit-metal python3 Tools/generate.py "$LIBRARY_HOME"
./build.sh
```

The generator checks each specialization, emits Metal-profile KIR and names the two generated functions by buffer signature. The Swift host supplies KIR scalar and extent records, widens and checks eight values at a time, computes the NVFP4 tensor scale following Gradus, and serializes the results. Exports bind up to eight aligned windows of 1,048,576 weights per Metal command buffer. Previews allocate one window. The kernel geometry stays fixed. Only the final strip needs padding. Groups never span row boundaries. The GPU produces both the group parameters and the packed words. No CPU encoder fallback is included.

## Verification

Run the boundary checks and all 29 combinations on the synthetic sample. An optional path argument replaces the sample. Choose a small checkpoint because this test writes all 29 variants beneath `.build/`.

```sh
uv run --with numpy --with ml_dtypes --with safetensors ./test.sh
```

[Tools/verify.py](Tools/verify.py) opens the exports with Hugging Face SafeTensors, checks copied bytes, names and dimensions, unpacks little-endian codes independently, and measures relative RMS error. It uses every row up to 4,096 rows and the first, middle and last rows of larger matrices. The numerical thresholds are regression checks for the example weights. They do not establish model accuracy or inference compatibility.

[Tools/Checks.swift](Tools/Checks.swift) exercises malformed offsets, output collisions, changed inputs, non-finite weights, incompatible geometry, cancellation, partial strips, overwrite protection and packed input rejection.


Run `./bench-test.sh /path/to/mlx/bin/python` to generate two tiny deterministic causal models, convert all five target families and verify phase ordering, token counts and timed responses. Add one or more local weight paths after the interpreter to use real models instead. The synthetic models only test execution.
