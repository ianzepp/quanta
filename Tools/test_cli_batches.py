"""Check that sharing one driver across multiple passes preserves complete tensors."""

import json
from pathlib import Path
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def fixture(folder, count):
    folder.mkdir()
    entries = {}
    body = bytearray()
    for i in range(count):
        start = len(body)
        body.extend(struct.pack("<128f", *(j * 0.01 - i for j in range(128))) * 8)
        entries[f"layer.{i}.weight"] = {
            "dtype": "F32",
            "shape": [8, 128],
            "data_offsets": [start, len(body)],
        }
    raw = json.dumps(entries).encode()
    raw += b" " * (-len(raw) % 8)
    (folder / "model.safetensors").write_bytes(struct.pack("<Q", len(raw)) + raw + body)


def tensors(folder):
    result, files = {}, {}
    for path in folder.glob("model*.safetensors"):
        with path.open("rb") as f:
            header = json.loads(f.read(int.from_bytes(f.read(8), "little")))
            payload = f.read()
        header.pop("__metadata__", None)
        for name, desc in header.items():
            start, end = desc["data_offsets"]
            assert name not in result and 0 <= start <= end <= len(payload)
            result[name] = (desc["dtype"], desc["shape"], payload[start:end])
            files[name] = path.name
    if len(set(files.values())) > 1:
        index = json.loads((folder / "model.safetensors.index.json").read_text())
        assert index["weight_map"] == files
    assert result
    return result


def check(root):
    # A split and a single-pass source in the same session exercise ordinal remapping.
    for i, count in enumerate([3, 1]):
        fixture(root / f"source {i}", count)
    for limit in [0, 2]:
        dest = root / str(limit)
        command = [
            ROOT / "quanta",
            "quantize",
            "--device",
            "cpu",
            "--threads",
            "2",
            "--model",
            root / "source 0",
            "--model",
            root / "source 1",
            "--format",
            "affine-6bit",
            "--format",
            "nvfp4",
            "--chunk-budget",
            str(limit),
            "--output",
            dest,
        ]
        result = subprocess.run(command, capture_output=True, text=True, timeout=75)
        if result.returncode:
            raise RuntimeError(result.stderr[-1800:] + result.stdout[-500:])
        total = 6 if limit else 4
        assert result.stdout.count("Completed ") == 1
        assert f"Completed {total} conversions" in result.stdout
        jobs = json.loads((dest / "batch.json").read_text())
        timing = json.loads((dest / "timing.json").read_text())
        assert len(jobs) == 4 and timing["wallSeconds"] >= timing["gradusSeconds"] > 0
        assert (
            abs(sum(job["conversionSeconds"] for job in jobs) - timing["gradusSeconds"])
            < 1e-6
        )
    for i, count in enumerate([3, 1]):
        for fmt in ["affine-6bit", "nvfp4"]:
            name = f"{i}-{fmt}"
            a = tensors(root / "0" / name)
            b = tensors(root / "2" / name)
            assert a == b and len(a) == count * 3
    print(
        "One session per invocation. All four pairs match with and without splitting."
    )


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as d:
        check(Path(d))
