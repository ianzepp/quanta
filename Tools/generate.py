"""Specialize the quantization launch sites and emit their Metal libraries."""

from pathlib import Path
import os
import re
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
faber = os.environ.get("FABER_BIN", "faber-danger-zone")
printer = os.environ.get("METAL_EMITTER", "faber-emit-metal")
home = Path(sys.argv[1]).resolve()


def run(*args):
    return subprocess.check_output(args, timeout=45, text=True)


def emit(name, source, affine):
    with tempfile.TemporaryDirectory() as tmp:
        entry = Path(tmp) / "main.fab"
        entry.write_text(source)
        run(faber, "check", entry, "--library-home", home)
        ir = run(
            faber,
            "emit",
            "-t",
            "kir",
            "--kir-target",
            "metal",
            "--library-home",
            home,
            entry,
        )
        kir = entry.with_suffix(".kir")
        kir.write_text(ir)
        metal = run(printer, "emit", kir)
    # Classify by buffer signatures so compiler-internal kernel IDs can change.
    functions = re.findall(r"kernel void (\w+)\((.*?)\)\s*\{", metal, re.S)
    roles = set()
    for ident, args in functions:
        nbuf = args.count("[[buffer") - 2  # stage parameters and fault record
        role = {2 + affine: "parameters", 3 + affine: "packWeights"}[nbuf]
        roles.add(role)
        metal = metal.replace("kernel void " + ident + "(", "kernel void " + role + "(")
    assert len(functions) == 2 and len(roles) == 2 and "kir_fault" in metal
    (root / "Generated" / (name + ".metal")).write_text(metal)
    print(name, flush=True)


affine = (root / "Kernels/affine.fab").read_text()
for bits in [4, 6, 8]:
    for group in [32, 64, 128]:
        src = affine.replace("4096, 4]", f"4096, {256 // group}]").replace(
            "4096, 32]", f"4096, {bits * 8}]"
        )
        src = src.replace(", 4, 64", f", {bits}, {group}")
        for mode, suffix in [(1, ""), (2, "-f16"), (0, "-f32")]:
            emit(
                f"affine-{bits}-{group}{suffix}",
                src.replace(f", {group}, 1)", f", {group}, {mode})"),
                True,
            )
for fmt in ["mxfp4", "nvfp4"]:
    emit(fmt, (root / f"Kernels/{fmt}.fab").read_text(), False)
