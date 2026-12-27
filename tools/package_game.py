"""Build with Godot 4.7.2 and its extracted release templates."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import zipfile
import webbrowser

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "builds"
NAME = "DictatorPoof"
LICENSE_SCRIPT = """extends SceneTree
func _initialize():
    print(Engine.get_license_text())
    print(Engine.get_copyright_info())
    for license_name in Engine.get_license_info():
        print(license_name)
        print(Engine.get_license_info()[license_name])
    quit()
"""
PRESET = """[preset.0]
name="Offline"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path=""
script_export_mode=1

[preset.0.options]
binary_format/architecture="x86_64"
application/modify_resources=false
"""


def build(godot, templates):
    OUT.mkdir(exist_ok=True)
    (OUT / ".gdignore").touch()
    with tempfile.TemporaryDirectory(dir=OUT) as temp:
        work = Path(temp)
        src = work / "source"
        src.mkdir()
        env = dict(os.environ, APPDATA=str(work / "appdata"), LOCALAPPDATA=str(work / "local"))

        def run(*args):
            proc = subprocess.run([godot, "--headless", "--path", src, *args],
                                  env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                  encoding="utf-8", errors="replace", timeout=180)
            if proc.returncode or "ERROR:" in proc.stdout:
                raise RuntimeError("\n".join(line for line in proc.stdout.splitlines() if "ERROR" in line) or proc.stdout[-1000:])
            return proc.stdout

        for directory in ("scripts", "scenes", "assets"):
            shutil.copytree(ROOT / directory, src / directory)
        for path in ("LICENSE", "NOTICE", "THIRD_PARTY_NOTICES.md", "tools/package_game.py", "tools/server.mjs", "tools/models.py"):
            (src / path).parent.mkdir(exist_ok=True, parents=True)
            shutil.copyfile(ROOT / path, src / path)
        project = (ROOT / "project.godot").read_text(encoding="utf-8")
        project = re.sub(r"(?ms)^\[(autoload|editor_plugins)\].*?(?=^\[|\Z)", "", project)
        if "addons/" in project:
            raise ValueError("Unexpected plugin reference")
        if "file_logging/enable_file_logging.pc=false" not in project:
            project += "\n[debug]\nfile_logging/enable_file_logging.pc=false\n"
        (src / "project.godot").write_text(project, encoding="utf-8")
        (src / "export_presets.cfg").write_text(PRESET, encoding="utf-8")
        if not run("--version").startswith("4.7.2.stable"):
            raise RuntimeError("Use Godot 4.7.2 stable")
        run("--import")
        script = work / "notices.gd"
        script.write_text(LICENSE_SCRIPT, encoding="utf-8")
        notices = run("--script", script)
        if "Permission is hereby granted" not in notices:
            raise RuntimeError("Missing engine licenses")
        pack = work / (NAME + ".pck")
        run("--export-pack", "Offline", pack)
        sources = [path for path in src.rglob("*") if path.is_file()
                   and ".godot" not in path.parts and path.suffix != ".tmp"]
        for target, template, suffix in (("win64", "windows_release_x86_64.exe", ".exe"),
                                         ("linux64", "linux_release.x86_64", ".x86_64")):
            destination = OUT / f"{NAME}-offline-{target}.zip"
            with zipfile.ZipFile(work / "release.zip", "w", zipfile.ZIP_DEFLATED) as archive:
                engine = zipfile.ZipInfo(NAME + suffix)
                engine.create_system = 3
                engine.external_attr = 0o100755 << 16
                archive.writestr(engine, (templates / template).read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
                archive.write(pack, pack.name)
                archive.writestr("Godot-LICENSES.txt", notices)
                archive.writestr("PLAY.txt", f"Extract the folder and start {engine.filename}. Keep the .pck beside it.\n")
                for path in sources:
                    archive.write(path, path.relative_to(work))
            shutil.copyfile(work / "release.zip", destination)
            print(destination, hashlib.sha256(destination.read_bytes()).hexdigest())

        web = templates / "web_nothreads_release.zip"
        preset = PRESET.split("[preset.0.options]")[0].replace("Windows Desktop", "Web")
        preset += f"""[preset.0.options]
custom_template/release="{web.as_posix()}"
variant/extensions_support=false
variant/thread_support=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
progressive_web_app/enabled=false
"""
        (src / "export_presets.cfg").write_text(preset, encoding="utf-8")
        site = work / "site"
        site.mkdir()
        run("--export-release", "Offline", site / "index.html")
        with zipfile.ZipFile(site / "source.zip", "w", zipfile.ZIP_DEFLATED) as archive:
            for path in sources:
                archive.write(path, path.relative_to(work))
        (site / "licenses.txt").write_text(notices, encoding="utf-8")
        html = site / "index.html"
        html.write_text(html.read_text(encoding="utf-8").replace("<head>", """<head>
<meta name="referrer" content="no-referrer">
<meta name="robots" content="noindex,nofollow">""").replace("</body>", """<footer style="position:fixed;bottom:0;right:0;font:10px sans-serif">
<a style="color:#b4c5c3" href="source.zip" download>Source</a> · <a style="color:#b4c5c3" href="licenses.txt" target="_blank" rel="noopener">Licenses</a></footer></body>"""), encoding="utf-8")
        shutil.copyfile(ROOT / "tools/server.mjs", site / "server.mjs")
        shutil.make_archive(str(OUT / (NAME + "-web")), "zip", site)
        print("Web export ready")


def play():
    node = shutil.which("node")
    if not node:
        raise SystemExit("Install Node.js to run the local web server.")
    with tempfile.TemporaryDirectory(dir=OUT) as temp:
        with zipfile.ZipFile(OUT / (NAME + "-web.zip")) as archive:
            archive.extractall(temp)
        env = dict(os.environ, HOST="127.0.0.1", PORT="8080")
        with subprocess.Popen([node, "server.mjs"], cwd=temp, env=env, stdout=subprocess.PIPE, text=True) as server:
            try:
                if server.stdout.readline().strip() != "Ready":
                    raise SystemExit("The local server failed to start. Check port 8080.")
                url = "http://127.0.0.1:8080/"
                print(f"Playing at {url}  (Ctrl+C to stop)", flush=True)
                webbrowser.open(url)
                server.wait()
            except KeyboardInterrupt:
                pass
            finally:
                server.terminate()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", nargs="?", type=Path, help="Godot executable")
    parser.add_argument("templates", nargs="?", type=Path, help="extracted export template directory")
    parser.add_argument("--play", action="store_true", help="open the latest web build locally")
    args = parser.parse_args()
    if args.play and (OUT / (NAME + "-web.zip")).is_file():
        play()
        return
    binary = "Godot_v4.7.2-stable_win64"
    local = Path.home() / (binary + ".exe") / (binary + "_console.exe")
    godot = args.godot or (local if local.is_file() else Path(shutil.which("godot") or "godot"))
    if not godot.is_file():
        parser.error("Pass the Godot 4.7.2 executable as the first argument.")
    templates = args.templates or OUT / "templates"
    required = ("windows_release_x86_64.exe", "linux_release.x86_64", "web_nothreads_release.zip")
    missing = [name for name in required if not (templates / name).is_file()]
    if missing:
        parser.error(f"Expected extracted Godot 4.7.2 templates in {templates}. Missing {', '.join(missing)}. "
                     "The second argument is the template directory. Output goes to builds/.")
    build(str(godot.resolve()), templates.resolve())
    if args.play:
        play()


if __name__ == "__main__":
    main()
