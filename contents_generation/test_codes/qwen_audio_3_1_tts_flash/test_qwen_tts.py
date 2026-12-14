#!/usr/bin/env python3
"""Isolated experiment runner for Alibaba Cloud Model Studio (DashScope) Qwen-Audio-3.1-TTS-Flash."""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import threading
import time
import warnings
from typing import Any, Dict, List, Optional

import dashscope
from dashscope._config import VALID_REGIONS, workspace_ws_url, WS_INFERENCE_PATH
from dashscope.errors import DashScopeError
from dashscope.resources.audio.http_tts import _build_body, _path_for
from dotenv import load_dotenv
import httpx

from tts_text_sanitizer import sanitize_for_tts

EXPERIMENT_DIR = Path(__file__).resolve().parent
REPO_ROOT = EXPERIMENT_DIR.parents[2]
BACKEND_ENV_PATH = REPO_ROOT / "lefture_backend" / ".env"
RESULTS_DIR = EXPERIMENT_DIR / "results"

DEFAULT_MODEL = "qwen-audio-3.1-tts-flash"
DEFAULT_VOICE = "longanhuan_v3.1"
DEFAULT_REGION = "ap-southeast-1"
DEFAULT_TEXT = (
    "Hello! This is a speech synthesis test of Qwen-Audio-3.1-TTS-Flash "
    "running on Alibaba Cloud Model Studio."
)
# Official Model Studio token pricing for qwen-audio-3.1-tts-flash (USD per 1M tokens)
PRICING_USD_PER_1M = {
    "cn-beijing": {"input": 0.212, "output": 1.696},
    "default_intl": {"input": 0.23, "output": 1.87},
}


def _mask_secret(value: Optional[str]) -> str:
    if not value:
        return "<NOT SET>"
    stripped = value.strip()
    if len(stripped) <= 10:
        return f"<SET len={len(stripped)}>"
    return f"{stripped[:6]}...{stripped[-4:]} (len={len(stripped)})"


def _load_env() -> Path:
    """Load environment variables from lefture_backend/.env (and local .env if present)."""
    local_env = EXPERIMENT_DIR / ".env"
    if BACKEND_ENV_PATH.exists():
        load_dotenv(dotenv_path=BACKEND_ENV_PATH, override=False)
    if local_env.exists():
        load_dotenv(dotenv_path=local_env, override=True)
    return BACKEND_ENV_PATH


def _build_parameters(args: argparse.Namespace) -> Optional[Dict[str, Any]]:
    params: Dict[str, Any] = {}
    if args.language_hint:
        params["language_hints"] = [args.language_hint]
    if args.instruction:
        params["instruction"] = args.instruction
    if args.rate is not None:
        params["rate"] = args.rate
    if args.pitch is not None:
        params["pitch"] = args.pitch
    if args.volume is not None:
        params["volume"] = args.volume
    if args.enable_ssml:
        params["enable_ssml"] = True
        params["text_type"] = "SSML"
    return params or None


def _resolve_output_path(args: argparse.Namespace, timestamp: str) -> Path:
    if args.output:
        return Path(args.output).expanduser().resolve()
    RESULTS_DIR.mkdir(parents=True, exist_ok=True)
    safe_voice = args.voice.replace("/", "_")
    tag_part = f"_{args.tag}" if args.tag else ""
    return RESULTS_DIR / f"{timestamp}_{args.mode}{tag_part}_{safe_voice}.{args.format}"


