"""Limit the lifetime of Gradus JIT scratch allocations without splitting a quantization group."""

import json
import math
import shutil
import subprocess


def directory(folder):
    entries = {}
    for file in sorted(folder.glob("model*.safetensors")):
        with file.open("rb") as f:
            n = int.from_bytes(f.read(8), "little")
            if not 1 < n <= 100_000_000:
                raise ValueError(f"Invalid header in {file}")
            table = json.loads(f.read(n))
        table.pop("__metadata__", None)
        previous = 0
        for name, desc in sorted(
            table.items(), key=lambda item: item[1]["data_offsets"]
        ):
            begin, end = desc["data_offsets"]
            if name in entries or begin != previous or end < begin:
                raise ValueError(f"Invalid or duplicate tensor {name}")
            previous = end
            count = math.prod(desc["shape"])
            chunks = (
                max(1, (count + 1048575) // 1048576) if len(desc["shape"]) >= 2 else 0
            )
            entries[name] = (file, n + 8 + begin, end - begin, desc, chunks)
        if previous + n + 8 != file.stat().st_size:
            raise ValueError(f"Incomplete weights in {file}")
    index = folder / "model.safetensors.index.json"
    if index.exists():
        expected = json.loads(index.read_text())["weight_map"]
        if expected != {name: item[0].name for name, item in entries.items()}:
            raise ValueError("Weight index does not match checkpoint shards")
    return entries


def groups(entries, limit):
    part = {}
    cost = 0
    for name, entry in entries.items():
        chunks = entry[-1]
        if chunks > limit:
            raise ValueError(
                f"{name} needs {chunks} strips. Increase --chunk-budget for this matrix."
            )
        if cost + chunks > limit:
            yield part
            part = {}
            cost = 0
        part[name] = entry
        cost += chunks
    if part:
        yield part


def stage(part, dest):
    table = {}
    pos = 0
    for name, (_, _, length, desc, _) in part.items():
        table[name] = dict(desc, data_offsets=[pos, pos + length])
        pos += length
    raw = json.dumps(table, separators=(",", ":"), ensure_ascii=False).encode()
    raw += b" " * (-len(raw) % 8)
    with dest.open("xb") as out:
        out.write(len(raw).to_bytes(8, "little"))
        out.write(raw)
        for file, offset, length, _, _ in part.values():
            with file.open("rb") as src:
                src.seek(offset)
                while length:
                    data = src.read(min(length, 4 << 20))
                    if not data:
                        raise ValueError("Truncated tensor")
                    out.write(data)
                    length -= len(data)


def run_batch(command, sources, formats, output, limit, tmp):
    """Return false when one ordinary driver call fits the budget."""
    if limit == 0:
        return False
    tables = [directory(folder) for folder, _ in sources]
    total = sum(entry[-1] for table in tables for entry in table.values())
    if total * len(formats) <= limit:
        return False
    receipts = []
    for i, table in enumerate(tables):
        folder = sources[i][0]
        parts = list(groups(table, limit))
        for fmt in formats:
            dest = output / f"{i}-{fmt}"
            shards = []
            elapsed = 0
            for number, part in enumerate(parts):
                print(
                    f"Model {i} {fmt} · Faber pass {number + 1}/{len(parts)}",
                    flush=True,
                )
                work = tmp / f"pass-{i}-{fmt}-{number}"
                inputs = work / "input"
                inputs.mkdir(parents=True)
                stage(part, inputs / "model.safetensors")
                if number == 0:
                    for f in folder.iterdir():
                        if not f.name.startswith("model"):
                            shutil.copyfile(f, inputs / f.name)
                cmd = command.copy()
                cmd[cmd.index("--output") + 1] = str(work)
                subprocess.run(
                    cmd + ["--model", str(inputs), "--format", fmt], check=True
                )
                elapsed += int(
                    (work / "conversions.tsv").read_text().strip().split("\t")[-1]
                )
                result = work / f"0-{fmt}"
                if number == 0:
                    dest.mkdir()
                    for f in result.iterdir():
                        if not f.name.startswith("model"):
                            shutil.copyfile(f, dest / f.name)
                for file in sorted(result.glob("model*.safetensors")):
                    shards.append(file)
                (inputs / "model.safetensors").unlink()
            if not shards:
                raise ValueError("No output weights")
            mapping = {}
            size = 0
            for j, file in enumerate(shards, 1):
                name = (
                    "model.safetensors"
                    if len(shards) == 1
                    else f"model-{j:05d}-of-{len(shards):05d}.safetensors"
                )
                with file.open("rb") as f:
                    n = int.from_bytes(f.read(8), "little")
                    keys = json.loads(f.read(n))
                keys.pop("__metadata__", None)
                if mapping.keys() & keys.keys():
                    raise ValueError("Duplicate output tensor")
                mapping.update(dict.fromkeys(keys, name))
                size += file.stat().st_size - 8 - n
                shutil.move(str(file), dest / name)
            if len(shards) > 1:
                index = {"metadata": {"total_size": size}, "weight_map": mapping}
                (dest / "model.safetensors.index.json").write_text(
                    json.dumps(index, indent=2) + "\n"
                )
            receipts.append(f"{i}\t{fmt}\t{elapsed}\n")
    (output / "conversions.tsv").write_text("".join(receipts))
    return True
