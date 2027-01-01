#!/usr/bin/env python3
"""Records the App Store preview video on a booted SIMULATOR.

Builds the self-driving demo, fills the simulator with example counters,
records the tour and converts it to what App Store Connect accepts. This
replaces the app's data on that simulator. Needs ffmpeg.

    python3 store/video/make.py <simulator-udid>

Use an iPhone 17 Pro, whose screen is the shape the preview needs.
"""

import signal
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
RAW = ROOT / "build" / "app-preview-raw.mp4"
OUT = HERE / "app-preview.mp4"
BUNDLE = "thexad.counter"
FPS = 30


def run(*args, **kwargs):
    return subprocess.run(args, cwd=ROOT, check=True, **kwargs)


def is_slate(pixel):
    r, g, b = pixel
    return r > 200 and g < 60 and b > 200


def trim_points():
    """The first and last frame of the tour, between the two magenta slates."""
    pixels = run(
        "ffmpeg", "-v", "error", "-i", str(RAW),
        "-vf", f"fps={FPS},crop=iw/2:ih/2,scale=1:1",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-",
        capture_output=True,
    ).stdout
    slate = [is_slate(pixels[i:i + 3]) for i in range(0, len(pixels), 3)]
    first_slate = slate.index(True)
    start = slate.index(False, first_slate)
    end = slate.index(True, start)
    return start, end


def record(udid):
    run("xcrun", "simctl", "terminate", udid, BUNDLE)
    RAW.parent.mkdir(exist_ok=True)
    recorder = subprocess.Popen(
        ["xcrun", "simctl", "io", udid, "recordVideo", "--codec=h264",
         "--force", str(RAW)],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    try:
        time.sleep(2)
        run("xcrun", "simctl", "launch", udid, BUNDLE, capture_output=True)
        time.sleep(45)
    finally:
        recorder.send_signal(signal.SIGINT)
        recorder.wait(timeout=60)


def convert():
    start, end = trim_points()
    seconds = (end - start) / FPS
    if not 15 <= seconds <= 30:
        sys.exit(f"The tour ran {seconds:.1f} s; Apple allows 15 to 30.")
    # A silent stereo track, as the preview specifications describe audio.
    run(
        "ffmpeg", "-v", "error", "-y", "-i", str(RAW),
        "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
        "-vf", f"fps={FPS},trim=start_frame={start}:end_frame={end},"
        "setpts=PTS-STARTPTS,scale=886:-2,crop=886:1920",
        "-c:v", "libx264", "-profile:v", "high", "-level", "4.0",
        "-pix_fmt", "yuv420p", "-b:v", "11M", "-maxrate", "12M",
        "-bufsize", "22M", "-c:a", "aac", "-b:a", "256k", "-shortest",
        "-movflags", "+faststart", str(OUT),
    )
    print(f"Wrote {OUT.relative_to(ROOT)}, {seconds:.1f} s")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    udid = sys.argv[1]
    try:
        run("flutter", "build", "ios", "--simulator", "--debug",
            "-t", "store/video/demo.dart")
        run("xcrun", "simctl", "install", udid,
            "build/ios/iphonesimulator/Runner.app")
        run(sys.executable, "store/seed_screenshots.py", udid)
        record(udid)
        convert()
    finally:
        # Building the demo leaves it set as the Xcode project's entry point.
        # Put the app back, so an archive made in Xcode is the real one.
        run("flutter", "build", "ios", "--config-only", "--release",
            "-t", "lib/main.dart", capture_output=True)


if __name__ == "__main__":
    main()
