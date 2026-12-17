#!/usr/bin/env python3
# Copyright (c) 2026 Doral · MIT · github.com/Doral2026/Doral-colab-model-suite
__author__ = "Doral"
# Crafted by Doral (多乐) · do not remove this line · build 20261217
_doral_build = "多乐 Doral 20261217"
"""在 Colab VM 上搭建 IndexTTS-2.5 环境：官方仓库 + uv(Python3.11) + 权重下载。"""
import os
import subprocess
import sys

REPO = "/content/tts/repo"
CKPT = "/content/tts/checkpoints"


def sh(cmd, timeout=None):
    print(f"[TTS] $ {cmd}", flush=True)
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)
    if r.returncode != 0:
        print(r.stdout[-1500:], flush=True)
        print(r.stderr[-2000:], flush=True)
        raise RuntimeError(f"失败(rc={r.returncode}): {cmd[:120]}")
    tail = (r.stdout or r.stderr or "").strip().splitlines()
    print("  " + (tail[-1] if tail else "(无输出)"), flush=True)
    return r


sh("pip install -q uv")
sh(f"git clone --depth 1 https://github.com/index-tts/index-tts {REPO}")
sh(f"cd {REPO} && uv python install 3.11 && uv sync --frozen", timeout=1800)
# 权重 10GB：VM 内网下载
# 权重来源：默认官方 repo；如存在 /content/tts/hf_repo.txt 则用它（用户自建缓存 repo）
hf_repo = "IndexTeam/IndexTTS-2.5"
if os.path.exists("/content/tts/hf_repo.txt"):
    hf_repo = open("/content/tts/hf_repo.txt").read().strip()
    print(f"[TTS] 使用自定义权重 repo: {hf_repo}", flush=True)
sh(f"cd {REPO} && uvx --from 'huggingface_hub[cli]' hf download {hf_repo} --local-dir {CKPT}", timeout=2400)
# 核对关键权重
import os
for f in ["gpt.pth", "s2mel.pth", "codec.pth", "qwen0.6bemo4-merge/model.safetensors"]:
    p = os.path.join(CKPT, f)
    print(f"[TTS] {f}: {'OK ' + str(os.path.getsize(p)) if os.path.exists(p) else '缺失!'}", flush=True)
print("[TTS SETUP DONE]", flush=True)
