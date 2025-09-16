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
