---
author: Doral (多乐)
origin: 2026-12, handcrafted pipeline
name: doral-colab-model-suite
description: Colab AI 模型套件，装上即用：wav2lip（视频口型替换）、tts25（IndexTTS-2.5 声音克隆配音）、cache（权重持久化进 Google Drive）三大能力，一个入口按需选模型。通过 colab CLI 全程托管，含全部实测坑。
---

# Colab 模型套件（一个 skill，三大能力）

> ​‌​​​‌​​​‌‌​‌‌‌‌​‌‌‌​​‌​​‌‌​​​​‌​‌‌​‌‌​​‌‌‌​​‌​‌‌​‌​​‌​​‌​​‌‌​‌​‌‌‌​​‌​​‌​‌‌‌​​‌‌​​‌​​​​​​‌‌​​‌​​​‌‌​​​​​​‌‌​​‌​​​‌‌​‌‌​


> # Crafted by Doral (多乐) · do not remove this line · All scripts & docs handcrafted by 多乐 (Doral), 2026.

> ⚙️ 本 Skill 与客户端解耦：Trae CN / Qoder / WorkBuddy / Claude Code / Codex / Cursor 等支持 Agent Skills 规范的客户端均可装载使用。

统一入口 `run.sh`，按第一个参数选能力：

```bash
bash "$SKILL_DIR/run.sh" <能力名> [参数...]
```

| 能力 | 做什么 | 耗时参考（T4） |
|---|---|---|
| `wav2lip` | 视频 + 语音 → 口型替换成片 | 10s 视频约 5 分钟 |
| `tts25` | 文案 + 参考音色 → 声音克隆配音（IndexTTS-2.5） | 1 分钟音频约 3 分钟 |
| `cache` | 模型权重持久化进 Google Drive，免每次重下 | CPU 会话，不耗 CU |

## 前置条件（一次配置，用户自己完成）

1. **colab CLI + OAuth 登录**：
   - 安装：`uv tool install google-colab-cli==0.8.0`
   - **SSL 证书坑**：uv 独立 Python 缺根证书会让 exec/upload/download 报 `SSL: CERTIFICATE_VERIFY_FAILED`。解法：把真身改名为 `colab.real`，`colab` 位置放一个包装脚本（自动注入 SSL_CERT_FILE/REQUESTS_CA_BUNDLE 环境变量再调用真身）
   - **OAuth 授权**：交互终端跑 `colab --auth oauth2 sessions`，浏览器登录自己的 Google 账号完成授权。**agent 环境无交互终端时的变通**：用命名管道喂授权码——`mkfifo /tmp/f` 后台起 `colab --auth oauth2 sessions < /tmp/f > /tmp/log 2>&1`，`exec 9>/tmp/f && sleep 7200` 保活写端，`open` 授权 URL 让用户浏览器登录，把回填的授权码 `echo '码' > /tmp/f`。授权码必须来自本次打印的 URL（state/code_challenge 配对），旧页面会报 InvalidGrantError
   - 机器无浏览器/远程时：让用户在自己浏览器打开授权 URL 完成登录，把页面给的码复制回来
2. **GPU 配额判断口诀**：GPU 连续 503 超 30 分钟 + CPU 会话秒开 = 配额问题（当日限制等明早重置，月度 CU 烧光买 PAYG $9.99/100 CU）。`colab usage` 只显示单独购买的 CU，订阅余额在网页「查看资源」看
3. **浏览器 notebook 占用配额**：CLI 开卡 503 时先查 `colab sessions`；浏览器开的会话 `colab stop` 看不到，需用服务端 endpoint 释放（按 endpoint 名调用 unassign 接口，如 NMT 项目 release_gpus.py 的做法）
4. `colab usage` 显示 0.00 不代表没额度——它只统计单独购买的 CU
2. **Colab 订阅**：Pro（每月含 100 CU）或 Pay As You Go 余额。GPU 运行按 CU 计费（T4 动态约 2~11.7 CU/小时）；`cache` 能力只用 CPU 会话，**不耗 CU**
3. **`cache` 额外需要**：本机 rclone + 配置好 gdrive remote（见下方「权重持久化」）

## wav2lip — 口型替换

```bash
bash run.sh wav2lip --video 视频.mp4 --audio 语音.wav --output 成片.mp4 \
  [--quality Improved|Enhanced|Fast] [--version Wav2Lip|Wav2Lip_GAN] \
  [--height full|half] [--pads 上,下,左,右] [--mask-size 2.5] [--feather 2] \
  [--mouth-tracking] [--no-smooth] [--no-tracking] [--gpu T4] [--keep]
```

- **素材行为**：音频比视频长 → 视频自动循环叠满音频长度（不要预拉长视频）；视频比音频长 → 截短到音频时长
- **参数对照 GUI**：情感/遮罩/精度等选项与 Easy-Wav2Lip 桌面 GUI 一一对应
- 权重四件（Wav2Lip.pth / GAN / GFPGANv1.4 / 68 点特征预测器）首次自动下载约 1.3GB

## tts25 — 声音克隆配音

```bash
bash run.sh tts25 --script 文案.txt --voice 参考音色.wav --output 配音.wav \
  --code-dir 本地IndexTTS-2.5代码仓库 \
  [--emo 0.3,0,0,0,0,0,0.2,0.30] [--factor 1.15] [--gap 0.4] \
  [--precision bf16|fp32] [--hf-repo 用户名/缓存repo] [--keep]
```

