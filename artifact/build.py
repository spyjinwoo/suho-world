"""Claude 아티팩트용 폴더를 만든다.

사용: python3 artifact/build.py <web-build 브랜치 폴더> <출력 폴더>

아티팩트는 게임 묶음 파일(.pck)을 받지 않는다. 그래서 장면과 스크립트는 읽을 수 있는
game.json으로, 그림과 글꼴은 원래 파일 그대로 넣고, 페이지가 열릴 때 pack.js가 묶는다.
"""
import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TEXT_TYPES = {".tscn", ".tres", ".gd", ".gdshader"}
ENGINE_FILES = ["index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js"]


def global_classes():
    """class_name 목록. 고도 에디터가 .godot 폴더에 만드는 것과 같은 내용이다."""
    entries = []
    for path in sorted((ROOT / "scripts").rglob("*.gd")):
        text = path.read_text(encoding="utf-8")
        name = re.search(r"^class_name (\w+)", text, re.M)
        if not name:
            continue
        base = re.search(r"^extends (\w+)", text, re.M).group(1)
        entries.append(
            '{\n"base": &"%s",\n"class": &"%s",\n"icon": "",\n"is_abstract": false,\n"is_tool": %s,\n'
            '"language": &"GDScript",\n"path": "res://%s"\n}'
            % (base, name.group(1), "true" if text.startswith("@tool") else "false", path.relative_to(ROOT).as_posix()))
    return "list=[" + ", ".join(entries) + "]\n"


def main():
    build, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True)
    for name in ENGINE_FILES:
        shutil.copy(build / name, out / name)
    shutil.copy(ROOT / "artifact" / "pack.js", out / "pack.js")
    page = (ROOT / "artifact" / "index.html").read_text(encoding="utf-8")
    wasm_size = (build / "index.wasm").stat().st_size
    (out / "index.html").write_text(page.replace("__WASM_SIZE__", str(wasm_size)), encoding="utf-8")

    # 창 아이콘은 변환 전 원본 파일을 찾으므로 뺀다. 아티팩트에서는 보이지 않는다.
    settings = re.sub(r"^config/icon=.*\n", "", (ROOT / "project.godot").read_text(encoding="utf-8"), flags=re.M)
    files = [{"path": "project.godot", "text": settings},
             {"path": ".godot/global_script_class_cache.cfg", "text": global_classes()}]
    for folder in ("scenes", "scripts", "shaders"):
        for path in sorted((ROOT / folder).rglob("*")):
            if path.suffix in TEXT_TYPES:
                files.append({"path": path.relative_to(ROOT).as_posix(), "text": path.read_text(encoding="utf-8")})
    assets = [p.relative_to(ROOT).as_posix() for p in sorted((ROOT / "textures").rglob("*"))
              if p.suffix in {".svg", ".jpg", ".png"}]
    for name in assets:
        (out / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(ROOT / name, out / name)
        files.append({"path": name, "image": name})
    (out / "fonts").mkdir()
    shutil.copy(ROOT / "artifact" / "Pretendard-Bold.woff2", out / "fonts")
    shutil.copy(ROOT / "fonts" / "Pretendard-LICENSE.txt", out / "fonts")
    files.append({"path": "fonts/Pretendard-Bold.otf", "font": "fonts/Pretendard-Bold.woff2"})
    (out / "game.json").write_text(
        "[\n" + ",\n".join(json.dumps(f, ensure_ascii=False) for f in files) + "\n]\n", encoding="utf-8")


main()
