"""Build and test the student independently of the running game."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
GAME = HERE.parent.parent / "game"
TEST = HERE / "test"


def executable(variable, mac_default):
    if variable in os.environ:
        return os.environ[variable]
    return mac_default if Path(mac_default).is_file() else variable.lower()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rebuild", action="store_true", help="Generate and shade the skinned mesh")
    parser.add_argument("--preview", action="store_true", help="Save Godot preview frames in test/")
    parser.add_argument("--weather", action="store_true", help="Render winter and rain outfits")
    parser.add_argument("--details", action="store_true", help="Render two isolated character studies")
    parser.add_argument("--install", action="store_true", help="Install the rebuilt resource after testing")
    options = parser.parse_args()
    if options.install and not options.rebuild:
        parser.error("--install requires --rebuild")
    godot = executable("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
    blender = executable("BLENDER", "/Applications/Blender.app/Contents/MacOS/Blender")
    with tempfile.TemporaryDirectory(dir=HERE) as root:
        stage = Path(root)
        for script in (*TEST.glob("*.gd"), TEST / "project.godot"):
            shutil.copy2(script, stage)
        for folder in ["actor", "street"]:
            shutil.copytree(GAME / folder, stage / folder)

        (stage / "world").mkdir()
        shutil.copy2(GAME / "world/contact.gd", stage / "world")

        def run(*args):
            subprocess.run([godot, "--path", root, *args], check=True)

        if options.rebuild:
            import model
            raw = stage / "hero.bin"
            model.output(raw)
            subprocess.run([blender, "-b", "--factory-startup", "--python-exit-code", "1",
                            "-P", str(HERE / "shade.py"), "--", str(raw)], check=True)
            run("--headless", "--script", "res://compile.gd")
        run("--headless", "--script", "res://smoke.gd")
        run("--headless", "--script", "res://support.gd")
        if options.details:
            for scene, size, name in [("detail", "1510x682", "detail"), ("poses", "1450x660", "final")]:
                run("--resolution", size, "--script", "res://" + scene + ".gd")
                shutil.copy2(stage / (name + ".png"), TEST)
        if options.weather:
            for name in ("winter", "rain"):
                run("--resolution", "1180x536", "--audio-driver", "Dummy",
                    "--script", "res://poses.gd", "--", "--" + name)
                shutil.copy2(stage / "final.png", TEST / (name + ".png"))
        if options.preview:
            run("--headless", "--import")
            for scene, size in [("preview", "1030x730"), ("contact", "1300x662")]:
                run("--resolution", size, "--script", "res://" + scene + ".gd")
            for image in stage.glob("frame_*.png"):
                shutil.copy2(image, TEST)
        if options.install:
            shutil.copy2(stage / "actor/student.res", GAME / "actor/student.res")


if __name__ == "__main__":
    main()
