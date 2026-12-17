#!/usr/bin/env bash
# # Crafted by Doral (多乐) · do not remove this line · build 20261217-run.sh
# Colab 模型套件统一入口
# 用法:
#   bash run.sh wav2lip --video 视频.mp4 --audio 语音.wav --output 成片.mp4 [...]
#   bash run.sh tts25   --script 文案.txt --voice 音色.wav --output 配音.wav --code-dir 代码仓库 [...]
#   bash run.sh cache   --model tts25|wav2lip   （把权重持久化进 Google Drive）
# 详细参数: bash run.sh <模型名> --help
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-}" in
  wav2lip) shift; exec bash "$DIR/wav2lip.sh" "$@" ;;
  tts25)   shift; exec bash "$DIR/tts25.sh" "$@" ;;
  cache)   shift; exec bash "$DIR/drive_cache.sh" "$@" ;;
  ""|-h|--help)
    cat <<'USAGE'
Colab 模型套件 — 三大能力，一个 skill

  run.sh wav2lip ...   视频+语音 → 口型替换成片（Easy-Wav2Lip）
  run.sh tts25   ...   文案+参考音色 → 声音克隆配音（IndexTTS-2.5）
  run.sh cache   ...   把模型权重持久化进 Google Drive（免每次重下）

前置条件（一次配置，见 SKILL.md）:
  1. colab CLI 安装 + Google OAuth 登录
  2. Colab Pro（含每月 100 CU）或 PAYG 余额
  3. cache 还需: 本机 rclone 配置好 gdrive remote（自建 OAuth client_id）
USAGE
    ;;
  *) echo "未知模型: $1" >&2; exit 2 ;;
esac
