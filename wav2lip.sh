#!/usr/bin/env bash
# # Crafted by Doral (多乐) · do not remove this line · build 20261217-wav2lip.sh
# 一条命令跑通：视频 + 语音 → Colab GPU 口型替换 → 下载成片 → 自动释放 GPU。
# 用法:
#   bash wav2lip.sh --video 视频.mp4 --audio 语音.wav --output 成片.mp4 [选项]
# 选项:
#   --quality Improved|Enhanced|Fast   视频质量（默认 Improved；Enhanced=+GFPGAN 增强）
#   --version Wav2Lip|Wav2Lip_GAN      模型版本（默认 Wav2Lip；GAN 嘴型更同步）
#   --height full|half                 分辨率（默认 full）
#   --pads U,D,L,R                     面部 mask 边缘（默认 0,0,0,0）
#   --mask-size 2.5 --feather 2        mask 尺寸/羽化
#   --mouth-tracking                   启用 mask 嘴部跟踪
#   --no-smooth                        关闭脸部平滑（nosmooth）
#   --no-tracking                      关闭追踪旧数据
#   --gpu T4|L4                        显卡（默认 T4；Pro 无 L4 权益）
#   --session NAME --keep              连续作业不关卡（用完手动 colab stop）
# 行为: 音频>视频时视频自动循环叠到音频长度（不要预拉长视频）；视频>音频时截短到音频长。
# 结束自动 stop 会话（trap 保证），--keep 除外。
set -euo pipefail
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
usage() { grep '^#' "$0" | sed -n '2,12p'; exit 0; }

video= audio= output= quality="${W2L_QUALITY:-Improved}" gpu="${W2L_GPU:-T4}" session="${W2L_SESSION:-w2l}" keep=0
version="Wav2Lip" height="full" pads="0,0,0,0" mask_size="2.5" feather="2" mouth=0 no_tracking=0 no_smooth=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage ;;
    --keep) keep=1; shift; continue ;;
    --mouth-tracking) mouth=1; shift; continue ;;
    --no-tracking) no_tracking=1; shift; continue ;;
    --no-smooth) no_smooth=1; shift; continue ;;
    --video|--audio|--output|--quality|--gpu|--session|--version|--height|--pads|--mask-size|--feather)
      [[ $# -lt 2 ]] && { echo "缺少 $1 的值" >&2; exit 2; }
      key="${1#--}"; declare "v_${key//-/_}=${2#--}"; shift 2 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
done
video="${v_video:-}"; audio="${v_audio:-}"; output="${v_output:-}"
quality="${v_quality:-$quality}"; gpu="${v_gpu:-$gpu}"; session="${v_session:-$session}"
version="${v_version:-$version}"; height="${v_height:-$height}"; pads="${v_pads:-$pads}"
mask_size="${v_mask_size:-$mask_size}"; feather="${v_feather:-$feather}"

[[ -n "$video" && -n "$output" ]] || { usage; exit 2; }
[[ -f "$video" ]] || { echo "[LOCAL] 找不到视频: $video" >&2; exit 2; }
[[ -z "$audio" || -f "$audio" ]] || { echo "[LOCAL] 找不到音频: $audio" >&2; exit 2; }
case "$quality" in Fast|Improved|Enhanced) ;; *) echo "quality 只能是 Fast/Improved/Enhanced" >&2; exit 2 ;; esac
case "$version" in Wav2Lip|Wav2Lip_GAN) ;; *) echo "version 只能是 Wav2Lip/Wav2Lip_GAN" >&2; exit 2 ;; esac
case "$height" in full|half) ;; *) echo "height 只能是 full/half" >&2; exit 2 ;; esac
IFS=, read -r pu pd pl pr <<< "$pads"
for n in "$pu" "$pd" "$pl" "$pr"; do [[ "$n" =~ ^[0-9]+$ ]] || { echo "pads 格式应为 U,D,L,R 四个非负整数" >&2; exit 2; }; done
[[ "$output" == *.mp4 ]] || { echo "[LOCAL] 输出必须是 .mp4" >&2; exit 2; }
abspath() { python3 -c 'import os,sys; print(os.path.abspath(sys.argv[1]))' "$1"; }
video="$(abspath "$video")"
[[ -n "$audio" ]] && audio="$(abspath "$audio")"
output_abs="$(abspath "$output")"
command -v colab >/dev/null || { echo "[LOCAL] 找不到 colab CLI" >&2; exit 2; }

