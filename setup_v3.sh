#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$HOME/sparksnap-v3"
PY_BIN="python3"

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

# системные пакеты (если уже стоят — ок)
apt-get update -y
apt-get install -y ffmpeg python3-venv python3-pip git

# git репо
[ -d .git ] || git init
git config user.email "you@example.com" || true
git config user.name "SparkSnap" || true
git checkout -B main || true

# venv
"$PY_BIN" -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip wheel setuptools
pip install "moviepy==1.0.3" "imageio-ffmpeg>=0.4.7" "numpy>=1.26.0"

# структура проекта
mkdir -p app/{pipeline,utils} data outputs .smoke

# файлы
cat > app/__init__.py << 'PY'
__all__ = []
PY

cat > app/utils/ffmpeg_check.py << 'PY'
import shutil
def ensure_ffmpeg():
    for bin_name in ("ffmpeg", "ffprobe"):
        if shutil.which(bin_name) is None:
            raise RuntimeError(f"{bin_name} not found. Install ffmpeg.")
PY

cat > app/pipeline/cut_simple.py << 'PY'
import os
from moviepy.editor import VideoFileClip, concatenate_videoclips
def simple_highlight(in_path: str, out_path: str, target_duration: float = 9.0) -> str:
    if not os.path.exists(in_path):
        raise FileNotFoundError(in_path)
    with VideoFileClip(in_path, audio=False) as clip:
        dur = clip.duration
        if dur is None or dur <= 0:
            raise ValueError("Bad input duration")
        pieces = []
        parts = min(3, max(1, int(target_duration // 3) or 1))
        seg = min(3.0, max(1.0, target_duration / parts))
        for i in range(parts):
            t = (i + 1) * (dur / (parts + 1)) - (seg / 2)
            t = max(0.0, min(float(dur - seg), float(t)))
            pieces.append(clip.subclip(t, t + seg))
        final = concatenate_videoclips(pieces, method="compose")
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        final.write_videofile(out_path, codec="libx264", audio=False, fps=clip.fps or 24, remove_temp=True, logger=None)
        return os.path.abspath(out_path)
PY

cat > smoke_test.py << 'PY'
import os
from moviepy.editor import ColorClip, concatenate_videoclips
w, h, fps = 720, 1280, 24
clip1 = ColorClip(size=(w, h), color=(0, 0, 0), duration=0.5).set_fps(fps)
clip2 = ColorClip(size=(w, h), color=(10, 10, 10), duration=0.5).set_fps(fps)
final = concatenate_videoclips([clip1, clip2])
os.makedirs(".smoke", exist_ok=True)
out_path = ".smoke/smoke_v3.mp4"
final.write_videofile(out_path, codec="libx264", audio=False, fps=fps, remove_temp=True, logger=None)
print(os.path.abspath(out_path))
PY

cat > sparksnap.py << 'PY'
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
PY

cat > Makefile << 'MK'
.PHONY: smoke run fmt clean
smoke:
\tpython smoke_test.py
run:
\tpython sparksnap.py -i .smoke/smoke_v3.mp4 -o outputs/highlight.mp4 -d 9
fmt:
\tpython -m py_compile sparksnap.py app/utils/ffmpeg_check.py app/pipeline/cut_simple.py
clean:
\trm -f outputs/*.mp4 *.log
MK

# оффлайновый pre-commit
mkdir -p .git/hooks
cat > .git/hooks/pre-commit << 'HOOK'
#!/usr/bin/env bash
set -euo pipefail
echo "[pre-commit] Syntax check..."
python -m py_compile sparksnap.py app/utils/ffmpeg_check.py app/pipeline/cut_simple.py
HOOK
chmod +x .git/hooks/pre-commit

# дымовой прогон
python -m py_compile smoke_test.py sparksnap.py app/utils/ffmpeg_check.py app/pipeline/cut_simple.py
python smoke_test.py
make run
ls -lh outputs/highlight.mp4
git add . || true
git commit -m "SparkSnap V3: bootstrap + CLI + smoke" || true
