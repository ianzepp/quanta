"""MLX-LM adapter for the Gradus packed layout."""

import time
from quanta_server import inputs, valid_recipe
import mlx.core as mx
import mlx.nn as nn
from mlx.utils import tree_unflatten
from mlx_lm.models.cache import make_prompt_cache
from mlx_lm.utils import _get_classes


class Packed(nn.Module):
    """Keep the Gradus words in place. NVFP4 adds an explicit per-matrix factor."""

    def __init__(self, original, tensors, prefix, options, dtype):
        super().__init__()
        self._embedding = isinstance(original, nn.Embedding)
        self._dtype = dtype
        self._options = options
        self.weight = tensors[prefix + ".weight"]
        self.scales = tensors[prefix + ".scales"]
        rows, cols = original.weight.shape
        if self.weight.shape != (
            rows,
            cols * options["bits"] // 32,
        ) or self.scales.shape != (rows, cols // options["group_size"]):
            raise ValueError(f"Packed dimensions disagree with config at {prefix}")
        if options["mode"] == "affine":
            self.biases = tensors[prefix + ".biases"]
        if options["mode"] == "nvfp4":
            self.global_scale = tensors[prefix + ".global_scale"]
        if "bias" in original:
            self.bias = tensors[prefix + ".bias"]

    def _scaled(self, value, dtype):
        if "global_scale" in self:
            value = value * self.global_scale
        return value.astype(dtype)

    def as_linear(self, x):
        # Scaling a completed FP16 dot product can overflow before the
        # tensor-wide factor is applied. Scale the activations first.
        if "global_scale" in self:
            x = (x * self.global_scale).astype(x.dtype)
        out = mx.quantized_matmul(
            x, self.weight, self.scales, self.get("biases"), **self._options
        )
        return out.astype(x.dtype)

    def __call__(self, x):
        if self._embedding:
            biases = self.biases[x] if "biases" in self else None
            rows = mx.dequantize(
                self.weight[x], self.scales[x], biases, **self._options
            )
            return self._scaled(rows, self._dtype)
        out = self.as_linear(x)
        return out + self.bias if "bias" in self else out


def load_packed(path, config, options, dtype):
    if config.get("model_file") or not config["model_type"].isidentifier():
        raise ValueError("Only built-in MLX-LM architectures are supported.")
    cls, args = _get_classes(config)
    model = cls(args.from_dict(config))
    weights = {}
    for file in options.get("shards", [path]):
        chunk, metadata = mx.load(str(file), return_metadata=True)
        if not valid_recipe(metadata, options) or weights.keys() & chunk.keys():
            raise ValueError("Unexpected packed format or duplicate tensor.")
        weights.update(chunk)
    if hasattr(model, "sanitize"):
        weights = model.sanitize(weights)
    recipe = {k: options[k] for k in ("mode", "bits", "group_size")}
    replacements = []
    for name, layer in model.named_modules():
        if name + ".scales" not in weights:
            continue
        if not isinstance(layer, (nn.Linear, nn.Embedding)):
            raise ValueError(
                f"Unsupported packed layer {name} ({type(layer).__name__})"
            )
        replacements.append((name, Packed(layer, weights, name, recipe, dtype)))
    if not replacements:
        raise ValueError("No packed layers matched this architecture.")
    model.update_modules(tree_unflatten(replacements))
    model.load_weights(list(weights.items()), strict=True)
    model.eval()
    mx.eval(model.parameters())
    return model


class Session:
    def __init__(self, path, spec, prompt, chat, steps):
        config, self.tokenizer, ids = inputs(spec, prompt, chat, steps)
        self.count = len(ids)
        self.steps = steps
        self.prompt = mx.array(ids, dtype=mx.int32)[None]
        dtype = {"F16": mx.float16, "BF16": mx.bfloat16, "F32": mx.float32}[
            spec["dtype"]
        ]
        self.model = load_packed(path, config, spec, dtype)
        self.eos = config.get("eos_token_id", self.tokenizer.eos_token_id)
        if not isinstance(self.eos, list):
            self.eos = [self.eos]
        self.measure(min(steps, 4))

    def measure(self, steps):
        # Each repetition owns its KV cache. Synchronize boundaries explicitly.
        cache = make_prompt_cache(self.model)
        mx.eval(self.prompt)
        mx.synchronize()
        begin = time.perf_counter()
        start = 0
        while self.count - start > 512:
            self.model(self.prompt[:, start : start + 512], cache=cache)
            mx.eval([c.state for c in cache])
            start += 512
        logits = self.model(self.prompt[:, start:], cache=cache)[:, -1, :]
        token = mx.argmax(logits, axis=-1)
        mx.eval(token)
        boundary = time.perf_counter()
        first_logits = logits
        tokens = [token]
        for _ in range(steps):
            logits = self.model(token[:, None], cache=cache)[:, -1, :]
            token = mx.argmax(logits, axis=-1)
            mx.eval(token)
            tokens.append(token)
        end = time.perf_counter()
        if not (mx.isfinite(first_logits).all() & mx.isfinite(logits).all()).item():
            raise ValueError("Model produced non-finite logits.")
        output = []
        for t in mx.concatenate(tokens).tolist():
            if t in self.eos:
                break
            output.append(t)
        return dict(
            promptTokens=self.count,
            decodeTokens=steps,
            prefillSeconds=boundary - begin,
            decodeSeconds=end - boundary,
            text=self.tokenizer.decode(output, skip_special_tokens=True),
        )


def setup(name):
    if not mx.metal.is_available() or mx.default_device() != mx.gpu:
        raise RuntimeError("MLX Metal GPU unavailable.")


def clear():
    mx.clear_cache()
