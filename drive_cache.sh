#!/usr/bin/env bash
# # Crafted by Doral (多乐) · do not remove this line · build 20261217-drive_cache.sh
# 把模型权重持久化进 Google Drive（CPU 会话，不耗 GPU 计算单元）
# 前置：本机 ~/.config/rclone/rclone.conf 已配置 gdrive remote（含自建 OAuth client_id，见 SKILL.md）
# 用法:
#   bash drive_cache.sh --model tts25|wav2lip [--session 名称] [--dry-run]
# 效果:
#   --model tts25    官方 HF 拉取 IndexTTS-2.5 权重(约10GB) → Drive「AI模型缓存/IndexTTS-2.5-checkpoints」
#   --model wav2lip  GitHub releases 拉 Wav2Lip 四件权重(约1.3GB) → Drive「AI模型缓存/Wav2Lip-checkpoints」
set -euo pipefail
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

model= session="${TTS_SESSION:-drivecache}" dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --model|--session) [[ $# -lt 2 ]] && { echo "缺少 $1 的值" >&2; exit 2; }
      key="${1#--}"; declare "v_${key//-/_}=${2#--}"; shift 2 ;;
    --dry-run) dry=1; shift; continue ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
done
model="${v_model:-}"; session="${v_session:-$session}"
case "$model" in tts25|wav2lip) ;; *) echo "model 只能是 tts25/wav2lip" >&2; exit 2 ;; esac

[[ -f ~/.config/rclone/rclone.conf ]] || { echo "[LOCAL] 缺少 ~/.config/rclone/rclone.conf —— 先按 SKILL.md 步骤 1~3 完成 rclone 授权（含自建 OAuth client_id，公共 id 会 403 限流）" >&2; exit 2; }
~/bin/rclone lsd gdrive: >/dev/null 2>&1 || { echo "[LOCAL] rclone gdrive 不可用，检查配置" >&2; exit 2; }
echo "[LOCAL] rclone gdrive 可用"

if [[ "$dry" == 1 ]]; then echo "[DRY-RUN] 仅检查，未执行"; exit 0; fi

command -v colab >/dev/null || { echo "[LOCAL] 找不到 colab CLI" >&2; exit 2; }

echo "[1/4] 开 CPU 会话 $session ..."
up=0
for i in 1 2 3; do
  if colab --auth oauth2 new --session "$session" 2>&1 | grep -q "Session READY"; then up=1; break; fi
  echo "[LOCAL] 开卡第 $i 次失败，60 秒后重试..." >&2; sleep 60
done
[[ "$up" == 1 ]] || { echo "[LOCAL] CPU 会话开卡失败" >&2; exit 1; }
sleep 5

echo "[2/4] 准备 VM（rclone 二进制 + 配置）..."
echo 'import subprocess
subprocess.run("curl -sL https://downloads.rclone.org/rclone-current-linux-amd64.zip -o /tmp/rc.zip && cd /tmp && unzip -oq rc.zip && cp rclone-*/rclone /content/rclone && chmod +x /content/rclone", shell=True)
import os; print("rclone:", os.path.exists("/content/rclone"))' | timeout 600 colab --auth oauth2 exec --session "$session" 2>&1 | tail -2
mkdir -p /root/.config/rclone ~/.config/rclone
colab --auth oauth2 upload --session "$session" ~/.config/rclone/rclone.conf "/root/.config/rclone/rclone.conf" >/dev/null

echo "[3/4] 下载权重 + 搬运进 Drive（10GB 约需 20~30 分钟，断点续传）..."
ok=0
for i in 1 2; do
  if timeout 3500 colab --auth oauth2 exec --session "$session" --timeout 3400 2>&1 \
      --file "$DIR/remote_drive_cache.py" "$model" 2>&1 | grep -q "CACHE DONE"; then
    ok=1; echo "[LOCAL] 缓存完成"; break
  fi
  echo "[LOCAL] 第 $i 轮未完成，5 秒后续跑（下载/上传均断点续传）..." >&2; sleep 5
done
[[ "$ok" == 1 ]] || { echo "[LOCAL] 缓存失败" >&2; exit 1; }

echo "[4/4] 释放会话..."
colab --auth oauth2 stop --session "$session" >/dev/null 2>&1 || true
echo "[LOCAL] 完成。GPU 会话里用 rclone copy 'gdrive:AI模型缓存/...' /content/... 拉回即可"