def _probe_audio_duration_sec(audio_path: Path) -> Optional[float]:
    """Read audio duration in seconds using macOS afinfo when available."""
    afinfo_bin = shutil.which("afinfo")
    if not afinfo_bin or not audio_path.exists():
        return None
    try:
        proc = subprocess.run(
            [afinfo_bin, "-r", str(audio_path)],
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
    except Exception:
        return None
    if proc.returncode != 0:
        return None
    match = re.search(r"estimated duration:\s*([0-9]+(?:\.[0-9]+)?)\s*sec", proc.stdout)
    return round(float(match.group(1)), 3) if match else None


def _estimate_cost_usd(
    usage: Optional[Dict[str, Any]],
    region: str,
) -> Optional[Dict[str, Any]]:
    """Compute estimated USD cost from usage token fields using official Model Studio rates."""
    if not isinstance(usage, dict):
        return None
    in_tokens = usage.get("input_tokens")
    out_tokens = usage.get("output_tokens")
    if in_tokens is None or out_tokens is None:
        return None
    rates = (
        PRICING_USD_PER_1M["cn-beijing"]
        if region == "cn-beijing"
        else PRICING_USD_PER_1M["default_intl"]
    )
    input_cost = (float(in_tokens) / 1_000_000) * rates["input"]
    output_cost = (float(out_tokens) / 1_000_000) * rates["output"]
    return {
        "rate_per_1m_tokens_usd": rates,
        "input_tokens": int(in_tokens),
        "output_tokens": int(out_tokens),
        "input_cost_usd": round(input_cost, 8),
        "output_cost_usd": round(output_cost, 8),
        "total_cost_usd": round(input_cost + output_cost, 8),
    }


def _split_text_chunks(text: str, chunk_size: int) -> List[str]:
    """Split text into chunks of roughly chunk_size without breaking inline [tags]."""
    if chunk_size <= 0:
        return [text]
    tokens = re.findall(r"\[[^\]]+\]|.", text, flags=re.DOTALL)
    chunks: List[str] = []
    buf: List[str] = []
    buf_len = 0
    for tok in tokens:
        tok_len = len(tok)
        if buf and buf_len + tok_len > chunk_size:
            chunks.append("".join(buf))
            buf = [tok]
            buf_len = tok_len
        else:
            buf.append(tok)
            buf_len += tok_len
    if buf:
        chunks.append("".join(buf))
    return chunks


class _FfplayStreamPlayer:
    """Pipes streaming audio chunks into ffplay stdin for real-time playback."""

    def __init__(self, audio_format: str, sample_rate: int, enabled: bool) -> None:
        self._enabled = enabled
        self._proc: Optional[subprocess.Popen[bytes]] = None
        self._broken = False
        if not enabled:
            return
        ffplay_bin = shutil.which("ffplay")
        if not ffplay_bin:
            raise RuntimeError(
                "ffplay not found. Please install ffmpeg (e.g. `brew install ffmpeg`) "
                "or run without --play."
            )
        cmd = [ffplay_bin, "-nodisp", "-autoexit", "-loglevel", "error"]
        if audio_format == "pcm":
            cmd.extend(["-f", "s16le", "-ar", str(sample_rate), "-ac", "1"])
        else:
            cmd.extend(["-f", audio_format])
        cmd.extend(["-i", "pipe:0"])
        self._proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
        )

    def write(self, chunk: bytes) -> None:
        if not self._enabled or self._proc is None or self._proc.stdin is None or self._broken:
            return
        try:
            self._proc.stdin.write(chunk)
            self._proc.stdin.flush()
        except BrokenPipeError:
            self._broken = True

    def finish(self) -> None:
        if self._proc is None:
            return
        try:
            if self._proc.stdin and not self._proc.stdin.closed:
                self._proc.stdin.close()
        except BrokenPipeError:
            pass
        self._proc.wait(timeout=120)

    def abort(self) -> None:
        if self._proc is None:
            return
        try:
            if self._proc.stdin and not self._proc.stdin.closed:
                self._proc.stdin.close()
        except Exception:
            pass
        if self._proc.poll() is None:
            self._proc.terminate()
            try:
                self._proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self._proc.kill()


def _build_client(
    *,
    api_key: str,
    region: str,
    workspace: Optional[str],
    base_url: Optional[str],
) -> dashscope.Client:
    with warnings.catch_warnings():
        warnings.filterwarnings(
            "ignore",
            message="no workspace configured:.*",
            category=UserWarning,
        )
        return dashscope.Client(
            api_key=api_key,
            region=region,
            workspace=workspace or None,
            base_url=base_url or None,
        )


