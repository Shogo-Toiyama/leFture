#!/usr/bin/env python3
"""Benchmark WebSocket TTS overhead: single vs 10-split vs sentence-duplex vs no-instruction."""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import sys
import time
import warnings
from typing import Any, Dict, List, Optional

from test_qwen_tts import (
    DEFAULT_MODEL,
    DEFAULT_REGION,
    DEFAULT_VOICE,
    _build_client,
    _estimate_cost_usd,
    _load_env,
    _probe_audio_duration_sec,
    _run_websocket,
    RESULTS_DIR,
)

SENTENCES = [
    "おっ、そこめちゃくちゃいい疑問だね！",
    "[excited] デッドロックとライブロックの違い、最初はちょっと混乱しやすいんだよね。",
    "でもイメージで掴むと、一発でスッキリ理解できるよ。",
    "まずデッドロックは、二人が狭い廊下で真正面から鉢合わせした状態なんだ。",
    "お互いに「相手がどくまで絶対動かないぞ」って固まっちゃってるイメージだね。",
    "この状態だと、二人とも完全にフリーズして一歩も進めないよね。",
    "[laughing] それに対してライブロックは、お互い「あ、すみません！」って同時に右に避けちゃうんだ。",
    "しかも次の瞬間、また同時に左に避けてしまって、一生すれ違えない状態なんだよ。",
    "つまり、CPUは必死に動いているのに、肝心の仕事がまったく進まないのがポイントだよ。",
    "この廊下のイメージが掴めたら、講義のコードも一気に読めるようになるからね！",
]

CHAT_INSTRUCTION = (
    "Speak like an electric, warm, and passionate friend and teaching assistant "
    "sitting right beside a university student—approachable, encouraging, and "
    "genuinely excited to make concepts click, with lively intonation and natural "
    "conversational pacing."
)


def _make_args(
    *,
    text: str,
    voice: str,
    instruction: Optional[str],
    language_hint: str,
    play: bool = False,
) -> argparse.Namespace:
    return argparse.Namespace(
        text=text,
        model=DEFAULT_MODEL,
        voice=voice,
        format="mp3",
        sample_rate=24000,
        language_type=None,
        language_hint=language_hint,
        instruction=instruction,
        play=play,
        text_chunk_size=0,
        text_chunk_interval_ms=120.0,
    )


