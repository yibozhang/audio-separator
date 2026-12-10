# audio-separator 人声/伴奏分离工具（离线部署包）

基于 [audio-separator](https://github.com/nomadkaraoke/python-audio-separator)（UVR 生态的 Python 分离库）封装的人声/伴奏分离工具安装包，附带本机的依赖环境固化版本与踩坑修复。

## 项目内容

| 文件 | 说明 |
|---|---|
| `install.sh` | 一键安装脚本（创建 venv + 装依赖，默认源失败自动回退阿里云 PyPI 镜像） |
| `requirements.txt` | 顶层依赖锁定版本 |
| `requirements.lock.txt` | 实测环境完整 pip freeze（63 个包，含 torch/onnxruntime 传递依赖） |
| `separate.py` | 分离命令行封装（自动规避 macOS MPS 崩溃，见下文） |

## 环境要求

- macOS / Linux，Python ≥ 3.10（本包实测 Python 3.13.7）
- `ffmpeg` 在 PATH 中（audio-separator 启动时强制检查）
- 模型文件：配套仓库 `uvr-models`（MDX-Net Inst HQ 3，约 64MB）

## 安装

```bash
git clone git@github.com:yibozhang/audio-separator.git
cd audio-separator
bash install.sh         # 默认装到 ~/.venvs/audio-separator，可传参自定义路径
```

## 使用

```bash
VENV=~/.venvs/audio-separator
# 模型目录默认为 /tmp/audio-separator-models，用 uvr-models 仓库 install.sh 安装后
# 可 export AUDIO_SEPARATOR_MODEL_DIR=<模型目录>
$VENV/bin/python separate.py 歌曲.mp3 -o ./sep_output -f mp3
# 输出: *_Instrumental*.mp3（伴奏） 与 *_Vocals*.mp3（人声）
```

## 已知问题与修复（重要）

1. **macOS MPS 后端崩溃**：torch ≥ 2.15 在 Apple Silicon 上用 MPS 执行 `istft` 会抛
   `NSInvalidArgumentException (-[MPSNDArray arrayViewWithShape:strides:] unrecognized selector)`
   导致进程 abort（exit 134）。audio-separator 的 CLI 没有禁用 MPS 的参数，
   `separate.py` 通过 monkey-patch `torch.backends.mps.is_available` 强制 CPU 推理规避。
   注意补丁函数必须用 `functools.wraps` 保留 `__wrapped__` 属性，否则 torch._dynamo 导入期报
   `AttributeError`。
2. **缺失依赖**：audio-separator 0.49.1 的 CPU 安装漏声明 `audioread`，首次运行报
   `ModuleNotFoundError: No module named 'audioread'`，需手动补装（已写入 requirements.txt）。
3. **模型下载被墙**：audio-separator 启动时从 `raw.githubusercontent.com` 拉模型清单，
   国内网络常超时。将 `uvr-models` 仓库的文件预置到模型目录（含 `download_checks.json` 等）
   即可跳过全部在线下载。

## 许可

audio-separator 采用 MIT 协议；UVR 模型版权归 UVR/Anjok07 项目方，仅供学习与合法用途。
