#!/usr/bin/env python3
# Copyright (c) 2026 Doral · MIT · github.com/Doral2026/Doral-colab-model-suite
__author__ = "Doral"
# Crafted by Doral (多乐) · do not remove this line · build 20261217
_doral_build = "多乐 Doral 20261217"
"""在 Colab VM 上安装 Easy-Wav2Lip 并写入 config.ini。由 `colab exec --file` 在 kernel 中执行。"""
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
QUALITY = _payload.get("quality", "Improved")


def sh(cmd, **kw):
    print(f"[SETUP] $ {cmd}", flush=True)
    r = subprocess.run(cmd, shell=True, **kw)
    if r.returncode != 0:
        raise RuntimeError(f"命令失败(rc={r.returncode}): {cmd}")
    return r


def pip(*args):
    """每个参数一个包名；'a b c' 会被拆开。"""
    pkgs = [p for a in args for p in a.split()]
    r = subprocess.run([sys.executable, "-m", "pip", "install", "--no-build-isolation", *pkgs],
                       capture_output=True, text=True)
    print(f"[SETUP] pip {pkgs} -> rc={r.returncode}", flush=True)
    if r.returncode != 0:
        print(r.stderr[-1500:], flush=True)
    return r.returncode


def install_basicsr():
    """basicsr 1.4.2 的 setup.py 在 Python 3.13 上挂（exec+locals 行为变更），拆包补丁后安装。"""
    import requests, tarfile
    d = "/tmp/bsr"
    os.makedirs(d, exist_ok=True)
    os.chdir(d)
    if not os.path.exists("basicsr-1.4.2/setup.py"):
        open("bsr.tar.gz", "wb").write(requests.get(
            "https://files.pythonhosted.org/packages/source/b/basicsr/basicsr-1.4.2.tar.gz",
            timeout=120).content)
        tarfile.open("bsr.tar.gz").extractall(".")
    os.chdir("basicsr-1.4.2")
    setup = open("setup.py", encoding="utf-8").read()
    if "version=get_version()," in setup:
        setup = setup.replace("version=get_version(),", 'version="1.4.2",')
        open("setup.py", "w", encoding="utf-8").write(setup)
    rc = pip("--no-deps", ".")
    os.chdir(REPO)  # 装完必须切回，否则 kernel 的 sys.path(cwd) 会遮蔽 dist-packages
    return rc


def main():
    import torch
    if not torch.cuda.is_available():
        raise RuntimeError("运行时没有 GPU")
    print(f"[SETUP] GPU={torch.cuda.get_device_name(0)}", flush=True)

    os.makedirs(WORK, exist_ok=True)
    os.chdir(WORK)
    if not os.path.exists(REPO):
        sh("git clone --depth 1 https://github.com/anothermartz/Easy-Wav2Lip.git")
    os.chdir(REPO)
    os.makedirs("face_alignment", exist_ok=True)
    os.makedirs("temp", exist_ok=True)

    # 依赖：Colab 自带 torch/moviepy/ffmpeg；各包独立安装防连坐
    pip("batch_face")
    pip("dlib")
    if install_basicsr() != 0:
        raise RuntimeError("basicsr 安装失败")
    pip("addict", "future", "lmdb", "scikit-image", "tqdm", "yapf")  # basicsr --no-deps 的缺口
    # install.py 会经 enhance.py 间接 import gfpgan，任何画质都必须装
    if pip("gfpgan") != 0:
        raise RuntimeError("gfpgan 安装失败")

    # basicsr 与新版 torchvision 的兼容补丁。注意不能用 import 定位——
    # unpatched 的 basicsr 一 import 就炸，必须用 find_spec（不执行模块）
    import importlib.util
    spec = importlib.util.find_spec("basicsr")
    if spec and spec.origin:
        pkg_dir = os.path.dirname(spec.origin)
        dst = os.path.join(pkg_dir, "data", "degradations.py")
        sh(f"cp degradations.py '{dst}'")
    else:
        raise RuntimeError("找不到 basicsr 包位置")

    # 权重：Wav2Lip.pth + GAN + GFPGANv1.4 + 68 点特征预测器（约 1.2GB，GitHub releases）
    sh(f"{sys.executable} install.py")

    # config.ini：仓库模板 + 本任务参数（补 preview_input 键，Colab 下 run.py 必读）
    import configparser
    cp = configparser.ConfigParser()
    cp.read("config.ini", encoding="utf-8")
    pads = _payload.get("pads", [0, 0, 0, 0])
    cp["OPTIONS"]["video_file"] = os.path.join(WORK, VIDEO)
    cp["OPTIONS"]["vocal_file"] = os.path.join(WORK, AUDIO) if AUDIO else ""
    cp["OPTIONS"]["quality"] = QUALITY
    cp["OPTIONS"]["output_height"] = "half resolution" if _payload.get("height", "full") == "half" else "full resolution"
    cp["OPTIONS"]["wav2lip_version"] = _payload.get("wav2lip_version", "Wav2Lip")
    cp["OPTIONS"]["use_previous_tracking_data"] = str(bool(_payload.get("tracking", True)))
    cp["OPTIONS"]["nosmooth"] = str(bool(_payload.get("nosmooth", True)))
    cp["PADDING"]["u"] = str(pads[0])
    cp["PADDING"]["d"] = str(pads[1])
    cp["PADDING"]["l"] = str(pads[2])
    cp["PADDING"]["r"] = str(pads[3])
    cp["MASK"]["size"] = str(_payload.get("mask_size", 2.5))
    cp["MASK"]["feathering"] = str(_payload.get("feathering", 2))
    cp["MASK"]["mouth_tracking"] = str(bool(_payload.get("mouth_tracking", False)))
    cp["MASK"]["debug_mask"] = "False"
    cp["OTHER"]["output_suffix"] = "_w2l"
    cp["OTHER"]["preview_settings"] = "False"
    cp["OTHER"]["preview_input"] = "False"
    with open("config.ini", "w", encoding="utf-8") as f:
        cp.write(f)
    print(f"[SETUP] config: quality={QUALITY}, version={cp['OPTIONS']['wav2lip_version']}, "
          f"height={cp['OPTIONS']['output_height']}, pads={pads}, "
          f"mask={cp['MASK']['size']}/{cp['MASK']['feathering']}, mouth={cp['MASK']['mouth_tracking']}, "
          f"video={VIDEO}, audio={AUDIO or '(用视频自带音轨)'}", flush=True)
    print("[W2L SETUP DONE]", flush=True)


main()
