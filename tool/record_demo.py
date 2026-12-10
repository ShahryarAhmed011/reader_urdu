"""Records the demo video with sound: the app touring itself on a simulator
(integration_test/demo_test.dart), with the voice, letter sounds and music.

The simulator's own recording has no sound, so this records the picture with
`xcrun simctl io recordVideo`, the Mac's sound with a small helper app
(tool/record_demo/AudioRecorder.swift), and joins them into one landscape
video:

    python3 tool/record_demo.py <simulator id>

The video is saved as videos/reader_demo.mp4. The times of the tour's steps
go in build/recorder/take/marks.json. Then run tool/make_store_video.py: it
cuts the short store video from the same take, and makes reader_demo.mp4
again the right way up (the simulator may turn the app onto either side) and
without the phone's camera cut-out. The first time, macOS asks for
permission for "ReaderAudioRecorder": turn it on in System Settings >
Privacy & Security > Screen & System Audio Recording, then run this again.
It hears everything the Mac plays, so keep other sounds off while it records.
"""
import json
import os
import plistlib
import re
import signal
import subprocess
import sys
import time

ROOT = os.getcwd()
SOURCE = os.path.join(ROOT, "tool", "record_demo")
TOOLS = os.path.join(ROOT, "build", "recorder")
APP = os.path.join(TOOLS, "ReaderAudioRecorder.app")
RECORDER = os.path.join(APP, "Contents", "MacOS", "ReaderAudioRecorder")
MUX = os.path.join(TOOLS, "ReaderMux")
WORK = os.path.join(TOOLS, "take")
FINAL = os.path.join(ROOT, "videos", "reader_demo.mp4")

PERMISSION = """
macOS needs your permission for the sound recorder. In System Settings >
Privacy & Security > Screen & System Audio Recording, turn on
ReaderAudioRecorder, then run this again."""


def newer(source, built):
    return not os.path.exists(built) or os.path.getmtime(source) > os.path.getmtime(built)


def build():
    """Builds the helpers when their source has changed. Rebuilding the
    recorder changes its signature, and macOS then asks for permission
    again, so it is only rebuilt when it must be."""
    recorder_source = os.path.join(SOURCE, "AudioRecorder.swift")
    if newer(recorder_source, RECORDER):
        os.makedirs(os.path.dirname(RECORDER), exist_ok=True)
        subprocess.run(["swiftc", "-O", "-parse-as-library", recorder_source,
                        "-o", RECORDER], check=True)
        with open(os.path.join(APP, "Contents", "Info.plist"), "wb") as f:
            plistlib.dump({
                "CFBundleIdentifier": "com.reader.audiorecorder",
                "CFBundleName": "ReaderAudioRecorder",
                "CFBundleExecutable": "ReaderAudioRecorder",
                "CFBundlePackageType": "APPL",
                "CFBundleVersion": "1",
                "LSUIElement": True,
                "LSMinimumSystemVersion": "15.0",
            }, f)
        subprocess.run(["codesign", "--force", "--sign", "-", APP], check=True)
    mux_source = os.path.join(SOURCE, "Mux.swift")
    if newer(mux_source, MUX):
        os.makedirs(TOOLS, exist_ok=True)
        subprocess.run(["swiftc", "-O", "-parse-as-library", mux_source,
                        "-o", MUX], check=True)


def status_lines(path):
    try:
        with open(path) as f:
            return f.read().splitlines()
    except FileNotFoundError:
        return []


def recorder_running():
    return subprocess.run(["pgrep", "-f", RECORDER],
                          capture_output=True).returncode == 0


def start_sound(sound, status):
    for path in (sound, status):
        if os.path.exists(path):
            os.remove(path)
    subprocess.run(["open", "-n", "-g", APP, "--args", sound, status], check=True)
    end = time.time() + 20
    while time.time() < end:
        lines = status_lines(status)
        if "permission-needed" in lines:
            sys.exit(PERMISSION)
        errors = [l for l in lines if l.startswith("error")]
        if errors:
            sys.exit("The sound recorder failed: " + errors[0])
        if "capturing" in lines:
            return
        time.sleep(0.1)
    sys.exit("The sound recorder did not start.")


