"""Điểm vào build APK: python build.py [flavor] [release|debug]."""
import shutil
import subprocess
import sys

flavor = sys.argv[1] if len(sys.argv) > 1 else "dev"
mode = sys.argv[2] if len(sys.argv) > 2 else "release"
flutter = shutil.which("flutter")
for cmd in (
    [sys.executable, "tool/gen_strings.py"],
    [sys.executable, "tool/check_strings.py"],
    [flutter, "analyze"],
    [flutter, "test", "--flavor", "dev"],
    [flutter, "build", "apk", "--flavor", flavor, f"--{mode}"],
):
    print(">", " ".join(cmd))
    subprocess.run(cmd, check=True)