def _run_dry_run(
    *,
    env_path: Path,
    api_key: Optional[str],
    region: str,
    workspace: Optional[str],
    base_url: Optional[str],
    ws_url: Optional[str],
    args: argparse.Namespace,
    parameters: Optional[Dict[str, Any]],
    output_path: Path,
) -> int:
    dummy_key = api_key or "sk-dry-run-placeholder"
    client = _build_client(
        api_key=dummy_key,
        region=region,
        workspace=workspace,
        base_url=base_url,
    )
    try:
        http_path = _path_for(args.model)
        http_body = _build_body(
            args.text,
            model=args.model,
            voice=args.voice,
            format=args.format,
            sample_rate=args.sample_rate,
            language_type=args.language_type,
            parameters=parameters,
            extra_input=None,
        )
        with warnings.catch_warnings():
            warnings.filterwarnings(
                "ignore",
                message="no workspace configured:.*",
                category=UserWarning,
            )
            resolved_ws_url = ws_url or workspace_ws_url(
                client.config.workspace,
                WS_INFERENCE_PATH,
                region=client.config.region,
            )
        report = {
            "dry_run": True,
            "dashscope_sdk_version": dashscope.__version__,
            "env_file": str(env_path),
            "env_file_exists": env_path.exists(),
            "api_key_status": _mask_secret(api_key),
            "ffplay_available": bool(shutil.which("ffplay")),
            "play_enabled": args.play,
            "mode": args.mode,
            "region": client.config.region,
            "workspace": client.config.workspace,
            "resolved_http_url": f"{client.config.base_url.rstrip('/')}{http_path}",
            "resolved_ws_url": resolved_ws_url,
            "output_audio_path": str(output_path),
            "http_payload": http_body,
            "ws_parameters": {
                "voice": args.voice,
                "format": args.format,
                "sample_rate": args.sample_rate,
                **(parameters or {}),
            },
            "duplex_text_chunks": (
                _split_text_chunks(args.text, args.text_chunk_size)
                if args.mode == "ws-duplex"
                else None
            ),
            "text_chunk_interval_ms": (
                args.text_chunk_interval_ms if args.mode == "ws-duplex" else None
            ),
        }
        print(json.dumps(report, ensure_ascii=False, indent=2))
        if not api_key:
            print(
                "\n[WARN] DASHSCOPE_API_KEY is not set yet. "
                f"Add DASHSCOPE_API_KEY=... to {env_path} before running live.",
                file=sys.stderr,
            )
        return 0
    finally:
        client.close()


def _download_audio(url: str, output_path: Path, timeout: float = 60.0) -> int:
    with httpx.Client(timeout=timeout, follow_redirects=True) as http:
        resp = http.get(url)
        resp.raise_for_status()
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_bytes(resp.content)
        return len(resp.content)


def _run_http_oneshot(
    client: dashscope.Client,
    args: argparse.Namespace,
    parameters: Optional[Dict[str, Any]],
    output_path: Path,
) -> Dict[str, Any]:
    t0 = time.perf_counter()
    res = client.audio.tts.http.synthesize(
        args.text,
        model=args.model,
        voice=args.voice,
        format=args.format,
        sample_rate=args.sample_rate,
        language_type=args.language_type,
        parameters=parameters,
    )
    api_elapsed_ms = (time.perf_counter() - t0) * 1000
    if not res.audio_url:
        raise RuntimeError(f"No audio_url returned in response: {res.model_dump()}")

    t_dl = time.perf_counter()
    audio_bytes = _download_audio(res.audio_url, output_path)
    dl_elapsed_ms = (time.perf_counter() - t_dl) * 1000

    return {
        "request_id": res.request_id,
        "audio_id": res.audio_id,
        "expires_at": res.expires_at,
        "api_latency_ms": round(api_elapsed_ms, 2),
        "api_latency_sec": round(api_elapsed_ms / 1000, 3),
        "download_latency_ms": round(dl_elapsed_ms, 2),
        "download_latency_sec": round(dl_elapsed_ms / 1000, 3),
        "total_latency_ms": round(api_elapsed_ms + dl_elapsed_ms, 2),
        "total_latency_sec": round((api_elapsed_ms + dl_elapsed_ms) / 1000, 3),
        "ttfb_ms": None,
        "ttfb_sec": None,
        "audio_bytes": audio_bytes,
        "usage": res.usage,
    }


