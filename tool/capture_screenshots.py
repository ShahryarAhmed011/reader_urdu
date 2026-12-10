"""Takes a picture of every screen in the app and saves them in screenshots/.

Runs integration_test/screenshots_test.dart on a simulator. The test walks
through the app the way a child would (the intro, the age question, what to
learn, the home screen on every level, a word, a sentence, a letter, a
number, Grown-ups and the privacy policy) and saves each screen as it goes,
numbered in that order. The old pictures in screenshots/ are replaced only
when the whole run succeeds; after a failed run they are left as they were.

    python3 tool/capture_screenshots.py <simulator id>

`xcrun simctl list devices booted` shows the ids of running simulators.
"""
import os
import re
import shutil
import subprocess
import sys

MARKER = re.compile(r"@@SHOT (\S+) (.+?)@@")
DONE = re.compile(r"@@SHOTS DONE (\d+)@@")


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    device = sys.argv[1]
    out = os.path.abspath("screenshots")
    # New pictures go to a staging folder first.
    staging = os.path.join(out, ".new")
    shutil.rmtree(staging, ignore_errors=True)
    os.makedirs(staging)

    command = [
        "flutter", "test", "integration_test/screenshots_test.dart",
        "-d", device, f"--dart-define=SHOTS_DIR={staging}",
    ]
    saved, expected = [], None
    run = subprocess.Popen(command, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, text=True, bufsize=1)
    for line in run.stdout:
        sys.stdout.write(line)
        sys.stdout.flush()
        done = DONE.search(line)
        if done:
            expected = int(done.group(1))
        found = MARKER.search(line)
        if not found:
            continue
        name, path = found.group(1), found.group(2)
        target = os.path.join(staging, name + ".png")
        # If the app could not write into the project, it saved the picture
        # in its own folder: copy it across.
        if os.path.abspath(path) != target and os.path.exists(path):
            shutil.copyfile(path, target)
        saved.append(name)
    code = run.wait()

    complete = code == 0 and expected == len(saved) and all(
        os.path.exists(os.path.join(staging, n + ".png")) for n in saved)
    if not complete:
        shutil.rmtree(staging, ignore_errors=True)
        print(f"\nThe run did not finish ({len(saved)} pictures taken); "
              f"the previous screenshots in {out} are unchanged.")
        sys.exit(code or 1)
    for name in os.listdir(out):
        if name.endswith(".png"):
            os.remove(os.path.join(out, name))
    for name in saved:
        shutil.move(os.path.join(staging, name + ".png"),
                    os.path.join(out, name + ".png"))
    shutil.rmtree(staging, ignore_errors=True)
    print(f"\n{len(saved)} screenshots in {out}")


if __name__ == "__main__":
    main()
