"""Makes the app icon for Android and iOS from assets/app_icon.png.

The App Store needs a 1024 x 1024 icon with no transparency, so the picture
is scaled to 1024 (if it is smaller) into tool/app_icon_1024.png, then
flutter_launcher_icons writes every size both platforms need (settings under
`flutter_launcher_icons:` in pubspec.yaml).

    python3 tool/make_app_icon.py

The same assets/app_icon.png (512 x 512) is the icon to upload to Google
Play.
"""
import subprocess
import sys

from PIL import Image

SOURCE = "assets/app_icon.png"
TARGET = "tool/app_icon_1024.png"


def main():
    icon = Image.open(SOURCE).convert("RGBA")
    if icon.getchannel("A").getextrema()[0] < 255:
        sys.exit(f"{SOURCE} has transparent parts; app icons must be opaque.")
    if icon.size != (1024, 1024):
        icon = icon.resize((1024, 1024), Image.LANCZOS)
    icon.convert("RGB").save(TARGET)
    print(f"Wrote {TARGET}")
    subprocess.run(["dart", "run", "flutter_launcher_icons"], check=True)


if __name__ == "__main__":
    main()