def _run_http_stream(
    client: dashscope.Client,
    args: argparse.Namespace,
    parameters: Optional[Dict[str, Any]],
    output_path: Path,
) -> Dict[str, Any]:
    t0 = time.perf_counter()
    ttfb_ms: Optional[float] = None
    chunks: List[bytes] = []
    chunk_timeline: List[Dict[str, Any]] = []
    final_usage: Optional[Dict[str, Any]] = None
    final_audio_url: Optional[str] = None
    request_id = ""
    chunk_count = 0

    player = _FfplayStreamPlayer(args.format, args.sample_rate, enabled=args.play)
    stream = client.audio.tts.http.stream(
        args.text,
        model=args.model,
        voice=args.voice,
        format=args.format,
        sample_rate=args.sample_rate,
        language_type=args.language_type,
        parameters=parameters,
    )
    try:
        for chunk in stream:
            if chunk.request_id:
                request_id = chunk.request_id
            if chunk.audio:
                elapsed_ms = (time.perf_counter() - t0) * 1000
                if ttfb_ms is None:
                    ttfb_ms = elapsed_ms
                chunks.append(chunk.audio)
                chunk_count += 1
                chunk_timeline.append(
                    {
                        "chunk": chunk_count,
                        "elapsed_ms": round(elapsed_ms, 2),
                        "bytes": len(chunk.audio),
                    }
                )
                player.write(chunk.audio)
            if chunk.usage:
                final_usage = chunk.usage
            if chunk.audio_url:
                final_audio_url = chunk.audio_url
    except BaseException:
        player.abort()
        raise
    finally:
        stream.close()

    total_ms = (time.perf_counter() - t0) * 1000
    audio_data = b"".join(chunks)
    if audio_data:
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_bytes(audio_data)
    elif final_audio_url:
        _download_audio(final_audio_url, output_path)
        audio_data = output_path.read_bytes()

    player.finish()

    return {
        "request_id": request_id,
        "chunk_count": chunk_count,
        "total_latency_ms": round(total_ms, 2),
        "total_latency_sec": round(total_ms / 1000, 3),
        "ttfb_ms": round(ttfb_ms, 2) if ttfb_ms is not None else None,
        "ttfb_sec": round(ttfb_ms / 1000, 3) if ttfb_ms is not None else None,
        "audio_bytes": len(audio_data),
        "usage": final_usage,
        "audio_chunk_timeline": chunk_timeline,
    }