def stop_sound(status):
    subprocess.run(["pkill", "-INT", "-f", RECORDER])
    end = time.time() + 30
    while time.time() < end and recorder_running():
        time.sleep(0.2)
    return status_lines(status)


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    device = sys.argv[1]
    # The sound recorder needs the display awake: wake it and keep it awake
    # until this script ends.
    subprocess.Popen(["caffeinate", "-d", "-u", "-w", str(os.getpid())])
    time.sleep(2)
    build()
    os.makedirs(WORK, exist_ok=True)
    os.makedirs(os.path.dirname(FINAL), exist_ok=True)
    picture = os.path.join(WORK, "picture.mp4")
    sound = os.path.join(WORK, "sound.m4a")
    status = os.path.join(WORK, "sound.status")

    # Check the permission before the long build.
    start_sound(sound, status)
    stop_sound(status)

    subprocess.run(["open", "-a", "Simulator"])
    test = subprocess.Popen(
        ["flutter", "test", "integration_test/demo_test.dart", "-d", device],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
    video, video_start, tour_start, tour_end = None, None, None, None
    marks = {}
    for line in test.stdout:
        sys.stdout.write(line)
        sys.stdout.flush()
        # A step of the tour, with the simulator's clock (the Mac's own).
        step = re.search(r"MARK (\w+) (\d+)", line)
        if step:
            marks[step.group(1)] = int(step.group(2)) / 1000
        # The tour is over: after this the simulator shows "Test finished.".
        if tour_end is None and ("All tests passed" in line or "Some tests failed" in line):
            tour_end = time.time()
        # The tour itself begins: the video is trimmed to start just before.
        if video is not None and tour_start is None and "a tour of Reader" in line:
            tour_start = time.time()
        # Recording starts once the app is built, before it opens.
        if video is None and ("Xcode build done" in line or "a tour of Reader" in line):
            start_sound(sound, status)
            video = subprocess.Popen(
                ["xcrun", "simctl", "io", device, "recordVideo",
                 "--codec=h264", "--mask=ignored", "--force", picture],
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                bufsize=1)
            for video_line in video.stdout:
                if "Recording started" in video_line:
                    video_start = time.time()
                    break
            print(">>> Recording picture and sound", flush=True)
    code = test.wait()

    time.sleep(2)  # hold the last screen for a moment
    if video is not None:
        video.send_signal(signal.SIGINT)
        video.wait()
    lines = stop_sound(status)
    if code != 0 or video_start is None:
        sys.exit("The demo did not finish, so no video was made.")
    first = [l for l in lines if l.startswith("first-sample")]
    if not first:
        sys.exit("No sound was heard, so no video was made: " + " / ".join(lines))
    offset = float(first[0].split()[1]) - video_start
    # Step times and the sound's place, both on the picture's timeline.
    with open(os.path.join(WORK, "marks.json"), "w") as f:
        json.dump({"sound_offset": offset,
                   "marks": {k: round(v - video_start, 3) for k, v in marks.items()}},
                  f, indent=1)
    # From a moment before the app opens, without the phone's home screen
    # while it installs; the joiner then skips the blank launch screen too, so
    # the video starts on the intro.
    trim = max(0.0, (tour_start or video_start) - video_start - 1.5)
    # And it ends on the app, a moment before the simulator's "Test
    # finished." screen.
    end = (tour_end - video_start - 1.0) if tour_end else 1e9
    subprocess.run([MUX, picture, sound, f"{offset:.4f}", FINAL, f"{trim:.3f}",
                    f"{end:.3f}", "--skip-blank"], check=True)
    print(f"\nVideo with sound: {FINAL}")


if __name__ == "__main__":
    main()
