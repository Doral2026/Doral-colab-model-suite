# Copyright (c) 2026 Doral · MIT · github.com/Doral2026/Doral-colab-model-suite
__author__ = "Doral"
# Crafted by Doral (多乐) · do not remove this line
_doral_build = "多乐 Doral 20261217"
import os
import subprocess
import sys

# 权重缓存进 Drive：在 CPU 会话上执行（纯网络 IO，不耗 GPU 计算单元）
# 用法: exec --file remote_drive_cache.py <model>   model = tts25 | wav2lip
# 前置: 本脚本运行前，rclone 二进制已放 /content/rclone，
#       rclone 配置已上传到 /root/.config/rclone/rclone.conf（含 gdrive remote）
model = sys.argv[1] if len(sys.argv) > 1 else "tts25"


def sh(cmd, timeout=None):
    print(f"[CACHE] $ {cmd[:140]}", flush=True)
    r = subprocess.run(cmd, shell=True, timeout=timeout)
    if r.returncode != 0:
        raise RuntimeError(f"失败(rc={r.returncode}): {cmd[:120]}")


def verify_rclone():
    r = subprocess.run("/content/rclone lsd gdrive: 2>&1 | head -3",
                       shell=True, capture_output=True, text=True)
    print(r.stdout[-400:], flush=True)
    if r.returncode != 0:
        raise RuntimeError("rclone gdrive 不可用：检查 /content/rclone 与 /root/.config/rclone/rclone.conf")


if model == "tts25":
    sh("git clone --depth 1 https://github.com/index-tts/index-tts /content/tts/repo")
    sh("pip install -q 'huggingface_hub[cli]'")
    sh("hf download IndexTeam/IndexTTS-2.5 --local-dir /content/tts/checkpoints", timeout=2400)
    sh("du -sh /content/tts/checkpoints")
    sh("/content/rclone copy /content/tts/checkpoints "
       "'gdrive:AI模型缓存/IndexTTS-2.5-checkpoints' --progress", timeout=3600)
elif model == "wav2lip":
    base = "https://github.com/anothermartz/Easy-Wav2Lip/releases/download/Prerequesits"
    files = [
        ("Wav2Lip.pth", 435807851),
        ("Wav2Lip_GAN.pth", 435801865),
        ("GFPGANv1.4.pth", 348632874),
        ("shape_predictor_68_face_landmarks_GTX.dat", 66435981),
    ]
    os.makedirs("/content/w2l/checkpoints", exist_ok=True)
    for name, size in files:
        out = f"/content/w2l/checkpoints/{name}"
        if os.path.exists(out) and os.path.getsize(out) == size:
            print(f">> {name} 已存在，跳过", flush=True)
            continue
        sh(f"curl -sL {base}/{name} -o {out}", timeout=1800)
        got = os.path.getsize(out)
        if got != size:
            raise RuntimeError(f"{name} 大小不符: {got} != {size}")
        print(f">> {name} OK ({size})", flush=True)
    sh("/content/rclone copy /content/w2l/checkpoints "
       "'gdrive:AI模型缓存/Wav2Lip-checkpoints' --progress", timeout=1800)
else:
    raise SystemExit(f"未知 model: {model}（支持 tts25 / wav2lip）")

print("[CACHE DONE]", flush=True)