stopped=0
release() {
  if [[ "$stopped" == 1 || "$keep" == 1 ]]; then return; fi
  for i in 1 2 3; do
    echo "[GPU] 释放会话 $session (第 $i 次)..."
    if colab --auth oauth2 stop --session "$session" >/dev/null 2>&1; then stopped=1; break; fi
    sleep 3
  done
  if [[ "$stopped" != 1 ]]; then
    echo "!!! 释放失败，手动检查: colab --auth oauth2 sessions" >&2
  fi
}
trap release EXIT
trap 'exit 130' INT; trap 'exit 143' TERM

mkdir -p "$(dirname "$output_abs")"
echo "[1/6] 清理同名残留会话..."
colab --auth oauth2 stop --session "$session" >/dev/null 2>&1 || true

echo "[2/6] 开卡 $gpu ..."
up=0
for i in 1 2 3; do
  if colab --auth oauth2 new --session "$session" --gpu "$gpu" 2>&1 | grep -q "READY"; then up=1; break; fi
  echo "[LOCAL] 开卡第 $i 次失败（可能资源紧张），30 秒后重试..." >&2; sleep 30
done
[[ "$up" == 1 ]] || { echo "[LOCAL] 开卡失败" >&2; exit 1; }
sleep 8  # 等 kernel 就绪，降低 exec 断连概率

echo "[3/6] 上传素材..."
remote="/content/w2l"
echo 'import os; os.makedirs("/content/w2l", exist_ok=True); print("[MKDIR OK]")' \
  | timeout 120 colab --auth oauth2 exec --session "$session" || { echo "[LOCAL] 远端建目录失败" >&2; exit 1; }
vbase="$(basename "$video")"; abase="$(basename "${audio:-}")"
colab --auth oauth2 upload --session "$session" "$video" "$remote/$vbase"
if [[ -n "$audio" ]]; then
  colab --auth oauth2 upload --session "$session" "$audio" "$remote/$abase"
fi

echo "[4/6] 安装环境 + 权重（首次约 5-10 分钟，权重约 1.2GB）..."
# 本地环境变量传不到远端 kernel，用 payload.json 传参
python3 -c "
import json, sys
json.dump({'video': sys.argv[1], 'audio': sys.argv[2], 'quality': sys.argv[3],
           'wav2lip_version': sys.argv[4], 'height': sys.argv[5], 'nosmooth': sys.argv[6] == '1',
           'tracking': sys.argv[7] == '1', 'mouth_tracking': sys.argv[8] == '1',
           'pads': [int(x) for x in sys.argv[9].split(',')],
           'mask_size': float(sys.argv[10]), 'feathering': int(sys.argv[11])},
          open('/tmp/w2l_payload.json', 'w'))" "$vbase" "$abase" "$quality" "$version" "$height" "$no_smooth" "$((1 - no_tracking))" "$mouth" "$pads" "$mask_size" "$feather"
colab --auth oauth2 upload --session "$session" /tmp/w2l_payload.json "$remote/payload.json" >/dev/null
setup_ok=0
for i in 1 2; do
  out="$(timeout 3600 colab --auth oauth2 exec --session "$session" --file "$DIR/remote_setup.py" --timeout 1800 2>&1)" && echo "$out" && { echo "$out" | grep -q "W2L SETUP DONE" && setup_ok=1 && break; }
  echo "$out" | tail -20
  echo "[LOCAL] setup 第 $i 次未成功，重试..." >&2; sleep 5
done
[[ "$setup_ok" == 1 ]] || { echo "[LOCAL] 环境安装失败" >&2; exit 1; }

echo "[5/6] 推理（速度取决于视频时长；Enhanced 最慢）..."
run_ok=0
for i in 1 2; do
  out="$(timeout 14400 colab --auth oauth2 exec --session "$session" --file "$DIR/remote_run.py" --timeout 3600 2>&1)" && echo "$out" && { echo "$out" | grep -q "W2L DONE" && run_ok=1 && break; }
  echo "$out" | tail -20
  echo "[LOCAL] run 第 $i 次未成功，重试..." >&2; sleep 5
done
[[ "$run_ok" == 1 ]] || { echo "[LOCAL] 推理失败，看上方日志" >&2; exit 1; }

echo "[6/6] 下载成片..."
out_remote="$(echo "$out" | grep -o '\[W2L OUTPUT\] .*' | tail -1 | sed 's/\[W2L OUTPUT\] //')"
[[ -n "$out_remote" ]] || { echo "[LOCAL] 远端未报告输出路径" >&2; exit 1; }
colab --auth oauth2 download --session "$session" "$out_remote" "$output_abs"
[[ -s "$output_abs" ]] || { echo "[LOCAL] 下载结果为空" >&2; exit 1; }
echo "[LOCAL] 完成: $output_abs"