def _run_websocket(
    client: dashscope.Client,
    args: argparse.Namespace,
    parameters: Optional[Dict[str, Any]],
    output_path: Path,
    ws_url: Optional[str],
    *,
    duplex: bool,
) -> Dict[str, Any]:
    chunks: List[bytes] = []
    chunk_timeline: List[Dict[str, Any]] = []
    text_send_timeline: List[Dict[str, Any]] = []
    chunk_count = 0
    ws_params = dict(parameters or {})
    language_hints = ws_params.pop("language_hints", None)
    volume = ws_params.pop("volume", None)
    rate = ws_params.pop("rate", None)
    pitch = ws_params.pop("pitch", None)
    enable_ssml = ws_params.pop("enable_ssml", None)

    player = _FfplayStreamPlayer(args.format, args.sample_rate, enabled=args.play)
    sender_error: List[BaseException] = []
    text_input_done_ms: Optional[float] = None
    ttfb_wall_ms: Optional[float] = None

    with warnings.catch_warnings():
        warnings.filterwarnings(
            "ignore",
            message="no workspace configured:.*",
            category=UserWarning,
        )
        session = client.audio.tts.connect(
            model=args.model,
            voice=args.voice,
            format=args.format,
            sample_rate=args.sample_rate,
            volume=volume,
            rate=rate,
            pitch=pitch,
            language_hints=language_hints,
            enable_ssml=enable_ssml,
            parameters=ws_params or None,
            ws_url=ws_url,
        )

    t_connect0 = time.perf_counter()
    try:
        with session:
            t0 = time.perf_counter()
            connect_handshake_ms = (t0 - t_connect0) * 1000

            if duplex:
                text_chunks = _split_text_chunks(args.text, args.text_chunk_size)
                interval_sec = max(0.0, args.text_chunk_interval_ms / 1000.0)

                def _sender() -> None:
                    nonlocal text_input_done_ms
                    try:
                        for idx, text_chunk in enumerate(text_chunks, start=1):
                            if idx > 1 and interval_sec > 0:
                                time.sleep(interval_sec)
                            send_elapsed_ms = (time.perf_counter() - t0) * 1000
                            session.send_text(text_chunk)
                            text_send_timeline.append(
                                {
                                    "chunk": idx,
                                    "elapsed_ms": round(send_elapsed_ms, 2),
                                    "chars": len(text_chunk),
                                    "text": text_chunk,
                                }
                            )
                        session.stop()
                        text_input_done_ms = round(
                            (time.perf_counter() - t0) * 1000, 2
                        )
                    except BaseException as exc:
                        sender_error.append(exc)
                        session.close()

                sender_thread = threading.Thread(target=_sender, daemon=True)
                sender_thread.start()
            else:
                session.send_text(args.text)
                text_send_timeline.append(
                    {
                        "chunk": 1,
                        "elapsed_ms": 0.0,
                        "chars": len(args.text),
                        "text": args.text,
                    }
                )
                session.stop()
                text_input_done_ms = round((time.perf_counter() - t0) * 1000, 2)
                sender_thread = None

            for audio_bytes in session.audio_chunks():
                elapsed_ms = (time.perf_counter() - t0) * 1000
                if ttfb_wall_ms is None:
                    ttfb_wall_ms = elapsed_ms
                chunks.append(audio_bytes)
                chunk_count += 1
                chunk_timeline.append(
                    {
                        "chunk": chunk_count,
                        "elapsed_ms": round(elapsed_ms, 2),
                        "bytes": len(audio_bytes),
                    }
                )
                player.write(audio_bytes)

            if sender_thread is not None:
                sender_thread.join(timeout=10.0)
            if sender_error:
                raise sender_error[0]

            first_package_delay = session.first_package_delay
            usage = session.usage
            last_response = session.last_response
    except BaseException:
        player.abort()
        raise

    total_ms = (time.perf_counter() - t0) * 1000
    audio_data = b"".join(chunks)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_bytes(audio_data)

    player.finish()

    ttfb_ms = (
        first_package_delay if first_package_delay is not None else ttfb_wall_ms
    )
    request_id = ""
    if isinstance(last_response, dict):
        header = last_response.get("header")
        if isinstance(header, dict):
            request_id = header.get("task_id", "")

    return {
        "request_id": request_id,
        "streaming_direction": "duplex_in_and_out" if duplex else "output_only",
        "ws_handshake_ms": round(connect_handshake_ms, 2),
        "text_chunk_count": len(text_send_timeline),
        "text_input_done_ms": text_input_done_ms,
        "chunk_count": chunk_count,
        "total_latency_ms": round(total_ms, 2),
        "total_latency_sec": round(total_ms / 1000, 3),
        "ttfb_ms": round(ttfb_ms, 2) if ttfb_ms is not None else None,
        "ttfb_sec": round(ttfb_ms / 1000, 3) if ttfb_ms is not None else None,
        "audio_bytes": len(audio_data),
        "usage": usage,
        "text_send_timeline": text_send_timeline,
        "audio_chunk_timeline": chunk_timeline,
    }


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Test Alibaba Cloud Model Studio (DashScope) qwen-audio-3.1-tts-flash.",
    )
    parser.add_argument(
        "--text",
        default=DEFAULT_TEXT,
        help="Text to synthesize.",
    )
    parser.add_argument(
        "--text-file",
        type=Path,
        help="Optional UTF-8 file whose contents override --text.",
    )
    parser.add_argument(
        "--model",
        default=DEFAULT_MODEL,
        help=f"Model ID (default: {DEFAULT_MODEL}).",
    )
    parser.add_argument(
        "--voice",
        default=DEFAULT_VOICE,
        help=f"Voice ID (default: {DEFAULT_VOICE}).",
    )
    parser.add_argument(
        "--mode",
        choices=("http", "http-stream", "ws", "ws-duplex"),
        default="http",
        help=(
            "Transport mode: http (one-shot), http-stream (SSE), "
            "ws (WebSocket output streaming), or ws-duplex (WebSocket bidirectional streaming)."
        ),
    )
    parser.add_argument(
        "--play",
        action="store_true",
        help="Stream incoming audio chunks to ffplay in real time (requires ffmpeg/ffplay).",
    )
    parser.add_argument(
        "--text-chunk-size",
        type=int,
        default=12,
        help="Characters per input chunk in ws-duplex mode (default: 12).",
    )
    parser.add_argument(
        "--text-chunk-interval-ms",
        type=float,
        default=80.0,
        help="Delay between input text chunks in ws-duplex mode in ms (default: 80).",
    )
    parser.add_argument(
        "--format",
        choices=("mp3", "wav", "pcm", "opus"),
        default="mp3",
        help="Output audio format (default: mp3).",
    )
    parser.add_argument(
        "--sample-rate",
        type=int,
        default=24000,
        help="Sample rate in Hz (default: 24000).",
    )
    parser.add_argument(
        "--language-hint",
        help="Optional ISO language code hint (e.g. ja, en, zh).",
    )
    parser.add_argument(
        "--language-type",
        help="Optional language_type field for HTTP TTS input.",
    )
    parser.add_argument(
        "--instruction",
        help="Optional natural-language style/dialect instruction.",
    )
    parser.add_argument("--rate", type=float, help="Speaking rate multiplier.")
    parser.add_argument("--pitch", type=float, help="Pitch multiplier.")
    parser.add_argument("--volume", type=int, help="Volume (0-100).")
    parser.add_argument(
        "--enable-ssml",
        action="store_true",
        help="Treat input text as SSML.",
    )
    parser.add_argument(
        "--region",
        choices=VALID_REGIONS,
        help=(
            f"DashScope region (overrides DASHSCOPE_REGION; default: {DEFAULT_REGION})."
        ),
    )
    parser.add_argument(
        "--workspace",
        help="Optional Model Studio workspace ID (overrides DASHSCOPE_WORKSPACE).",
    )
    parser.add_argument(
        "--base-url",
        help="Optional explicit HTTP base URL (overrides DASHSCOPE_BASE_URL).",
    )
    parser.add_argument(
        "--ws-url",
        help="Optional explicit WebSocket URL (overrides DASHSCOPE_WEBSOCKET_BASE_URL).",
    )
    parser.add_argument(
        "--output",
        help="Output audio file path (defaults to results/<timestamp>_<mode>_<voice>.<format>).",
    )
    parser.add_argument(
        "--tag",
        help="Optional label included in auto-generated audio and report filenames.",
    )
    parser.add_argument(
        "--sanitize",
        action="store_true",
        help="Strip non-spoken Markdown/citation markup via sanitize_for_tts before synthesis.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Validate configuration and print resolved endpoint/payload without calling API.",
    )
    return parser.parse_args()


