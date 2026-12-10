#!/usr/bin/env bash
# audio-separator 一键安装脚本（macOS / Linux）
# 用法: ./install.sh [虚拟环境路径]   默认安装到 ~/.venvs/audio-separator
set -euo pipefail

VENV_DIR="${1:-$HOME/.venvs/audio-separator}"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
MIRROR="https://mirrors.aliyun.com/pypi/simple/"

echo "==> 检查 Python 版本（需要 >= 3.10）"
PYTHON_BIN="${PYTHON_BIN:-python3}"
"$PYTHON_BIN" - <<'EOF'
import sys
if sys.version_info < (3, 10):
    sys.exit(f"Python 版本过低: {sys.version.split()[0]}，请安装 Python 3.10+")
EOF

echo "==> 检查 ffmpeg（audio-separator 依赖 PATH 中的 ffmpeg）"
if ! command -v ffmpeg >/dev/null 2>&1; then
  if [ -x "$HOME/ffmpeg/ffmpeg" ]; then
    export PATH="$HOME/ffmpeg:$PATH"
    echo "    未在全局 PATH 找到 ffmpeg，使用 ~/ffmpeg/ 目录（后续运行前请先 export PATH=\"\$HOME/ffmpeg:\$PATH\"）"
  else
    echo "    [警告] 未找到 ffmpeg。macOS 可执行 'brew install ffmpeg'，"
    echo "           或从 https://www.osxexperts.net / evermeet.cx 下载静态包解压到 ~/ffmpeg/"
  fi
else
  echo "    ffmpeg: $(command -v ffmpeg)"
fi

echo "==> 创建虚拟环境: $VENV_DIR"
mkdir -p "$(dirname "$VENV_DIR")"
"$PYTHON_BIN" -m venv "$VENV_DIR"

echo "==> 安装依赖（默认源失败时回退阿里云镜像）"
"$VENV_DIR/bin/pip" install --upgrade pip
if ! "$VENV_DIR/bin/pip" install -r "$REPO_DIR/requirements.txt"; then
  echo "    默认源失败，改用国内镜像重试: $MIRROR"
  "$VENV_DIR/bin/pip" install -i "$MIRROR" -r "$REPO_DIR/requirements.txt"
fi

echo "==> 复制使用脚本"
cp "$REPO_DIR/separate.py" "$VENV_DIR/bin/separate.py"
chmod +x "$VENV_DIR/bin/separate.py"

echo ""
echo "安装完成 ✅"
echo "下一步："
echo "  1. 安装伴奏模型（见配套的 uvr-models 仓库）"
echo "  2. 运行分离:  $VENV_DIR/bin/python $REPO_DIR/separate.py 你的歌曲.mp3 -o 输出目录"