def _run_duplex_sentences(
    client,
    sentences: List[str],
    *,
    voice: str,
    instruction: str,
    language_hint: str,
    output_path: Path,
    interval_ms: float = 120.0,
) -> Dict[str, Any]:
    """Run ws-duplex sending one sentence per continue-task frame."""
    import threading

    chunks: List[bytes] = []
    chunk_timeline: List[Dict[str, Any]] = []
    text_send_timeline: List[Dict[str, Any]] = []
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
            model=DEFAULT_MODEL,
            voice=voice,
            format="mp3",
            sample_rate=24000,
            language_hints=[language_hint],
            parameters={"instruction": instruction},
        )

    t_connect0 = time.perf_counter()
    with session:
        t0 = time.perf_counter()
        connect_handshake_ms = (t0 - t_connect0) * 1000
        interval_sec = interval_ms / 1000.0

        def _sender() -> None:
            nonlocal text_input_done_ms
            try:
                for idx, sentence in enumerate(sentences, start=1):
                    if idx > 1 and interval_sec > 0:
                        time.sleep(interval_sec)
                    send_elapsed_ms = (time.perf_counter() - t0) * 1000
                    session.send_text(sentence)
                    text_send_timeline.append(
                        {
                            "chunk": idx,
                            "elapsed_ms": round(send_elapsed_ms, 2),
                            "chars": len(sentence),
                            "text": sentence,
                        }
                    )
                session.stop()
                text_input_done_ms = round((time.perf_counter() - t0) * 1000, 2)
            except BaseException as exc:
                sender_error.append(exc)
                session.close()

        sender_thread = threading.Thread(target=_sender, daemon=True)
        sender_thread.start()

        for audio_bytes in session.audio_chunks():
            elapsed_ms = (time.perf_counter() - t0) * 1000
            if ttfb_wall_ms is None:
                ttfb_wall_ms = elapsed_ms
            chunks.append(audio_bytes)
            chunk_timeline.append(
                {
                    "chunk": len(chunks),
                    "elapsed_ms": round(elapsed_ms, 2),
                    "bytes": len(audio_bytes),
                }
            )

        sender_thread.join(timeout=10.0)
        if sender_error:
            raise sender_error[0]

        first_package_delay = session.first_package_delay
        usage = session.usage

    total_ms = (time.perf_counter() - t0) * 1000
    audio_data = b"".join(chunks)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_bytes(audio_data)

    ttfb_ms = first_package_delay if first_package_delay is not None else ttfb_wall_ms
    return {
        "ws_handshake_ms": round(connect_handshake_ms, 2),
        "text_chunk_count": len(text_send_timeline),
        "text_input_done_ms": text_input_done_ms,
        "chunk_count": len(chunks),
        "total_latency_ms": round(total_ms, 2),
        "total_latency_sec": round(total_ms / 1000, 3),
        "ttfb_ms": round(ttfb_ms, 2) if ttfb_ms is not None else None,
        "ttfb_sec": round(ttfb_ms / 1000, 3) if ttfb_ms is not None else None,
        "audio_bytes": len(audio_data),
        "usage": usage,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Benchmark WebSocket TTS overhead.")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    env_path = _load_env()
    api_key = os.getenv("DASHSCOPE_API_KEY", "").strip() or None
    region = os.getenv("DASHSCOPE_REGION", "").strip() or DEFAULT_REGION
    workspace = os.getenv("DASHSCOPE_WORKSPACE", "").strip() or None
    base_url = os.getenv("DASHSCOPE_BASE_URL", "").strip() or None

    full_text = "".join(SENTENCES)
    timestamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")

    if args.dry_run:
        print(
            json.dumps(
                {
                    "dry_run": True,
                    "env_file": str(env_path),
                    "api_key_set": bool(api_key),
                    "region": region,
                    "sentence_count": len(SENTENCES),
                    "full_text_chars": len(full_text),
                    "planned_calls": {
                        "1_ws_single": 1,
                        "2_ws_split_10": len(SENTENCES),
                        "3_ws_duplex_sentence": 1,
                        "4_ws_no_instruction": 1,
                        "total_calls": 13,
                    },
                },
                ensure_ascii=False,
                indent=2,
            )
        )
        return 0

    if not api_key:
        print("Error: DASHSCOPE_API_KEY is not set.", file=sys.stderr)
        return 1

    client = _build_client(
        api_key=api_key,
        region=region,
        workspace=workspace,
        base_url=base_url,
    )
    try:
        # 1. Single ws call
        p1 = RESULTS_DIR / f"{timestamp}_bench_1_ws_single.mp3"
        a1 = _make_args(
            text=full_text,
            voice=DEFAULT_VOICE,
            instruction=CHAT_INSTRUCTION,
            language_hint="ja",
        )
        m1 = _run_websocket(
            client,
            a1,
            {"language_hints": ["ja"], "instruction": CHAT_INSTRUCTION},
            p1,
            None,
            duplex=False,
        )
        d1 = _probe_audio_duration_sec(p1)
        c1 = _estimate_cost_usd(m1.get("usage"), region)

        # 2. 10-split ws calls
        split_runs = []
        for idx, sent in enumerate(SENTENCES, start=1):
            ps = RESULTS_DIR / f"{timestamp}_bench_2_split_{idx:02d}.mp3"
            as_ = _make_args(
                text=sent,
                voice=DEFAULT_VOICE,
                instruction=CHAT_INSTRUCTION,
                language_hint="ja",
            )
            ms = _run_websocket(
                client,
                as_,
                {"language_hints": ["ja"], "instruction": CHAT_INSTRUCTION},
                ps,
                None,
                duplex=False,
            )
            ds = _probe_audio_duration_sec(ps)
            cs = _estimate_cost_usd(ms.get("usage"), region)
            split_runs.append(
                {
                    "index": idx,
                    "chars": len(sent),
                    "duration_sec": ds,
                    "ttfb_ms": ms.get("ttfb_ms"),
                    "ws_handshake_ms": ms.get("ws_handshake_ms"),
                    "total_latency_ms": ms.get("total_latency_ms"),
                    "usage": ms.get("usage"),
                    "cost_usd": cs["total_cost_usd"] if cs else None,
                }
            )

        split_summary = {
            "call_count": len(split_runs),
            "sum_audio_duration_sec": round(
                sum(r["duration_sec"] or 0 for r in split_runs), 3
            ),
            "sum_ws_handshake_ms": round(
                sum(r["ws_handshake_ms"] or 0 for r in split_runs), 2
            ),
            "sum_total_latency_ms": round(
                sum(r["total_latency_ms"] or 0 for r in split_runs), 2
            ),
            "sum_input_tokens": sum(
                (r["usage"] or {}).get("input_tokens", 0) for r in split_runs
            ),
            "sum_output_tokens": sum(
                (r["usage"] or {}).get("output_tokens", 0) for r in split_runs
            ),
            "sum_cost_usd": round(
                sum(r["cost_usd"] or 0 for r in split_runs), 8
            ),
            "runs": split_runs,
        }

        # 3. ws-duplex sentence-by-sentence
        p3 = RESULTS_DIR / f"{timestamp}_bench_3_ws_duplex_sentence.mp3"
        m3 = _run_duplex_sentences(
            client,
            SENTENCES,
            voice=DEFAULT_VOICE,
            instruction=CHAT_INSTRUCTION,
            language_hint="ja",
            output_path=p3,
            interval_ms=120.0,
        )
        d3 = _probe_audio_duration_sec(p3)
        c3 = _estimate_cost_usd(m3.get("usage"), region)

        # 4. ws single without instruction
        p4 = RESULTS_DIR / f"{timestamp}_bench_4_ws_no_instruction.mp3"
        a4 = _make_args(
            text=full_text,
            voice=DEFAULT_VOICE,
            instruction=None,
            language_hint="ja",
        )
        m4 = _run_websocket(
            client,
            a4,
            {"language_hints": ["ja"]},
            p4,
            None,
            duplex=False,
        )
        d4 = _probe_audio_duration_sec(p4)
        c4 = _estimate_cost_usd(m4.get("usage"), region)

        report = {
            "timestamp_utc": timestamp,
            "model": DEFAULT_MODEL,
            "voice": DEFAULT_VOICE,
            "region": region,
            "full_text": full_text,
            "full_text_chars": len(full_text),
            "1_ws_single": {
                "audio_path": str(p1.relative_to(RESULTS_DIR.parent)),
                "audio_duration_sec": d1,
                "ttfb_sec": m1.get("ttfb_sec"),
                "ws_handshake_ms": m1.get("ws_handshake_ms"),
                "total_latency_sec": m1.get("total_latency_sec"),
                "usage": m1.get("usage"),
                "estimated_cost": c1,
            },
            "2_ws_split_10": split_summary,
            "3_ws_duplex_sentence": {
                "audio_path": str(p3.relative_to(RESULTS_DIR.parent)),
                "audio_duration_sec": d3,
                "ttfb_sec": m3.get("ttfb_sec"),
                "ws_handshake_ms": m3.get("ws_handshake_ms"),
                "text_input_done_ms": m3.get("text_input_done_ms"),
                "total_latency_sec": m3.get("total_latency_sec"),
                "usage": m3.get("usage"),
                "estimated_cost": c3,
            },
            "4_ws_no_instruction": {
                "audio_path": str(p4.relative_to(RESULTS_DIR.parent)),
                "audio_duration_sec": d4,
                "ttfb_sec": m4.get("ttfb_sec"),
                "ws_handshake_ms": m4.get("ws_handshake_ms"),
                "total_latency_sec": m4.get("total_latency_sec"),
                "usage": m4.get("usage"),
                "estimated_cost": c4,
            },
        }
        out_json = RESULTS_DIR / f"{timestamp}_ws_overhead_benchmark.json"
        out_json.write_text(
            json.dumps(report, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(json.dumps(report, ensure_ascii=False, indent=2))
        print(f"\nSaved benchmark report to: {out_json}")
        return 0
    finally:
        client.close()


if __name__ == "__main__":
    raise SystemExit(main())
