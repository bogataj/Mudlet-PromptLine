"""Reproducible, standard-library builder. Run with Python 3.11+."""
from pathlib import Path
from datetime import datetime
import ctypes as c
import ctypes.util
import hashlib
import io
import json
import os
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
META = json.loads((ROOT / "promptline.json").read_text(encoding="utf-8"))
OUTPUT = ROOT / "dist/PromptLine.mpackage"
ORDER = META["sources"]
assert len(set(ORDER)) == len(ORDER)
assert set(ORDER) == {path.stem for path in (ROOT / "src").glob("*.lua")}
assert all(re.fullmatch(r"[a-z_]+", part) for part in ORDER)
assert META["name"] == "PromptLine" and re.fullmatch(r"\d+\.\d+\.\d+", META["version"])


class Lua:
    def __init__(self):
        dll = os.getenv("PROMPTLINE_LUA51") or ctypes.util.find_library("lua5.1")
        if not dll:
            local = Path(os.getenv("LOCALAPPDATA", ".")) / "Mudlet_64_"
            dll = next(iter(sorted(local.glob("app-*/lua51.dll"), reverse=True)), None)
        if not dll:
            raise SystemExit("Set PROMPTLINE_LUA51 to a Lua 5.1 shared library.")
        self.lib = c.CDLL(str(dll))
        ptr, integer, string = c.c_void_p, c.c_int, c.c_char_p
        for name, result, args in [
            ("luaL_newstate", ptr, []), ("luaL_openlibs", None, [ptr]),
            ("luaL_loadbuffer", integer, [ptr, string, c.c_size_t, string]),
            ("lua_pcall", integer, [ptr, integer, integer, integer]),
            ("lua_tolstring", string, [ptr, integer, ptr]),
            ("lua_settop", None, [ptr, integer]), ("lua_close", None, [ptr])
        ]:
            f = getattr(self.lib, name)
            f.restype, f.argtypes = result, args
        self.state = self.lib.luaL_newstate()
        assert self.state
        self.lib.luaL_openlibs(self.state)
        self.check("assert(_VERSION=='Lua 5.1')", "version", True)

    def check(self, code, name, execute=False):
        data = code.encode("utf-8")
        status = self.lib.luaL_loadbuffer(self.state, data, len(data), name.encode())
        if not status and execute:
            status = self.lib.lua_pcall(self.state, 0, 0, 0)
        if status:
            raise SystemExit(self.lib.lua_tolstring(self.state, -1, None).decode(errors="replace"))
        self.lib.lua_settop(self.state, 0)

    def close(self):
        self.lib.lua_close(self.state)


def read(name):
    data = (ROOT / name).read_bytes()
    assert data.endswith(b"\n") and b"\r" not in data, f"Use final LF in {name}"
    return data.decode("utf-8")


def contents():
    meta = dict(META)
    meta["mpackage"] = meta.pop("name")
    meta["icon"] = "PromptLine.png"
    del meta["sources"]
    config = "".join(f"{key} = {json.dumps(value, ensure_ascii=False)}\n" for key, value in meta.items())
    pieces = ["-- PromptLine " + META["version"] + "\n"]
    for part in ORDER:
        pieces.append("-- module " + part + "\n" + read(f"src/{part}.lua"))
    code = "".join(pieces).replace("@VERSION@", META["version"])
    root = ET.Element("MudletPackage", version="1.001")
    group = ET.SubElement(ET.SubElement(root, "ScriptPackage"), "ScriptGroup",
                          isActive="yes", isFolder="yes")
    ET.SubElement(group, "name").text = "PromptLine"
    ET.SubElement(group, "packageName").text = "PromptLine"
    script = ET.SubElement(group, "Script", isActive="yes", isFolder="no")
    ET.SubElement(script, "name").text = "PromptLine runtime"
    ET.SubElement(script, "packageName").text = "PromptLine"
    ET.SubElement(script, "script").text = code
    ET.SubElement(script, "eventHandlerList")
    xml = b'<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE MudletPackage>\n' + ET.tostring(root) + b"\n"
    return {"config.lua": config.encode(), "PromptLine.xml": xml,
            ".mudlet/Icon/PromptLine.png": (ROOT / "assets/PromptLine.png").read_bytes(),
            "LICENSE": read("LICENSE").encode()}


