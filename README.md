# Quanta

**Quantize a SafeTensors model and see what changes.** Quanta is a native macOS app for inspecting weights, exporting smaller checkpoints and comparing how quickly each version answers the same prompt. It uses SwiftUI for the workspace and [Faber](https://github.com/faberlang/faber) to compile [Gradus](https://github.com/faberlang/gradus) quantization kernels for Metal. A [headless CLI](CLI.md) also runs on Linux with CUDA.

![Quanta comparing BF16 and 4-bit affine weights for a SmolLM2 matrix, with the conversion plan and a 963 MB output estimate](Screenshots/workspace.png)

*The screenshots use [SmolLM2-1.7B-Instruct](https://huggingface.co/HuggingFaceTB/SmolLM2-1.7B-Instruct) in BF16. With 4-bit affine weights and groups of 64, Quanta converts 169 matrices, copies 49 tensors unchanged and reduces the checkpoint from 3.42 GB to 963 MB.*

[Build](#build-and-run) · [Inspect weights](#inspect-weights) · [Formats](#formats-and-export) · [Benchmark](#benchmark-a-prompt) · [CLI](CLI.md) · [How it works](#how-it-works)

## Build and run

Use an Apple Silicon Mac running macOS 15 or later, with Xcode selected as the active developer directory and Python 3 installed.

```sh
git clone https://github.com/ianzepp/quanta.git
cd quanta
./build.sh
open dist/Quanta.app
```

The build creates a locally signed app using the included Metal sources. You can inspect and export weights without installing Faber, downloading a model or starting an inference server.

**Try the sample.** Choose **File → Open Sample** to load a [synthetic F16 checkpoint](Tools/sample.py). Select a matrix, switch between 4-bit and 8-bit affine, and watch the error and estimated file size change. For inference, open a complete language model.

## Inspect weights

Drag a single floating-point SafeTensors file into **Quantize** or press **⌘O**. Search the tensor list by name. The **Action** column shows which tensors will change. Hover over a row to see why a tensor will be copied.

Select a matrix to compare the original weights in blue with values reconstructed from the packed output in green. In the two views below, the same matrix from the opening screenshot uses MXFP4. The spikes show how many different weights round to the same values. The individual traces show where they differ.

| Distribution of the sampled weights | First 96 weights, in order |
| --- | --- |
| [![MXFP4 reconstruction forming sharp peaks over the original BF16 distribution](Screenshots/distribution.png)](Screenshots/distribution.png) | [![Original and reconstructed values for individual weights in the same MXFP4 matrix](Screenshots/values.png)](Screenshots/values.png) |

- **Distribution** uses up to the first 65,536 weights. Both traces share 96 bins over a symmetric range based on the 99.9th percentile of absolute values. Outliers count toward the outer bins.
- **Values** lets you page through the sample 96 weights at a time. Hover over the graph for a numeric comparison.
- **RMSE** is the root mean square difference between the original and reconstructed weights in that sample. It measures reconstruction error for the selected tensor. Use a task-specific evaluation to assess model quality.

## Formats and export

Quanta offers 29 configurations across three encoders. Affine combines any of the three bit widths, group sizes and scale types. The two floating-point formats use fixed layouts.

| Encoder | Weight bits | Weights per group | Scale and bias storage |
| --- | --- | --- | --- |
| Group affine | 4, 6, 8 | 32, 64, 128 | BF16, F16 or F32 scale and bias per group |
| MXFP4 | 4 | 32 | E8M0 power-of-two scale per group |
| NVFP4 | 4 | 16 | E4M3 scale per group and one F32 scale per matrix |

Smaller groups let scales follow local changes more closely, at the cost of extra storage. In the opening screenshot, each group of 64 weights shares a 16-bit scale and a 16-bit bias. That adds half a bit per weight, bringing the group to **4.50 bits per weight**. The output estimate also counts the file header, tensor-wide scales and unchanged tensors.

Quanta converts two-dimensional F32, F16 and BF16 tensors whose names end in `.weight`. Each matrix must have at least 1,024 elements and a row width divisible by the group size. Normalization weights are copied. Embeddings are enabled by default, and separate output heads are opt-in.

Press **⌘E** to export a new file. Quanta validates the tensor directory before moving the temporary file into place. It refuses to overwrite existing files and discards partial output on cancellation.

**Using the result.** Each converted matrix has U32 packed weights and sibling scales, plus affine biases or an NVFP4 global scale where applicable. The desktop records `quanta.recipe` and `quanta.scale` in the metadata. This is a weights-only export. A loader must understand the packed layout and have the matching architecture and tokenizer. Start from the original floating-point checkpoint for each conversion.

## Benchmark a prompt

The **Benchmark** pane runs inference locally through MLX-LM. Choose a Python executable with MLX-LM installed using the environment selector in the sidebar, or create a dedicated environment in the default location.

```sh
runtime="$HOME/Library/Application Support/Quanta/runtime"
python3 -m venv "$runtime"
"$runtime/bin/python" -m pip install mlx-lm
```

1. Click **Add…** or press **⌘O**. Select one or more single-file causal language models with `config.json` and a tokenizer alongside the weights. You can also select folders containing `model.safetensors`.
2. Enter a prompt. Turn off **Chat template** for a plain text model. Choose the targets, decode steps and trial count. Affine targets share the selected group size and scale type.
3. Press **⌘R**. Quanta converts every selected model and target first. Then it starts a local server and loads each successful conversion in turn. Select a result to read the last answer or inspect an error.

![Quanta benchmarking five quantizations of SmolLM2 on one prompt, with model sizes, conversion times, prefill and decode rates, and a generated answer](Screenshots/benchmark.png)

*In this run, 4-bit affine and NVFP4 both produced 963 MB files. Their median decode rates were 233.9 and 134.0 tokens/s respectively across three trials. The answer and timing details below the table come from the last trial of the selected row.*

| Measurement | What it includes |
| --- | --- |
| Quantize | Seconds to convert and write that checkpoint |
| Prefill | Prompt tokens per second through selection of the first output token |
| Decode | Subsequent tokens per second over the chosen number of greedy decode steps |

Each target gets one untimed warm-up. Each trial starts with a fresh key-value (KV) cache. The rates exclude model loading, tokenization, HTTP transport and detokenization. Decode continues for the fixed step count even after the end token, while the displayed answer stops there. Check the prompt token count when comparing models with different tokenizers or chat templates.

**Storage and privacy.** Allow enough temporary disk space for the whole batch. The server listens on loopback, uses local files and leaves remote model code disabled. Quanta stops the server and removes temporary weights on completion, cancellation or normal quit. **Save JSON…** records the prompt, generated answers, median rates and individual trial timings.

## Command line

Use the [CLI guide](CLI.md) for Faber and Gradus setup, indexed checkpoints, Linux and CUDA, and distributing independent comparisons across workers. After setup, this command writes two converted model directories and a batch manifest.

```sh
./quanta quantize --model ./models/small --device cpu \
  --format affine-4bit --format mxfp4 --output ./runs/comparison
```

Use `./quanta benchmark` to convert and time a batch, or `./quanta measure` to try another prompt on saved conversions. The CLI keeps the outputs. Its `timing.json` separates end-to-end wall time from time spent inside Gradus.

## How it works

| Source | Responsibility |
| --- | --- |
| [Faber entry points](Kernels) and [generator](Tools/generate.py) | Specialize the [Gradus encoders](https://github.com/faberlang/gradus/tree/bf594a24dfd4a95e11a8181483b7329f7487c5a6/src/quant) and emit Metal through Faber’s kernel intermediate representation |
| [Model.swift](Sources/Model.swift) | Validate the SafeTensors header and byte ranges, decide which matrices qualify and plan the output layout |
| [Engine.swift](Sources/Engine.swift) | Widen and check input values, dispatch the Metal kernels, decode the preview and write packed weights |
| [Benchmark.swift](Sources/Benchmark.swift) and [server](Runtime/server.py) | Sequence conversion and inference, isolate the server for one run and collect individual measurements |
| [MLX adapter](Runtime/mlx_backend.py) and [PyTorch adapter](Runtime/torch_backend.py) | Run packed matrix multiplication on MLX or unpack tiles during PyTorch inference |
| [Faber CLI driver](CLI/src/main.fab) | Run Gradus conversions in one device session with scoped scratch storage for each pass |

The desktop GPU produces the group parameters and packed words. Swift checks eight input values at a time and batches up to eight windows of 1,048,576 weights per Metal command buffer. Previews allocate one window. Only the final window needs padding. Groups stay within rows. NVFP4 scans the entire matrix for its global scale even in preview.

The desktop benchmark was tested with BF16 and F16 versions of SmolLM2-1.7B-Instruct. Other models need a supported architecture and matching weight names. The PyTorch reference includes tile unpacking in its timings, so compare results within the same backend.

## Tests and regeneration

```sh
uv run --with numpy --with ml_dtypes --with safetensors ./test.sh
./bench-test.sh /path/to/mlx/bin/python
```

[Boundary tests](Tools/Checks.swift) cover malformed inputs, changing files, cancellation, partial windows and byte-for-byte agreement across batch sizes. The [independent verifier](Tools/verify.py) opens all 29 exports with Hugging Face SafeTensors and unpacks codes with NumPy. Pass a small checkpoint to `./test.sh` to replace the sample. The test writes every variant under `.build/`.

The [benchmark smoke test](Tools/BenchmarkSmoke.swift) generates two tiny causal models, checks that all conversions finish before the server starts and verifies token counts and timings. Supply local checkpoint paths after the Python executable to test real models.

<details>
<summary>Regenerate the Metal kernels</summary>

Use Faber 1.41 danger-zone, a compatible Metal KIR printer and the Gradus revision in the [CLI setup](CLI.md#setup). Set `LIBRARY_HOME` to the directory containing the `gradus/` checkout.

```sh
FABER_BIN=faber-danger-zone METAL_EMITTER=faber-emit-metal python3 Tools/generate.py "$LIBRARY_HOME"
./build.sh
```

The generator checks each specialization and identifies the parameter and packing kernels by their buffer signatures. The desktop build uses the checked-in [Metal sources](Generated).

</details>
