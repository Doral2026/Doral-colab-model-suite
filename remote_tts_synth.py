# Copyright (c) 2026 Doral · MIT · github.com/Doral2026/Doral-colab-model-suite
__author__ = "Doral"
# Crafted by Doral (多乐) · do not remove this line
_doral_build = "多乐 Doral 20261217"
import json, os, glob, sys

# 通用 IndexTTS-2.5 分段合成器：读 /content/tts/payload.json 的参数
# payload: {"emo_vector": [8 floats], "duration_factor": float, "gap_sec": float,
#           "voice": "/content/tts/voice_ref.wav", "script": "/content/tts/script.txt",
#           "output": "/content/tts/out.wav", "lang": "zh_CN"}
with open("/content/tts/payload.json", encoding="utf-8") as f:
    payload = json.load(f)

sys.path.insert(0, "/content/tts/repo")
os.chdir("/content/tts/repo")
import torch  # noqa: E402
from indextts.infer_v2_5 import IndexTTS2  # noqa: E402

use_bf16 = bool(payload.get("use_bf16", True))
print(">> precision:", "bf16" if use_bf16 else "fp32", flush=True)
tts = IndexTTS2(cfg_path="/content/tts/checkpoints/config.yaml",
                model_dir="/content/tts/checkpoints",
                device="cuda:0", use_bf16=use_bf16)
print(">> model loaded", flush=True)

text = open(payload["script"], encoding="utf-8").read()
paras = [p.strip() for p in text.split("\n\n") if p.strip()]
print(">> paragraphs:", len(paras), "chars:", sum(len(p) for p in paras), flush=True)

seg_dir = "/content/tts/segs"
os.makedirs(seg_dir, exist_ok=True)
emo = payload.get("emo_vector", [0.3, 0, 0, 0, 0, 0, 0.2, 0.30])
factor = payload.get("duration_factor", 1.15)
for i, seg in enumerate(paras):
    out = f"{seg_dir}/seg_{i:03d}.wav"
    print(f">> [{i+1}/{len(paras)}] {len(seg)} chars", flush=True)
    tts.infer(spk_audio_prompt=payload["voice"], text=seg, output_path=out,
              lang=payload.get("lang", "zh_CN"), emo_vector=emo,
              duration_factor=factor)

print(">> all segments done", flush=True)
gap = float(payload.get("gap_sec", 0.4))
subprocess_run = __import__("subprocess").run
subprocess_run("ffmpeg -y -f lavfi -i anullsrc=r=22050:cl=mono -t "
               f"{gap} /content/tts/sil.wav -loglevel error", shell=True, check=True)
segs = sorted(glob.glob(f"{seg_dir}/seg_*.wav"))
with open("/content/tts/concat.txt", "w") as f:
    for j, s in enumerate(segs):
        f.write(f"file '{s}'\n")
        if j < len(segs) - 1:
            f.write("file '/content/tts/sil.wav'\n")
subprocess_run("ffmpeg -y -f concat -safe 0 -i /content/tts/concat.txt -c copy "
               "/content/tts/out.wav -loglevel error", shell=True, check=True)
print("output size:", os.path.getsize("/content/tts/out.wav"), flush=True)
print("[TTS SYNTH DONE]", flush=True)
