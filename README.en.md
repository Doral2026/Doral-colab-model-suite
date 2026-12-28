# Doral-colab-model-suite

English | [中文](./README.md)

> A ready-to-run Colab AI model suite: **wav2lip lip-sync · tts25 voice-cloning dubbing · Drive weight caching** — one entry point, fully orchestrated by the colab CLI, with every pitfall battle-tested and documented.

An Agent Skill for [WorkBuddy](https://www.workbuddy.cn) that automates Google Colab. A single `run.sh` entry point dispatches three capabilities, wrapping Colab free-tier and Pro compute into one-shot pipelines.

> **🧩 Compatible clients**: This skill follows the universal Agent Skills spec and works in **Trae CN, Qoder, WorkBuddy, Claude Code, Codex, Cursor** — any agent client that supports Skills. Load the `skills/<dir>/` folder (or `SKILL.md` + `references/` + `scripts/`) into your client's skills directory. (Requires a local colab CLI and rclone on your machine; designed for WorkBuddy — in other clients, follow SKILL.md and run run.sh manually.)

## Capabilities

| Capability | What it does | Time (T4) |
|---|---|---|
| `wav2lip` | Video + speech → lip-synced output | ~5 min for a 10s video |
| `tts25` | Script + reference voice → cloned-voice dubbing (IndexTTS-2.5) | ~3 min for 1 min audio |
| `cache` | Persist model weights to Google Drive, skip re-downloads | CPU session, no CU cost |

```bash
bash run.sh wav2lip --video video.mp4 --audio speech.wav --output out.mp4
bash run.sh tts25 --script script.txt --voice ref.wav --output dub.wav
bash run.sh cache --model tts25
```

## Highlights

- **Fully CLI-orchestrated**: session creation, exec, upload/download — with workarounds for headless OAuth
- **Weight caching**: rclone + Google Drive; CPU sessions move weights without burning CU
- **12 battle-tested pitfalls** documented: SSL certs, OAuth code pairing, quota heuristics, exec silent timeouts, quote-nesting escapes, basicsr on Python 3.13, and more
- **GUI-aligned parameters**: wav2lip options map 1:1 to the Easy-Wav2Lip desktop GUI

## Quick Start

1. Install the colab CLI and finish OAuth login (full steps & pitfalls in SKILL.md)
2. Subscribe to Colab Pro or PAYG (`cache` only needs a free CPU session)
3. Load this directory as an Agent Skill, or run the commands above directly

## License

[MIT](LICENSE) · Crafted by Doral

## 🧰 More handy tools (by Doral)

| Repo | What it does |
|---|---|
| [Doral-pdf-to-pptx](https://github.com/Doral2026/Doral-pdf-to-pptx) | Turn NotebookLM-style AI slide PDFs into fully editable PPTX |
| [Doral-slides](https://github.com/Doral2026/Doral-slides) | One prompt → fully editable .pptx deck (python-pptx) |
| [Doral-plain-voice](https://github.com/Doral2026/Doral-plain-voice) | Strip AI tone, rewrite like a human (Chinese & English) |
| [Doral-art-poster](https://github.com/Doral2026/Doral-art-poster) | 22 tested art-poster prompt styles, auto-routed |
| [cailun-skill](https://github.com/Doral2026/cailun-skill) | Distill course videos into searchable notes & docs |
| [paoding-skill](https://github.com/Doral2026/paoding-skill) | Distill messy folders & docs into SOP skills |
| [Doral-Addictive-Storytelling](https://github.com/Doral2026/Doral-Addictive-Storytelling) | Audit & rewrite short-video scripts |
| [Doral-ai-daily-gzh](https://github.com/Doral2026/Doral-ai-daily-gzh) | AI news → WeChat article, automated pipeline |
| [Doral-colab-model-suite](https://github.com/Doral2026/Doral-colab-model-suite) | WAV2LIP & IndexTTS suites on Google Colab |

> 全套索引见 [doral.asia](https://doral.asia) · 官网首页 [github.com/Doral2026](https://github.com/Doral2026)

## About the Author

**Doral (`多乐Doral`)** — builds practical AI agent workbenches, RAG knowledge bases, business ledgers and reusable Agent Skills for office teams and business owners.

- GitHub: [https://github.com/Doral2026](https://github.com/Doral2026)
- WeChat: `DORAL2026`

---

<!-- Crafted by Doral (多乐) · github.com/Doral2026 · Keep this attribution and the LICENSE when mirroring. -->

<p align="right"><sub>Crafted with ♥ by <a href="https://github.com/Doral2026">Doral</a></sub></p>
