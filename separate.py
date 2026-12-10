#!/usr/bin/env python3
"""人声/伴奏分离 CLI（audio-separator 封装）。

自动规避 macOS + torch>=2.15 的 MPS FFT 崩溃问题（MPS 后端执行 istft 时
抛出 NSInvalidArgumentException），检测到该环境时强制使用 CPU 推理。

用法:
  python separate.py <输入音频> [-o 输出目录] [-f mp3|flac|wav] [-m 模型文件名] [-d 模型目录]
"""
import argparse
import os
import sys


def patch_mps_if_needed():
    import torch
    from functools import wraps

    if sys.platform == "darwin" and torch.backends.mps.is_available():
        def _disable(fn):
            @wraps(fn)  # 保留 __wrapped__，否则 torch._dynamo 导入期崩溃
            def _off(*a, **k):
                return False
            return _off

        torch.backends.mps.is_available = _disable(torch.backends.mps.is_available)
        torch.backends.mps.is_built = _disable(torch.backends.mps.is_built)
        print("[separate] macOS 检测到 MPS 后端，已强制使用 CPU（规避 torch istft 崩溃 bug）")


def main():
    parser = argparse.ArgumentParser(description="基于 UVR MDX-Net 的人声/伴奏分离")
    parser.add_argument("input", help="输入音频文件（mp3/wav/flac 等）")
    parser.add_argument("-o", "--output-dir", default="./sep_output", help="输出目录")
    parser.add_argument("-f", "--format", default="mp3", choices=["mp3", "flac", "wav"], help="输出格式")
    parser.add_argument("-m", "--model", default="UVR-MDX-NET-Inst_HQ_3.onnx", help="模型文件名")
    parser.add_argument("-d", "--model-dir", default=os.environ.get("AUDIO_SEPARATOR_MODEL_DIR", "/tmp/audio-separator-models/"), help="模型缓存目录")
    args = parser.parse_args()

    if not os.path.isfile(args.input):
        sys.exit(f"输入文件不存在: {args.input}")

    patch_mps_if_needed()

    from audio_separator.separator import Separator

    sep = Separator(output_dir=args.output_dir, output_format=args.format, model_file_dir=args.model_dir)
    sep.load_model(args.model)
    sep.separate(args.input)
    print(f"[separate] 完成，输出目录: {os.path.abspath(args.output_dir)}")


if __name__ == "__main__":
    main()
