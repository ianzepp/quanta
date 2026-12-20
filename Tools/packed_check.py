"""Exercise all affine codes at every word offset with an independent bitstream."""

import importlib
import torch
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "Runtime"))
sys.modules["quanta_server"] = importlib.import_module("server")
torch_backend = importlib.import_module("torch_backend")

torch_backend.setup(sys.argv[1] if len(sys.argv) > 1 else "torch-cpu")
device = torch_backend.device
for bits in [4, 6, 8]:
    n = 1 << bits
    values = [[(r + c) % n for c in range(64)] for r in range(n)]
    raw = bytearray()
    for row in values:
        value = sum(q << (i * bits) for i, q in enumerate(row))
        raw.extend(value.to_bytes(64 * bits // 8, "little"))
    packed = torch.frombuffer(raw, dtype=torch.int32).reshape(n, -1).to(device)
    weights = {
        "m.weight": packed,
        "m.scales": torch.ones(n, 1, device=device),
        "m.biases": torch.zeros(n, 1, device=device),
    }
    layer = torch_backend.Packed(
        weights,
        "m",
        dict(group_size=64, bits=bits, mode="affine"),
        False,
        torch.float32,
    )
    torch.testing.assert_close(
        layer.unpack(slice(None)),
        torch.tensor(values, dtype=torch.float32, device=device),
        atol=0,
        rtol=0,
    )
    print(f"{bits} bits, {n} rows, 64 offsets: exact")
