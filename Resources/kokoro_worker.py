#!/usr/bin/env python3
import argparse
import contextlib
import io
import json
import os
import sys
from pathlib import Path

from kokoro_runtime import validate_runtime_versions, apply_runtime_compatibility


def synthesize(model, request: dict, default_voice: str, default_lang_code: str) -> None:
    from kokoro_captions import generate_captioned_audio

    text = request["text"].strip()
    if not text:
        raise ValueError("Empty text")
    log_buffer = io.StringIO()
    with contextlib.redirect_stdout(log_buffer), contextlib.redirect_stderr(log_buffer):
        generate_captioned_audio(
            model, text, request["output_file"],
            request.get("voice") or default_voice,
            request.get("lang_code") or default_lang_code,
            float(request.get("speed") or 1.0),
        )


def warm(model, default_voice: str, default_lang_code: str) -> None:
    # The model alone leaves the English pipeline, voice and first MLX
    # evaluation on the critical path of the first Play. Prime these once,
    # entirely in memory. Subsequent keepalives only check the pipe.
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        import numpy as np
        import soundfile  # Load the WAV backend before the first real request.

        pipeline = model._get_pipeline(default_lang_code)
        for result in pipeline("Ready.", voice=default_voice, speed=1.0):
            if np.asarray(result.audio).size:
                return
        raise RuntimeError("Kokoro did not generate audio during warmup.")


def main() -> int:
    # Only setup downloads assets. Never wait for a network check on launch.
    os.environ["HF_HUB_OFFLINE"] = "1"
    validate_runtime_versions()
    apply_runtime_compatibility()
    from huggingface_hub import snapshot_download
    from mlx_audio.tts.utils import load_model

    parser = argparse.ArgumentParser(description="Persistent Kokoro worker for Gallaxy TTS.")
    parser.add_argument("--model", default="mlx-community/Kokoro-82M-bf16")
    parser.add_argument("--model-revision", required=True)
    parser.add_argument("--voice", default="af_bella")
    parser.add_argument("--lang-code", default="a")
    args = parser.parse_args()

    log_buffer = io.StringIO()
    with contextlib.redirect_stdout(log_buffer), contextlib.redirect_stderr(log_buffer):
        model_path = Path(
            snapshot_download(
                repo_id=args.model,
                revision=args.model_revision,
                local_files_only=True,
            )
        )
        model = load_model(model_path)

    print(
        json.dumps(
            {
                "ready": True,
                "model": args.model,
                "revision": args.model_revision,
                "voice": args.voice,
            }
        ),
        flush=True,
    )

    primed = False
    for line in sys.stdin:
        try:
            request = json.loads(line)
            request_id = request["id"]
            if request.get("kind") == "warm":
                if not primed:
                    warm(model, args.voice, args.lang_code)
            else:
                synthesize(model, request, args.voice, args.lang_code)
            primed = True
            response = {"id": request_id, "ok": True}
        except Exception as exc:
            response = {
                "id": locals().get("request", {}).get("id"),
                "ok": False,
                "error": str(exc),
            }

        print(json.dumps(response), flush=True)

    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(json.dumps({"ready": False, "error": str(exc)}), flush=True)
        raise SystemExit(1)
