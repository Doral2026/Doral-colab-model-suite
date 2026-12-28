# Doral-colab-model-suite

**WAV2LIP lip-sync & IndexTTS voice-clone suites on Google Colab, with Drive weight caching.**

中文 | [English](./README.en.md)

> Colab AI 模型套件，装上即用：**wav2lip 视频口型替换 · tts25 声音克隆配音 · Drive 权重持久化**，一个入口按需选模型，全程由 colab CLI 托管，含全部实测坑。

一个面向 [WorkBuddy](https://www.workbuddy.cn) / Agent Skill 体系的 Google Colab 自动化技能。通过 `run.sh` 统一入口分发三大能力，把 Colab 免费额度与 Pro 订阅的算力封装成"一句话出活"的流水线。

> **🧩 适用客户端**：本 Skill 遵循通用 Agent Skills 规范，**Trae CN · Qoder · WorkBuddy · Claude Code · Codex · Cursor** 等任意支持 Skills 的 Agent 客户端均可使用——将本仓库 `skills/<技能目录>/`（或根目录的 `SKILL.md` + `references/` + `scripts/`）装入对应客户端的技能目录即可，安装路径细节见各客户端文档。（需要本机可运行 colab CLI 与 rclone；面向 WorkBuddy 设计，其他客户端按 SKILL.md 手动执行 run.sh 即可）

## 🖼 能力总览

| 能力 | 做什么 | 耗时参考（T4） |
|---|---|---|
| `wav2lip` | 视频 + 语音 → 口型替换成片 | 10s 视频约 5 分钟 |
| `tts25` | 文案 + 参考音色 → 声音克隆配音（IndexTTS-2.5） | 1 分钟音频约 3 分钟 |
| `cache` | 模型权重持久化进 Google Drive，免每次重下 | CPU 会话，不耗 CU |

```bash
bash run.sh wav2lip --video 视频.mp4 --audio 语音.wav --output 成片.mp4
bash run.sh tts25 --script 文案.txt --voice 参考音色.wav --output 配音.wav
bash run.sh cache --model tts25
```

## ✨ 核心特性

- **CLI 全托管**：colab CLI 开卡、exec、上传下载全自动化，OAuth 授权含无交互终端变通方案
- **权重持久化**：rclone + Google Drive 缓存体系，CPU 会话搬运不耗 CU，GPU 会话秒拉缓存
- **实测坑全集**：SSL 证书、OAuth 授权码配对、配额判断口诀、exec 静默超时、引号嵌套转义、basicsr Python 3.13 兼容……12 条坑全部踩过并写进文档
- **参数对齐 GUI**：wav2lip 参数与 Easy-Wav2Lip 桌面 GUI 一一对应

## 🚀 快速开始

1. 安装 colab CLI 并完成 OAuth 登录（SKILL.md 有完整步骤与坑位说明）
2. Colab 订阅 Pro 或 PAYG（`cache` 能力只需 CPU 会话，免费）
3. 把本目录作为 Agent Skill 装载，或直接按上面的命令运行

## 📂 目录结构

```
run.sh                    # 统一入口（分发）
wav2lip.sh / remote_setup.py / remote_run.py          # 口型替换
tts25.sh / remote_tts_setup.py / remote_tts_synth.py  # 声音克隆配音
drive_cache.sh / remote_drive_cache.py                # Drive 权重缓存
SKILL.md                  # Agent Skill 定义（含 12 条实测坑）
```

## 📄 许可

[MIT](LICENSE) · Crafted by Doral

## 🧰 更多顺手工具（Doral 出品）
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

## 关于作者

**多乐Doral** — 专注为办公人群与企业老板打造顺手的 AI 智能体工作台、RAG 知识库、业务台账与实用 Agent Skills。

- GitHub：[https://github.com/Doral2026](https://github.com/Doral2026)
- 微信：`DORAL2026`

---

<!-- Crafted by Doral (多乐) · github.com/Doral2026 · 搬运请保留本署名与 LICENSE / Keep this attribution and the LICENSE when mirroring. -->

<p align="right"><sub>Crafted with ♥ by <a href="https://github.com/Doral2026">Doral</a></sub></p>