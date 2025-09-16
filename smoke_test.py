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
