import argparse, os, sys
from app.utils.ffmpeg_check import ensure_ffmpeg
from app.pipeline.cut_simple import simple_highlight
def main():
    p = argparse.ArgumentParser(prog="sparksnap", description="SparkSnap V3 CLI")
    p.add_argument("-i","--input", required=False, help="Путь к входному видео")
    p.add_argument("-o","--output", default="outputs/highlight.mp4", help="Путь к выходному видео")
    p.add_argument("-d","--duration", type=float, default=9.0, help="Длительность хайлайта, сек")
    args = p.parse_args()
    ensure_ffmpeg()
    in_path = args.input or ".smoke/smoke_v3.mp4"
    if not os.path.exists(in_path):
        print(f"Input not found: {in_path}", file=sys.stderr); sys.exit(2)
    out_path = simple_highlight(in_path, args.output, target_duration=args.duration)
    print(out_path)
if __name__ == "__main__":
    main()
