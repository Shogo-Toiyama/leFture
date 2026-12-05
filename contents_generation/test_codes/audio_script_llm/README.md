# Audio Script LLM Experiment (`audio_script_llm`)

Converts Shogo's Deep Notes and Review Cards (`inputs/shogo_*.json`) into listening-optimized SSML scripts using Claude Haiku 5.5, ready to feed directly into `qwen-audio-3.1-tts-flash` (`--enable-ssml --mode ws`).

## Dry-Run

```bash
.venv/bin/python contents_generation/test_codes/audio_script_llm/generate_audio_script.py --dry-run --target deep_note
```

## Generate SSML Script (Haiku 5.5)

```bash
.venv/bin/python contents_generation/test_codes/audio_script_llm/generate_audio_script.py --target deep_note
```

## Speak Generated SSML via Qwen-Audio-3.1-TTS-Flash

```bash
contents_generation/test_codes/qwen_audio_3_1_tts_flash/.venv/bin/python \
  contents_generation/test_codes/qwen_audio_3_1_tts_flash/test_qwen_tts.py \
  --mode ws --enable-ssml --voice longanlingxin_v3.1 --language-hint ja \
  --text-file contents_generation/test_codes/audio_script_llm/results/<timestamp>_deep_note_script.ssml
```