def build():
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as archive:
        for name, data in contents().items():
            info = zipfile.ZipInfo(name, (2026, 12, 17, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)
    return buf.getvalue()


def listing(config):
    """Read our data-only subset of config.lua without executing the file."""
    fields = {}
    for line in config.splitlines():
        match = re.fullmatch(r'([a-z]+) = ("(?:[^"\\]|\\["\\nrt])*")', line)
        assert match, "Expected a plain, double-quoted metadata assignment"
        key, literal = match.groups()
        value = json.loads(literal)
        assert key not in fields and value.strip(), f"Duplicate or empty metadata field: {key}"
        fields[key] = value
    assert set(fields) == {"mpackage", "title", "author", "version", "created", "description", "icon"}
    assert fields["mpackage"] == OUTPUT.stem == META["name"]
    assert fields["icon"] == OUTPUT.stem + ".png"
    assert fields["version"] == META["version"]
    assert len(fields["title"].splitlines()) == 1
    datetime.strptime(fields["created"], "%Y-%m-%d %H:%M:%S")
    return fields


def validate(blob, lua):
    with zipfile.ZipFile(io.BytesIO(blob)) as archive:
        expected = contents()
        assert archive.namelist() == list(expected) and not archive.testzip()
        for item in archive.infolist():
            assert item.external_attr >> 16 == 0o100644
            data = archive.read(item)
            assert data == expected[item.filename]
            assert not re.search(rb"sysDataSendRequest|os\.exec|lfs\.rmdir|127\.0\.0\.1|(?<![A-Za-z])[A-Za-z]:[\\/]|/mcp/",
                                 data), f"Review sensitive content in {item.filename}"
        meta = archive.read("config.lua")
        info = listing(meta.decode())
        lua.check(meta.decode(), "config.lua")
        png = archive.read(".mudlet/Icon/" + info["icon"])
        assert png[:8] == b"\x89PNG\r\n\x1a\n" and png[16:24] == (512).to_bytes(4, "big") * 2
        assert max(len(png), len(meta)) < 2**21
        xml = ET.fromstring(archive.read("PromptLine.xml"))
        assert len(xml.findall(".//ScriptGroup")) == len(xml.findall(".//Script")) == 1
        assert [node.text for node in xml.iter("packageName")] == [info["mpackage"]] * 2
        code = xml.findtext("ScriptPackage/ScriptGroup/Script/script")
        assert re.findall(r"^-- module (\w+)$", code, re.M) == ORDER
        assert not re.search(r"loadstring|(?:getCmdLine|send|sendAll|deleteLine|expandAlias|printCmdLine|clearCmdLine)\s*\(", code)
        lua.check(code, "PromptLine.xml")
        for part in ORDER:
            lua.check(read(f"src/{part}.lua"), part)
        return code


def main():
    job = sys.argv[1] if len(sys.argv) > 1 else "build"
    if job not in ("build", "test", "check") or not __debug__:
        raise SystemExit("Use python tools/build.py build|test|check without -O")
    lua = Lua()
    blob = build() if job == "build" else OUTPUT.read_bytes()
    code = validate(blob, lua)
    assert blob == build(), "Archive differs from a fresh build"
    digest = hashlib.sha256(blob).hexdigest()
    if job == "build":
        OUTPUT.parent.mkdir(exist_ok=True)
        OUTPUT.write_bytes(blob)
        OUTPUT.with_suffix(".sha256").write_text(f"{digest}  {OUTPUT.name}\n", encoding="ascii", newline="\n")
    else:
        assert OUTPUT.with_suffix(".sha256").read_text().split()[0] == digest
    if job == "test":
        config = contents()["config.lua"].decode()
        for invalid in (config + 'author = "duplicate"\n', config + 'runCode()\n',
                        re.sub(r'^author = .*$', 'author = " "', config, flags=re.M),
                        config.replace('icon = "PromptLine.png"', 'icon = "../other.png"'),
                        config.replace('mpackage = "PromptLine"', 'mpackage = "Other"')):
            try:
                listing(invalid)
            except AssertionError:
                continue
            raise AssertionError("Invalid metadata accepted")
        lua.check("examples = {}", "prepare", True)
        for path in sorted((ROOT / "examples").glob("*.lua")):
            lua.check(f"examples.{path.stem} = function()\n{read(path)}\nend", path.name, True)
        lua.check(read("tests/stubs.lua"), "stubs", True)
        lua.check("function installRuntime()\n" + code + "\nend", "packaged", True)
        lua.check(read("tests/runtime.lua"), "runtime", True)
        lua.check(read("tests/examples.lua"), "examples", True)
        client = read("tests/client.lua")
        lua.check(client, "client")
        for scenario in ("host", "scripts", "editing", "ordering", "upgrade", "appearance", "compact"):
            lua.check(client.replace("-- @SCENARIO@", read(f"tests/{scenario}.lua")), scenario)
    lua.close()
    print(job, "OK", OUTPUT.name, len(blob), digest)


if __name__ == "__main__":
    main()
