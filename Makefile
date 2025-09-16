.PHONY: smoke run fmt clean

smoke:
	python smoke_test.py

run:
	python sparksnap.py -i .smoke/smoke_v3.mp4 -o outputs/highlight.mp4 -d 9

fmt:
	python -m py_compile sparksnap.py app/utils/ffmpeg_check.py app/pipeline/cut_simple.py

clean:
	rm -f outputs/*.mp4 *.log
