# Qwen-Audio-3.1-TTS-Flash Experiment Environment

Isolated Python test harness for calling Alibaba Cloud Model Studio (DashScope) `qwen-audio-3.1-tts-flash`.

## Environment Variables (`lefture_backend/.env`)

Add your Alibaba Cloud Model Studio API key to `lefture_backend/.env`:

```env
DASHSCOPE_API_KEY=sk-...
```

Optional overrides (if your API key was created in a region other than Singapore):

```env
# International default in this script: ap-southeast-1 (Singapore)
# Other valid regions: cn-beijing, ap-northeast-1, us-east-1, eu-central-1, cn-hongkong
DASHSCOPE_REGION=ap-southeast-1
# Optional Model Studio workspace ID (recommended by DashScope 2.x for dedicated gateway routing)
# DASHSCOPE_WORKSPACE=ws-...
```

## Setup (Already Installed in `.venv`)

This folder contains a dedicated virtual environment at `.venv/` with `dashscope` (`2.1.5`), `python-dotenv`, and `httpx` installed.

For real-time streaming playback (`--play`), install `ffmpeg` (includes `ffplay`):

```bash
brew install ffmpeg
```

## Usage

### 1. Dry-Run (No API Call / No Cost)

```bash
contents_generation/test_codes/qwen_audio_3_1_tts_flash/.venv/bin/python \
  contents_generation/test_codes/qwen_audio_3_1_tts_flash/test_qwen_tts.py \
  --dry-run --mode ws-duplex
```

### 2. Output-Only Streaming (`--mode ws --play`)

Sends the full text at once, then streams and plays incoming audio chunks while saving the file and measuring TTFT:

```bash
contents_generation/test_codes/qwen_audio_3_1_tts_flash/.venv/bin/python \
  contents_generation/test_codes/qwen_audio_3_1_tts_flash/test_qwen_tts.py \
  --mode ws --play \
  --tag ja_stream_out \
  --voice longanhuan_v3.1 \
  --language-hint ja \
  --text "..."
```

### 3. Bidirectional (Duplex) Streaming (`--mode ws-duplex --play`)

Streams text chunks incrementally (simulating LLM token output) while concurrently receiving and playing audio chunks:

```bash
contents_generation/test_codes/qwen_audio_3_1_tts_flash/.venv/bin/python \
  contents_generation/test_codes/qwen_audio_3_1_tts_flash/test_qwen_tts.py \
  --mode ws-duplex --play \
  --tag ja_stream_duplex \
  --text-chunk-size 12 \
  --text-chunk-interval-ms 80 \
  --voice longanhuan_v3.1 \
  --language-hint ja \
  --text "..."
```

### 4. HTTP One-Shot / HTTP SSE Streaming

Use `--mode http` or `--mode http-stream`.

Outputs are written to `results/` (audio files are git-ignored; JSON run metrics including `input_text`, `ttfb_sec`, `total_latency_sec`, `audio_duration_sec`, `text_send_timeline`, `audio_chunk_timeline`, `usage`, and `estimated_cost` are saved alongside them).
