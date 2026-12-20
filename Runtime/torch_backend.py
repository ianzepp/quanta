"""Portable packed-weight reference. Unpacking and matrix multiplication are both timed."""

import time

import torch
from accelerate import init_empty_weights
import torch.nn.functional as F
from safetensors import safe_open
from transformers import AutoConfig, AutoModelForCausalLM
from quanta_server import inputs, valid_recipe

device = None


def setup(name):
    global device
    if name == "torch-cpu":
        device = torch.device("cpu")
    elif name == "torch-cuda" and torch.cuda.is_available():
        device = torch.device("cuda", torch.cuda.current_device())
    else:
        raise RuntimeError(f"Unavailable inference backend: {name}")


def clear():
    if device.type == "cuda":
        torch.cuda.empty_cache()


def sync():
    if device.type == "cuda":
        torch.cuda.synchronize()


class Packed(torch.nn.Module):
    """Decode a bounded row tile at a time, retaining only packed weights between calls."""

    def __init__(self, tensors, name, spec, embedding, dtype):
        super().__init__()
        self.embedding = embedding
        self.dtype = dtype
        self.bits = spec["bits"]
        self.group = spec["group_size"]
        self.words = tensors.pop(name + ".weight").view(torch.int32)
        self.scales = tensors.pop(name + ".scales")
        self.bias = tensors.pop(name + ".bias", None)
        self.cols = self.scales.shape[-1] * self.group
        self.biases = None
        if spec["mode"] == "affine":
            self.biases = tensors.pop(name + ".biases")
        else:
            codes = self.scales
            if spec["mode"] == "mxfp4":
                self.scales = torch.exp2(codes.float() - 127)
            else:
                factor = tensors.pop(name + ".global_scale")
                self.scales = codes.view(torch.float8_e4m3fn).float() * factor
            self.levels = torch.tensor(
                [0, 0.5, 1, 1.5, 2, 3, 4, 6, 0, -0.5, -1, -1.5, -2, -3, -4, -6],
                device=device,
            )
        bits = torch.arange(self.cols, device=device, dtype=torch.int32) * self.bits
        self.word = bits // 32
        self.shift = bits % 32

    def unpack(self, rows):
        words = self.words[rows]
        q = words[..., self.word] >> self.shift
        if self.bits == 6:
            upper = words[..., (self.word + 1).clamp_max(words.shape[-1] - 1)]
            # Signed right shifts replicate bit 31. Keep only the low 2 or 4
            # available bits before joining the following word.
            kept = (32 - self.shift).clamp_max(6)
            q = (q & ((1 << kept) - 1)) | (upper << kept)
        q &= (1 << self.bits) - 1
        values = self.levels[q] if self.biases is None else q.float()
        values = values.unflatten(-1, (-1, self.group)) * self.scales[rows].unsqueeze(
            -1
        )
        if self.biases is not None:
            values = values + self.biases[rows].unsqueeze(-1)
        return values.flatten(-2).to(self.dtype)

    def forward(self, x):
        if self.embedding:
            return self.unpack(x)
        tile = max(1, 2097152 // self.cols)
        result = torch.cat(
            [
                F.linear(x, self.unpack(slice(i, i + tile)))
                for i in range(0, len(self.words), tile)
            ],
            dim=-1,
        )
        return result if self.bias is None else result + self.bias


def load(path, spec):
    conf = AutoConfig.from_pretrained(
        spec["folder"], local_files_only=True, trust_remote_code=False
    )
    # The packed modules below own the quantization layout.
    for field in ("quantization", "quantization_config"):
        if hasattr(conf, field):
            delattr(conf, field)
    with init_empty_weights(include_buffers=False):
        model = AutoModelForCausalLM.from_config(conf, trust_remote_code=False)
    weights = {}
    for file in spec.get("shards", [path]):
        with safe_open(str(file), framework="pt", device="cpu") as f:
            if not valid_recipe(f.metadata(), spec) or weights.keys() & set(f.keys()):
                raise ValueError("Unexpected packed format or duplicate tensor.")
            weights.update({k: f.get_tensor(k).to(device) for k in f.keys()})
    dtype = (
        torch.float32
        if device.type == "cpu"
        else {"BF16": torch.bfloat16, "F32": torch.float32, "F16": torch.float16}[
            spec["dtype"]
        ]
    )
    replaced = 0
    for name, module in list(model.named_modules()):
        if name + ".scales" not in weights:
            continue
        if not isinstance(module, (torch.nn.Linear, torch.nn.Embedding)):
            raise ValueError(f"Unsupported packed module {name}")
        is_embedding = isinstance(module, torch.nn.Embedding)
        # Tied output projection uses exactly the same packed storage.
        if (
            is_embedding
            and module is model.get_input_embeddings()
            and conf.tie_word_embeddings
        ):
            output = Packed(dict(weights), name, spec, False, dtype)
            model.set_output_embeddings(output)
            weights.pop("lm_head.weight", None)
        model.set_submodule(name, Packed(weights, name, spec, is_embedding, dtype))
        replaced += 1
    if not replaced:
        raise ValueError("No compatible packed layers")
    if (
        conf.tie_word_embeddings
        and "lm_head.weight" in model.state_dict()
        and "lm_head.weight" not in weights
    ):
        weights["lm_head.weight"] = weights["model.embed_tokens.weight"]
    model.load_state_dict(
        {k: v.to(dtype) if v.is_floating_point() else v for k, v in weights.items()},
        strict=True,
        assign=True,
    )
    return model.to(device).eval()


class Session:
    def __init__(self, path, spec, prompt, chat, steps):
        config, self.tokenizer, ids = inputs(spec, prompt, chat, steps)
        self.steps = steps
        self.prompt = torch.tensor([ids], device=device)
        self.model = load(path, spec)
        eos = config.get("eos_token_id", self.tokenizer.eos_token_id)
        self.eos = eos if isinstance(eos, list) else [eos]
        self.measure(min(steps, 4))

    @torch.inference_mode()
    def measure(self, steps):
        sync()
        begin = time.perf_counter()
        out = self.model(self.prompt, use_cache=True)
        first = out.logits[:, -1, :]
        token = first.argmax(-1, keepdim=True)
        sync()
        boundary = time.perf_counter()
        tokens = [token]
        for _ in range(steps):
            out = self.model(token, past_key_values=out.past_key_values, use_cache=True)
            token = out.logits[:, -1, :].argmax(-1, keepdim=True)
            tokens.append(token)
        sync()
        end = time.perf_counter()
        if not torch.isfinite(first).all() or not torch.isfinite(out.logits).all():
            raise ValueError("Non-finite model logits")
        visible = []
        for t in torch.cat(tokens, dim=1)[0].tolist():
            if t in self.eos:
                break
            visible.append(t)
        return dict(
            promptTokens=self.prompt.shape[-1],
            decodeTokens=steps,
            prefillSeconds=boundary - begin,
            decodeSeconds=end - boundary,
            text=self.tokenizer.decode(visible, skip_special_tokens=True),
        )
