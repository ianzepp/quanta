"""Validate a Quanta export independently with safetensors and NumPy."""

import sys
import numpy as np
from safetensors import safe_open

import ml_dtypes  # noqa: F401 - Register BF16 with NumPy.


def verify(src, dst):
    with safe_open(src, framework="numpy") as a, safe_open(dst, framework="numpy") as b:
        recipe = b.metadata()["quanta.recipe"]
        affine = recipe.startswith("affine")
        bits, group = (
            map(int, recipe.split("-")[1:3])
            if affine
            else (4, 32 if recipe == "mxfp4" else 16)
        )
        total, err, ref = 0, 0.0, 0.0
        expected = set(a.keys())
        for key in a.keys():
            x, y = a.get_tensor(key), b.get_tensor(key)
            if y.dtype != np.uint32 or x.dtype == y.dtype:
                assert (
                    x.dtype == y.dtype
                    and x.shape == y.shape
                    and x.tobytes() == y.tobytes()
                )
                continue
            prefix = key[:-6]
            assert y.shape == (x.shape[0], x.shape[1] * bits // 32)
            scales = b.get_tensor(prefix + "scales")
            expected.add(prefix + "scales")
            assert scales.shape == (x.shape[0], x.shape[1] // group)
            if affine:
                bias = b.get_tensor(prefix + "biases")
                expected.add(prefix + "biases")
                assert (
                    bias.dtype.name
                    == scales.dtype.name
                    == {"BF16": "bfloat16", "F16": "float16", "F32": "float32"}[
                        b.metadata()["quanta.scale"]
                    ]
                )
            else:
                assert scales.dtype == np.uint8
                if group == 16:
                    gs = b.get_tensor(prefix + "global_scale").item()
                    expected.add(prefix + "global_scale")
            # Compare start, middle and end rows, including final partial strips.
            rows = (
                np.unique([0, len(x) // 2, len(x) - 1])
                if len(x) > 4096
                else slice(None)
            )
            raw = np.unpackbits(y[rows].view(np.uint8), bitorder="little").reshape(
                -1, bits
            )
            q = (raw @ (1 << np.arange(bits))).reshape(-1, group)
            s = scales[rows].astype(np.float32).reshape(-1, 1)
            if affine:
                z = q * s + bias[rows].astype(np.float32).reshape(-1, 1)
            else:
                if group == 16:
                    e, m = s // 8, s % 8
                    s = np.where(e == 0, m / 512, (1 + m / 8) * 2 ** (e - 7)) * gs
                else:
                    s = 2 ** (s - 127)
                z = (
                    s
                    * np.array([0, 0.5, 1, 1.5, 2, 3, 4, 6])[q % 8]
                    * np.where(q < 8, 1, -1)
                )
            v = x[rows].astype(np.float64).reshape(-1, group)
            assert np.isfinite(z).all()
            err += ((v - z) ** 2).sum()
            ref += (v**2).sum()
            total += 1
        assert expected == set(b.keys()) and total
        relative = np.sqrt(err / max(ref, 1e-30))
        print(recipe, total, "matrices, relative RMS error", round(relative, 6))
        assert relative < {4: 0.25, 6: 0.07, 8: 0.025}[bits]


for path in sys.argv[2:]:
    verify(sys.argv[1], path)
