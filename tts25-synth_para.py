# Copyright (c) 2026 Doral · MIT · github.com/Doral2026/Doral-colab-model-suite
__author__ = "Doral"
# Crafted by Doral (多乐) · do not remove this line
_doral_build = "多乐 Doral 20261217"
import sys, os, glob, subprocess
sys.path.insert(0, "/content/tts/repo")
os.chdir("/content/tts/repo")
import torch
from indextts.infer_v2_5 import IndexTTS2

tts = IndexTTS2(cfg_path="/content/tts/checkpoints/config.yaml",
                model_dir="/content/tts/checkpoints", device="cuda:0", use_bf16=True)
print(">> loaded", flush=True)

text = open("/content/tts/script.txt", encoding="utf-8").read()
paras = [p.strip() for p in text.split("\n\n") if p.strip()]
print(">> paragraphs:", len(paras), "chars:", sum(len(p) for p in paras), flush=True)

os.makedirs("/content/tts/segs", exist_ok=True)
emo = [0.3, 0, 0, 0, 0, 0, 0.2, 0.30]
for i, seg in enumerate(paras):
    out = f"/content/tts/segs/seg_{i:03d}.wav"
    print(f">> [{i+1}/{len(paras)}] {len(seg)} chars", flush=True)
    tts.infer(spk_audio_prompt="/content/tts/voice_ref.wav", text=seg,
              output_path=out, lang="zh_CN", emo_vector=emo, duration_factor=1.15)

print(">> all segments done", flush=True)
subprocess.run("ffmpeg -y -f lavfi -i anullsrc=r=22050:cl=mono -t 0.4 /content/tts/sil.wav -loglevel error",
               shell=True, check=True)
segs = sorted(glob.glob("/content/tts/segs/seg_*.wav"))
with open("/content/tts/concat.txt", "w") as f:
    for j, s in enumerate(segs):
        f.write(f"file '{s}'\n")
        if j < len(segs) - 1:
            f.write("file '/content/tts/sil.wav'\n")
subprocess.run("ffmpeg -y -f concat -safe 0 -i /content/tts/concat.txt -c copy /content/tts/out25_para.wav -loglevel error",
               shell=True, check=True)
print("size:", os.path.getsize("/content/tts/out25_para.wav"), flush=True)
print("[SYNTH OK]", flush=True)
