#!/usr/bin/env bash
# # Crafted by Doral (多乐) · do not remove this line · build 20261217-tts25.sh
# IndexTTS-2.5 挂 Colab GPU：文本 + 参考音色 → 分段合成配音 → 自动下载释放。
# 依赖: colab CLI（先完成 OAuth 登录，见 colab-gpu skill 或下方"前置条件"）
# 用法:
#   bash tts25.sh --script 脚本.txt --voice 参考音色.wav --output 配音.wav --code-dir 本地代码目录 [选项]
# 必填:
#   --script     UTF-8 文本文件（空行分段，每段独立合成，段间插静音）
#   --voice      参考音色 wav（≤30 秒，决定声音像谁）
#   --output     输出 wav 路径
#   --code-dir   本地 IndexTTS-2.5 代码目录（含 indextts/infer_v2_5.py 的仓库，
#                自动打包上传；会排除 checkpoints/.venv 等大目录）
# 选项:
#   --emo 0.3,0,0,0,0,0,0.2,0.30   情感向量 8 维: 喜,怒,哀,惧,厌,郁,惊,平
#   --factor 1.15                  时长系数（>1 更慢，<1 更快）
#   --gap 0.4                      段间静音秒数
#   --lang zh_CN                   语言
#   --hf-repo user/你的缓存repo     可选：权重从自建 HuggingFace 私有 repo 拉（永久缓存，免重复下 10GB）
#   --precision bf16|fp32           精度（默认 bf16 快；fp32 音质更稳，耗时约翻倍，显存压力更大）
#   --session tts25                会话名
#   --keep                         结束不释放 GPU（连续合成用）
# 说明: checkpoints(约10GB) 不上传，VM 内网从 HuggingFace 官方 repo 直接下载，
#       断点续传；VM 断电即清空，每次运行自动重建环境。
set -euo pipefail
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