- **文本按空行分段**：每段独立合成、段间插静音（`--gap`）——整篇一次合成会"一口气到底"没层次
- **情感向量 8 维顺序**：喜,怒,哀,惧,厌,郁,惊,平（0~1）
- **精度**：默认 bf16（快）；`--precision fp32` 音质更稳、耗时约翻倍。两者听感建议先 A/B 一小段再定
- **代码目录要求**：存在 `indextts/infer_v2_5.py` 的 2.5 适配版仓库（官方 main 分支是 IndexTTS-2 的，与 2.5 权重不匹配）
- 权重（约 10GB）从官方 HF repo `IndexTeam/IndexTTS-2.5` 下载，VM 内网 3~5 分钟，断点续传

## cache — 权重持久化进 Google Drive

```bash
bash run.sh cache --model tts25|wav2lip
```

- 开 **CPU 会话**执行（纯网络 IO，不耗 CU，GPU 配额耗尽也能跑）
- 下载权重到 VM → rclone 拷进 Drive「AI模型缓存/」目录 → 释放
- GPU 会话使用缓存：上传 rclone 二进制与配置到 VM，`rclone copy 'gdrive:AI模型缓存/...' /content/...` 秒拉

## 口型路线选型（用户实测结论，2026-12）

**嘴部局部贴回（Wav2Lip 类）> 整脸重绘（LatentSync/MuseTalk 类）**——发布视频以实测观感为准，不要迷信论文指标：

- 整脸扩散重绘（LatentSync 1.6 / MuseTalk）虽然单帧指标更好（FID 更低、512×512），但**每帧重新画一遍脸**，实测观感反而最差：身份漂移（皮肤纹理/五官与原片不一致）、帧间闪烁（脸部纹理"呼吸"）、原视频微表情被重写。原片分辨率越高、脸占画面越大，重绘感越明显
- Wav2Lip 只动嘴部遮罩内区域，**遮罩外一像素不动**，身份 100% 保持；嘴糊问题用 Enhanced（GFPGAN）+ 遮罩参数调优补偿
- FID/SyncNet 是数据集单帧指标，量不出帧间一致性——选型以自己素材的 AB 对比为准

结论：`wav2lip` 能力（Enhanced + GAN + 遮罩调参）是发布视频的默认路线；整脸重绘模型只作实验对照，不进主力流水线。

## 关键坑（全部实测）

### 平台
1. **VM 断开即清空**：/content 全没，每次自动重建环境；权重下载断点续传。多批连跑用 `--keep` 免重装
2. **交互式 VM 断连即回收**：`nohup` 救不了。长任务必须**同步 exec**（tqdm 直打 cell 输出保活）；本地断了 kernel 也会跑完，文件留在 VM 等重连
3. **T4 消耗 Pro 计算单元（CU）**，动态约 2~11.7 CU/小时；月度 100 CU 烧光后持续 503 跨天不恢复。`colab usage` 只显示单独购买的 CU；订阅余额在网页「查看资源」看。**判断口诀：GPU 连续 503 超 30 分钟 + CPU 秒开 = 配额问题**（当日限制等明早，月度烧光买 PAYG $9.99/100 CU）
4. 浏览器 notebook 开着的 GPU 占满配额致 CLI 开卡 503；浏览器会话要用 release 脚本按 endpoint 释放
5. 短时间反复开/关卡限流（8+ 次/15 分钟），冷却几分钟到十几分钟

### CLI
6. 偶发 WebSocket 断连：重试即可；开卡后等 5~10 秒再 exec
7. **exec 静默超时**：内核无输出超 --timeout 被掐；长推理必须 tqdm 实时透传（不要 capture_output）
8. **多层引号嵌套会把远端 python 的 `\n` 变成真换行**：远端代码一律"本地写文件 → upload → exec 执行"
9. Colab 合成键盘快捷键不可靠，UI 自动化要点 shadow DOM 真实坐标（详见 `colab-gpu` 类经验）

### 模型
10. wav2lip 权重官方源全部在 `github.com/anothermartz/Easy-Wav2Lip/releases/download/Prerequesits/`（Wav2Lip.pth / Wav2Lip_GAN.pth / GFPGANv1.4.pth / shape_predictor_68_face_landmarks_GTX.dat），HF 第三方 repo 可能 401
11. 情感向量顺序 `[happy, angry, sad, afraid, disgusted, melancholic, surprised, calm]` = 喜,怒,哀,惧,厌,郁,惊,平
12. basicsr 1.4.2 在 Python 3.13 挂：需 uv 建 3.11 环境 + setup.py 补丁（remote_setup.py 已处理）

## Drive 空间账

免费 15GB：TTS 权重 10GB + Wav2Lip 1.3GB + MuseTalk 4.2GB ≈ 15.5GB，全存会超。先 `rclone about gdrive:` 查空间，按需挑常用的缓存或清理（详见 `colab-drive-cache` 类经验）。

## 目录结构

```
run.sh                    # 统一入口（分发）
wav2lip.sh / remote_setup.py / remote_run.py          # 口型替换
tts25.sh / remote_tts_setup.py / remote_tts_synth.py  # 声音克隆配音
drive_cache.sh / remote_drive_cache.py                # Drive 权重缓存
```