def main() -> int:
    args = _parse_args()
    if args.text_file:
        args.text = args.text_file.read_text(encoding="utf-8").strip()
    if args.sanitize:
        args.text = sanitize_for_tts(args.text)
    if not args.text:
        print("Error: input text is empty.", file=sys.stderr)
        return 2

    env_path = _load_env()
    api_key = os.getenv("DASHSCOPE_API_KEY", "").strip() or None
    region = args.region or os.getenv("DASHSCOPE_REGION", "").strip() or DEFAULT_REGION
    workspace = args.workspace or os.getenv("DASHSCOPE_WORKSPACE", "").strip() or None
    base_url = args.base_url or os.getenv("DASHSCOPE_BASE_URL", "").strip() or None
    ws_url = args.ws_url or os.getenv("DASHSCOPE_WEBSOCKET_BASE_URL", "").strip() or None

    timestamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    output_path = _resolve_output_path(args, timestamp)
    parameters = _build_parameters(args)

    if args.dry_run:
        return _run_dry_run(
            env_path=env_path,
            api_key=api_key,
            region=region,
            workspace=workspace,
            base_url=base_url,
            ws_url=ws_url,
            args=args,
            parameters=parameters,
            output_path=output_path,
        )

    if not api_key:
        print(
            "Error: DASHSCOPE_API_KEY is not set.\n"
            f"Please add `DASHSCOPE_API_KEY=your-key` to {env_path} and try again.",
            file=sys.stderr,
        )
        return 1

    client = _build_client(
        api_key=api_key,
        region=region,
        workspace=workspace,
        base_url=base_url,
    )
    try:
        if args.mode == "http":
            metrics = _run_http_oneshot(client, args, parameters, output_path)
            if args.play:
                player_bin = shutil.which("ffplay") or shutil.which("afplay")
                if player_bin:
                    cmd = (
                        [player_bin, "-nodisp", "-autoexit", "-loglevel", "error", str(output_path)]
                        if Path(player_bin).name == "ffplay"
                        else [player_bin, str(output_path)]
                    )
                    subprocess.run(cmd, check=False)
        elif args.mode == "http-stream":
            metrics = _run_http_stream(client, args, parameters, output_path)
        elif args.mode == "ws":
            metrics = _run_websocket(
                client, args, parameters, output_path, ws_url, duplex=False
            )
        else:
            metrics = _run_websocket(
                client, args, parameters, output_path, ws_url, duplex=True
            )

        duration_sec = _probe_audio_duration_sec(output_path)
        total_sec = metrics.get("total_latency_sec")
        if total_sec is None and metrics.get("total_latency_ms") is not None:
            total_sec = round(metrics["total_latency_ms"] / 1000, 3)
        rtf = (
            round(total_sec / duration_sec, 3)
            if duration_sec and duration_sec > 0 and total_sec is not None
            else None
        )
        cost_estimate = _estimate_cost_usd(metrics.get("usage"), client.config.region)

        summary = {
            "timestamp_utc": timestamp,
            "tag": args.tag,
            "model": args.model,
            "voice": args.voice,
            "mode": args.mode,
            "region": client.config.region,
            "workspace": client.config.workspace,
            "format": args.format,
            "sample_rate": args.sample_rate,
            "instruction": args.instruction,
            "language_hint": args.language_hint,
            "text_chars": len(args.text),
            "input_text": args.text,
            "output_audio_path": str(output_path.relative_to(EXPERIMENT_DIR))
            if output_path.is_relative_to(EXPERIMENT_DIR)
            else str(output_path),
            "audio_duration_sec": duration_sec,
            "rtf": rtf,
            "estimated_cost": cost_estimate,
            **metrics,
        }
        RESULTS_DIR.mkdir(parents=True, exist_ok=True)
        tag_part = f"_{args.tag}" if args.tag else ""
        report_path = RESULTS_DIR / f"{timestamp}_{args.mode}{tag_part}_run.json"
        report_path.write_text(
            json.dumps(summary, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(json.dumps(summary, ensure_ascii=False, indent=2))
        print(f"\nSaved run report to: {report_path}")
        return 0
    except DashScopeError as error:
        print(
            f"DashScope API error ({type(error).__name__}): {error}",
            file=sys.stderr,
        )
        return 1
    finally:
        client.close()


if __name__ == "__main__":
    raise SystemExit(main())
