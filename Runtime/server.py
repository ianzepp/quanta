"""Run the local, single-client inference service for one Quanta benchmark."""

import gc
import json
import os
import secrets
import sys
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

os.environ.update(
    HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", TOKENIZERS_PARALLELISM="false"
)

from transformers import AutoTokenizer


def valid_recipe(metadata, spec):
    if "quanta.recipe" in metadata:
        return metadata["quanta.recipe"] == spec["key"]
    return metadata.get(
        "quantized_by"
    ) == "gradus:quantize-safetensors" and metadata.get(
        "quantization_target"
    ) == spec.get("format")


def inputs(spec, prompt, chat, steps):
    folder = Path(spec["folder"])
    config = json.loads((folder / "config.json").read_text())
    tokenizer = AutoTokenizer.from_pretrained(
        str(folder), local_files_only=True, trust_remote_code=False
    )
    if chat:
        if not tokenizer.chat_template:
            raise ValueError(
                "Tokenizer has no chat template. Disable Chat template and retry."
            )
        ids = tokenizer.apply_chat_template(
            [{"role": "user", "content": prompt}],
            tokenize=True,
            add_generation_prompt=True,
            return_dict=False,
        )
    else:
        ids = tokenizer.encode(prompt)
    limit = config.get("max_position_embeddings") or 32768
    if not ids or len(ids) + steps > limit or max(ids) >= config["vocab_size"]:
        raise ValueError(
            f"Invalid tokens or context length ({len(ids)} + {steps}, limit {limit})."
        )
    return config, tokenizer, ids


class InferenceServer(HTTPServer):
    session = None
    current = None

    def dispatch(self, path, request):
        i = request["id"]
        if type(i) is not int or not 0 <= i < len(self.jobs):
            raise ValueError("Unknown job.")
        if path == "/load":
            self.session = self.current = None
            gc.collect()
            self.backend.clear()
            self.session = self.backend.Session(
                Path(self.jobs[i].get("weights", self.root / f"{i}.safetensors")),
                self.jobs[i],
                request["prompt"],
                request["chat"],
                request["steps"],
            )
            self.current = i
            return {"loaded": i}
        if path != "/trial" or self.current != i:
            raise ValueError("Load the requested checkpoint first.")
        return self.session.measure(self.session.steps)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        if not secrets.compare_digest(
            self.headers.get("Authorization", ""), self.server.auth
        ):
            self.send_error(403)
            return
        try:
            size = int(self.headers["Content-Length"])
            if not 0 < size <= 1048576:
                raise ValueError("Request exceeds one MiB.")
            value = self.server.dispatch(self.path, json.loads(self.rfile.read(size)))
            data = json.dumps(value, allow_nan=False).encode()
            status = 200
        except Exception as e:
            data = json.dumps({"error": str(e)[:600]}).encode()
            status = 422
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def serve(root, name):
    # Isolated Python mode omits the script directory. Only import bundled adapters.
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    if name == "mlx":
        import mlx_backend as backend
    else:
        import torch_backend as backend
    backend.setup(name)
    with InferenceServer(("127.0.0.1", 0), Handler) as server:
        server.backend = backend
        server.root = root
        server.jobs = json.loads((root / "jobs.json").read_text())
        server.auth = "Bearer " + secrets.token_urlsafe(32)
        tmp = root / "starting"
        tmp.write_text(json.dumps(dict(port=server.server_port, auth=server.auth)))
        tmp.replace(root / "ready.json")

        # stdin is a private lifetime pipe. EOF also handles an unexpected app exit.
        def watch():
            sys.stdin.buffer.read()
            os._exit(0)

        threading.Thread(target=watch, daemon=True).start()
        server.serve_forever()


if __name__ == "__main__":
    sys.modules["quanta_server"] = sys.modules[__name__]
    serve(Path(sys.argv[1]), sys.argv[2] if len(sys.argv) > 2 else "mlx")
