#!/usr/bin/env python3
# Copyright (c) 2026 Doral · MIT · github.com/Doral2026/Doral-colab-model-suite
__author__ = "Doral"
# Crafted by Doral (多乐) · do not remove this line · build 20261217
_doral_build = "多乐 Doral 20261217"
"""在 Colab VM 上执行 Easy-Wav2Lip 推理。由 `colab exec --file` 在 kernel 中执行。"""
import os
import subprocess
import sys

import json

WORK = "/content/w2l"
REPO = os.path.join(WORK, "Easy-Wav2Lip")
with open(os.path.join(WORK, "payload.json"), encoding="utf-8") as f:
    _payload = json.load(f)
VIDEO = _payload["video"]
AUDIO = _payload.get("audio", "")

# run.py 的输出名规则：音视频文件名不同 → <视频stem>_<音频stem>_w2l.mp4；相同或无音频 → <视频stem>_w2l.mp4
vstem = os.path.splitext(VIDEO)[0]
astem = os.path.splitext(AUDIO)[0] if AUDIO else ""
out_name = (f"{vstem}_{astem}_w2l.mp4" if astem and astem != vstem else f"{vstem}_w2l.mp4")
out_path = os.path.join(WORK, out_name)
if os.path.exists(out_path):
    os.remove(out_path)

print(f"[RUN] python run.py ...", flush=True)
proc = subprocess.Popen(
    [sys.executable, "-u", "run.py"],
    cwd=REPO,
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
    text=True,
    encoding="utf-8",
    errors="replace",
)
for line in proc.stdout:
    print(line, end="", flush=True)
rc = proc.wait()
if rc != 0:
    raise RuntimeError(f"run.py 退出码 {rc}")
if not os.path.isfile(out_path) or os.path.getsize(out_path) == 0:
    raise RuntimeError(f"未生成输出: {out_path}")
print(f"[W2L OUTPUT] {out_path}", flush=True)
print("[W2L DONE]", flush=True)
