"""Make a small synthetic FP16 checkpoint for offline exploration."""

import json
import random
import struct
import sys

rng = random.Random(9754)
header = {"__metadata__": {"source": "Synthetic demo weights"}}
data = bytearray()


def add(name, shape, sigma):
    start = len(data)
    for _ in range(shape[0]):
        row = (
            [rng.gauss(0, sigma) for _ in range(shape[-1])]
            if len(shape) == 2
            else [1.0]
        )
        data.extend(struct.pack("<%de" % len(row), *row))
    header[name] = {"dtype": "F16", "shape": shape, "data_offsets": [start, len(data)]}


add("model.embed_tokens.weight", [1024, 256], 0.025)
for i in range(3):
    for name, dims in [
        ("attn.q_proj", [256, 256]),
        ("attn.v_proj", [256, 256]),
        ("mlp.up_proj", [512, 256]),
        ("mlp.down_proj", [256, 512]),
        ("norm", [256]),
    ]:
        add(f"model.layers.{i}.{name}.weight", dims, 0.03 * (1 + i * 0.15))
add("lm_head.weight", [1024, 256], 0.025)
j = json.dumps(header).encode()
j += b" " * (-len(j) % 8)
with open(sys.argv[1], "wb") as f:
    f.write(struct.pack("<Q", len(j)) + j + data)