script= voice= output= codedir= emo="0.3,0,0,0,0,0,0.2,0.30" factor="1.15" gap="0.4"
lang="zh_CN" hfrepo= precision="bf16" gpu="${TTS_GPU:-T4}" session="${TTS_SESSION:-tts25}" keep=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) grep '^#' "$0" | sed -n '2,25p'; exit 0 ;;
    --keep) keep=1; shift; continue ;;
    --script|--voice|--output|--code-dir|--emo|--factor|--gap|--lang|--hf-repo|--precision|--gpu|--session)
      [[ $# -lt 2 ]] && { echo "缺少 $1 的值" >&2; exit 2; }
      key="${1#--}"; declare "v_${key//-/_}=${2#--}"; shift 2 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
done
script="${v_script:-}"; voice="${v_voice:-}"; output="${v_output:-}"; codedir="${v_code_dir:-}"
emo="${v_emo:-$emo}"; factor="${v_factor:-$factor}"; gap="${v_gap:-$gap}"
lang="${v_lang:-$lang}"; hfrepo="${v_hf_repo:-}"; precision="${v_precision:-$precision}"
gpu="${v_gpu:-$gpu}"; session="${v_session:-$session}"

[[ -n "$script" && -n "$voice" && -n "$output" && -n "$codedir" ]] || { grep '^#' "$0" | sed -n '2,25p'; exit 2; }
[[ -f "$script" && -f "$voice" ]] || { echo "[LOCAL] 找不到脚本或音色文件" >&2; exit 2; }
[[ -f "$codedir/indextts/infer_v2_5.py" ]] || { echo "[LOCAL] 代码目录缺少 indextts/infer_v2_5.py —— 需要 IndexTTS-2.5 适配版代码仓库" >&2; exit 2; }
IFS=, read -r -a EMO_ARR <<< "$emo"
[[ ${#EMO_ARR[@]} == 8 ]] || { echo "emo 必须是 8 个数（喜,怒,哀,惧,厌,郁,惊,平）" >&2; exit 2; }
[[ "$output" == *.wav ]] || { echo "[LOCAL] 输出必须是 .wav" >&2; exit 2; }
case "$precision" in bf16|fp32) ;; *) echo "precision 只能是 bf16/fp32" >&2; exit 2 ;; esac
abspath() { python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "$1"; }
script="$(abspath "$script")"; voice="$(abspath "$voice")"; output_abs="$(abspath "$output")"
codedir="$(abspath "$codedir")"
command -v colab >/dev/null || { echo "[LOCAL] 找不到 colab CLI，先完成安装与 OAuth 登录" >&2; exit 2; }

echo "[1/6] 打包代码目录（排除 checkpoints/.venv 等大目录）..."
zipfile="/tmp/tts25-code-$(date +%s).zip"
( cd "$codedir" && zip -qr "$zipfile" . \
    -x "checkpoints/*" ".venv/*" ".git/*" "__pycache__/*" "*/__pycache__/*" \
       "logs/*" "outputs/*" "archive/*" "*.app/*" "*.dmg" ".webui.pid" ".workbuddy/*" )

stopped=0
release() {
  if [[ "$stopped" == 1 || "$keep" == 1 ]]; then return; fi
  for i in 1 2 3; do
    echo "[GPU] 释放会话 $session (第 $i 次)..."
    if colab --auth oauth2 stop --session "$session" >/dev/null 2>&1; then stopped=1; break; fi
    sleep 3
  done
  [[ "$stopped" == 1 ]] || echo "!!! 释放失败，手动检查: colab --auth oauth2 sessions" >&2
}
trap release EXIT
trap 'exit 130' INT; trap 'exit 143' TERM

echo "[2/6] 开卡 $gpu ..."
up=0
for i in 1 2 3; do
  if colab --auth oauth2 new --session "$session" --gpu "$gpu" 2>&1 | grep -q "Session READY"; then up=1; break; fi
  echo "[LOCAL] 开卡第 $i 次失败（限流/配额），60 秒后重试..." >&2; sleep 60
done
[[ "$up" == 1 ]] || { echo "[LOCAL] 开卡失败：可能当日/月度 GPU 配额用完。CPU 会话能开而 GPU 持续 503 即配额问题。" >&2; exit 1; }
sleep 8

echo "[3/6] 环境搭建 + 下载官方权重（约 10GB，VM 内网 3-5 分钟；支持断点续传）..."
ok=0
for i in 1 2 3; do
  if timeout 1400 colab --auth oauth2 exec --session "$session" \
       --file "$DIR/remote_tts_setup.py" --timeout 1200 2>&1 | grep -q "TTS SETUP DONE"; then
    ok=1; echo "[LOCAL] 环境就绪"; break
  fi
  echo "[LOCAL] setup 第 $i 轮未完成，5 秒后续跑（权重断点续传）..." >&2; sleep 5
done
[[ "$ok" == 1 ]] || { echo "[LOCAL] 环境安装失败" >&2; exit 1; }

echo "[4/6] 上传素材与参数..."
remote="/content/tts"
colab --auth oauth2 upload --session "$session" "$zipfile" "$remote/code.zip" >/dev/null
colab --auth oauth2 upload --session "$session" "$script" "$remote/script.txt" >/dev/null
colab --auth oauth2 upload --session "$session" "$voice" "$remote/voice_ref.wav" >/dev/null
colab --auth oauth2 upload --session "$session" "$DIR/remote_tts_synth.py" "$remote/synth.py" >/dev/null
python3 - "$emo" "$factor" "$gap" "$lang" "$precision" <<'PYEOF'
import json, sys
emo = [float(x) for x in sys.argv[1].split(",")]
json.dump({"emo_vector": emo, "duration_factor": float(sys.argv[2]),
           "gap_sec": float(sys.argv[3]), "lang": sys.argv[4],
           "use_bf16": sys.argv[5] == "bf16",
           "script": "/content/tts/script.txt", "voice": "/content/tts/voice_ref.wav",
           "output": "/content/tts/out.wav"},
          open("/tmp/tts25_payload.json", "w"))
PYEOF
colab --auth oauth2 upload --session "$session" /tmp/tts25_payload.json "$remote/payload.json" >/dev/null
if [[ -n "$hfrepo" ]]; then echo "$hfrepo" > /tmp/tts25_hf_repo.txt; colab --auth oauth2 upload --session "$session" /tmp/tts25_hf_repo.txt "$remote/hf_repo.txt" >/dev/null; fi
echo 'import subprocess
r = subprocess.run("cd /content/tts/repo && unzip -oq ../code.zip && uv sync --frozen 2>&1 | tail -2", shell=True, capture_output=True, text=True)
print("rc:", r.returncode, r.stdout[-200:], r.stderr[-200:] if r.returncode else "")' | timeout 600 colab --auth oauth2 exec --session "$session" 2>&1 | tail -1

echo "[5/6] 分段合成（时长约 文本分钟数×3，tqdm 实时输出保活）..."
ok=0
for i in 1 2; do
  if timeout 3500 colab --auth oauth2 exec --session "$session" --timeout 3400 2>&1 <<EOF | grep -q "TTS SYNTH DONE"
import subprocess
r = subprocess.run("cd /content/tts/repo && uv run python /content/tts/synth.py", shell=True)
raise SystemExit(r.returncode)
EOF
  then ok=1; break; fi
  echo "[LOCAL] 合成第 $i 轮未完成，重试..." >&2; sleep 5
done
[[ "$ok" == 1 ]] || { echo "[LOCAL] 合成失败，看上方日志" >&2; exit 1; }

echo "[6/6] 下载成片..."
colab --auth oauth2 download --session "$session" "/content/tts/out.wav" "$output_abs" >/dev/null
[[ -s "$output_abs" ]] || { echo "[LOCAL] 下载结果为空" >&2; exit 1; }
echo "[LOCAL] 完成: $output_abs"