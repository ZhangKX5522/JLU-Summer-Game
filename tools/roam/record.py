"""Record three real-time gameplay sequences with UI and the game's own sound."""
from pathlib import Path
import argparse
import json
import os
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "qa" / "roam"
DEST = ROOT / "build" / "JLU Campus-实机漫游.mp4"
FPS = 60
# Retain complete actions and remove the tail of the setup ride before Qing Lake.
LENGTHS = {"stone": 1104, "avenue": 2016, "shore": 4080}


def info(path):
    return json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-of", "json", path
    ]))["streams"]


def record(name):
    godot = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
    with (WORK / (name + ".record")).open("w") as log:
        subprocess.run([
            godot, "--path", ROOT / "game", "--resolution", "1920x1080",
            "--audio-driver", "Dummy", "--write-movie", WORK / (name + ".avi"),
            "--fixed-fps", str(FPS), "--disable-vsync", "--quit-after", "6200",
            "--script", Path(__file__).with_name("play.gd").resolve(), "--", "--check", name
        ], stdout=log, stderr=subprocess.STDOUT, check=True, cwd=ROOT)


def trim(name):
    text = (WORK / (name + ".record")).read_text(encoding="utf8")
    match = re.search(rf"^CLIP {name} (\d+) (\d+) .*jumps 0 close 0 score off$", text, re.M)
    if not match or "FAILED" in text:
        raise RuntimeError("Incomplete capture: " + name)
    first, end = map(int, match.groups())
    count = LENGTHS[name]
    # Leave the avenue before the close tree at its far junction.
    start = first + 33 if name == "avenue" else end - count
    if start < first or start + count > end:
        raise RuntimeError("Short capture: " + name)
    return start, count


def encode(name):
    source = WORK / (name + ".avi")
    start, count = trim(name)
    v, a = info(source)
    if (v["width"], v["height"], v["avg_frame_rate"], a["sample_rate"], a["channels"]) != (
            1920, 1080, "60/1", "48000", 2) or int(v["nb_frames"]) < start + count:
        raise RuntimeError("Unexpected recording format: " + name)
    # Godot AVI uses full-range JPEG and PCM. Convert once for HD playback.
    vf = "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p"
    if name == "shore":
        vf += f",fade=type=out:start_frame={count-35}:nb_frames=34"
    print(name, start, count, flush=True)
    target = WORK / (name + ".mp4")
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-ss", f"{start/FPS:.9f}", "-i", source,
        "-an", "-frames:v", str(count), "-vf", vf, "-filter_threads", "2",
        "-c:v", "libx264", "-preset", "fast", "-crf", "17", "-threads", "6",
        "-maxrate", "28M", "-bufsize", "42M", "-colorspace", "bt709",
        "-color_trc", "bt709", "-color_primaries", "bt709", "-video_track_timescale", "60000",
        target
    ], check=True)
    if int(info(target)[0]["nb_frames"]) != count:
        raise RuntimeError("Video length mismatch: " + name)


def assemble():
    files = WORK / "takes.ffconcat"
    files.write_text("ffconcat version 1.0\n" + "".join(
        f"file '{s}.mp4'\nduration {n/FPS:.6f}\n" for s, n in LENGTHS.items()
    ), encoding="ascii")
    args = ["ffmpeg", "-v", "error", "-y", "-f", "concat", "-i", files]
    filters = []
    for i, name in enumerate(LENGTHS, 1):
        args.extend(["-i", WORK / (name + ".avi")])
        start, n = trim(name)
        first = start * 48000 // FPS
        last = (start + n) * 48000 // FPS
        fin = .16 if i == 1 else .022
        fout = .65 if i == 3 else .022
        filters.append(f"[{i}:a]atrim=start_sample={first}:end_sample={last},asetpts=PTS-STARTPTS,"
                       f"afade=t=in:d={fin},afade=t=out:st={n/FPS-fout}:d={fout}[a{i}]")
    filters.append("[a1][a2][a3]concat=n=3:v=0:a=1,volume=8dB[audio]")
    tmp = DEST.with_suffix(".part.mp4")
    subprocess.run(args + [
        "-filter_complex", ";".join(filters), "-map", "0:v", "-map", "[audio]",
        "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-map_metadata", "-1",
        "-video_track_timescale", "60000", "-movflags", "+faststart", tmp
    ], check=True)
    video, audio = info(tmp)
    if (int(video["nb_frames"]) != FPS*120 or video["avg_frame_rate"] != "60/1"
            or abs(float(audio["duration"]) - 120) > 1/FPS):
        raise RuntimeError("Unexpected movie duration")
    tmp.replace(DEST)
    print(DEST)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reuse", action="store_true", help="use existing Godot recordings")
    parser.add_argument("--only", choices=LENGTHS, help="record/encode one shot without joining")
    parser.add_argument("--assemble-only", action="store_true", help="join previously encoded clips")
    options = parser.parse_args()
    WORK.mkdir(parents=True, exist_ok=True)
    DEST.parent.mkdir(parents=True, exist_ok=True)
    if not options.assemble_only:
        for shot in ([options.only] if options.only else LENGTHS):
            if not options.reuse:
                record(shot)
            encode(shot)
    if not options.only:
        assemble()
