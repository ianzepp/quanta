"""Small deterministic causal checkpoints for local plumbing tests, never for speed claims."""

from pathlib import Path
import json
import sys

import mlx.core as mx
from tokenizers import Tokenizer, models, pre_tokenizers

config = {
    "model_type": "llama",
    "architectures": ["LlamaForCausalLM"],
    "hidden_size": 128,
    "intermediate_size": 256,
    "num_hidden_layers": 2,
    "num_attention_heads": 4,
    "num_key_value_heads": 4,
    "rms_norm_eps": 1e-5,
    "rope_theta": 10000.0,
    "tie_word_embeddings": True,
    "vocab_size": 128,
    "max_position_embeddings": 2048,
    "eos_token_id": 2,
}
words = [
    "[UNK]",
    "[BOS]",
    "[EOS]",
    "Explain",
    "why",
    "the",
    "sky",
    "looks",
    "blue",
    ".",
]
vocab = {w: i for i, w in enumerate(words)}
vocab.update({f"w{i}": i for i in range(len(words), 128)})
tokenizer = Tokenizer(models.WordLevel(vocab, unk_token="[UNK]"))
tokenizer.pre_tokenizer = pre_tokenizers.Whitespace()
for dtype, name in [(mx.bfloat16, "test-bf16"), (mx.float16, "test-f16")]:
    mx.random.seed(7)
    dest = Path(sys.argv[1]) / name
    dest.mkdir(parents=True, exist_ok=True)
    (dest / "config.json").write_text(json.dumps(config))
    tokenizer.save(str(dest / "tokenizer.json"))
    (dest / "tokenizer_config.json").write_text(
        json.dumps(
            {
                "tokenizer_class": "PreTrainedTokenizerFast",
                "eos_token": "[EOS]",
                "unk_token": "[UNK]",
                "chat_template": "{{ messages[0]['content'] }}",
            }
        )
    )

    def matrix(rows, columns):
        return (mx.random.normal((rows, columns)) * 0.04).astype(dtype)

    weights = {
        "model.embed_tokens.weight": matrix(128, 128),
        "model.norm.weight": mx.ones(128, dtype),
    }
    for i in range(2):
        prefix = f"model.layers.{i}."
        for n in ("input_layernorm", "post_attention_layernorm"):
            weights[prefix + n + ".weight"] = mx.ones(128, dtype)
        for n in ("q", "k", "v", "o"):
            weights[prefix + "self_attn." + n + "_proj.weight"] = matrix(128, 128)
        for n in ("gate", "up", "down"):
            weights[prefix + "mlp." + n + "_proj.weight"] = (
                matrix(128, 256) if n == "down" else matrix(256, 128)
            )
    mx.save_safetensors(
        str(dest / "model.safetensors"), weights, metadata={"format": "mlx"}
    )
