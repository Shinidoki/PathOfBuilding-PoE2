"""Wire a 1.0 skill's stat set in both the export template and the generated Lua.

PoB generates Data/Skills/*.lua from Export/Skills/*.txt with the game files, which we don't have,
so we write the same change into both: the .txt keeps the source of truth for upstream merges, the
.lua is what PoB runs. Usage (from the fork root):
  python -I workshop/wire.py <file stem, e.g. act_str> <set id, e.g. WorldcutterPlayer> <spec.json>
spec.json: {"flags": ["attack", "melee"] or ["auto", "-channelRelease"] (keep upstream's inferred flags), "baseMods": ["skill(\"dpsMultiplier\", 2)"],
            "statMap": {"stat_id": ["mod(...)", ...]}, "skill": "<skill id>"}
"skill" (optional) picks the skill when several skills share the set id (Buried Blade's zap set).
Re-running with the same spec is a no-op; a different spec replaces the earlier one.
"""

import json
import re
import sys
from pathlib import Path

SRC = Path("src")


def txt_block(spec: dict) -> str:
    out = "#flags " + " ".join(spec.get("flags", [])) + "\n"
    if spec.get("statMap"):
        out += "statMap = {\n"
        for stat, mods in spec["statMap"].items():
            out += f'\t["{stat}"] = {{\n' + "".join(f"\t\t{m},\n" for m in mods) + "\t},\n"
        out += "},\n"
    out += "".join(f"#baseMod {m}\n" for m in spec.get("baseMods", []))
    return out


def patch_txt(stem: str, set_id: str, spec: dict) -> None:
    p = SRC / "Export" / "Skills" / f"{stem}.txt"
    t = p.read_text(encoding="utf-8")
    # everything between "#set <id>" and its "#mods" line is ours to replace
    start = t.index(f"#skill {spec['skill']}\n") if spec.get("skill") else 0
    pat = re.compile(r"(#set %s\n)(.*?)(#mods\n)" % re.escape(set_id), re.S)
    tail, n = pat.subn(lambda m: m.group(1) + txt_block(spec) + m.group(3), t[start:], count=1)
    assert n == 1, f"#set {set_id} not found in {p}"
    t = t[:start] + tail
    p.write_text(t, encoding="utf-8", newline="\r\n")


def lua_fields(spec: dict) -> str:
    out = ""
    if spec.get("statMap"):
        out += "\t\t\tstatMap = {\n"
        for stat, mods in spec["statMap"].items():
            out += f'\t\t\t\t["{stat}"] = {{\n' + "".join(f"\t\t\t\t\t{m},\n" for m in mods) + "\t\t\t\t},\n"
        out += "\t\t\t},\n"
    out += "\t\t\tbaseFlags = {\n" + "".join(f"\t\t\t\t{f} = true,\n" for f in spec.get("flags", [])) + "\t\t\t},\n"
    if spec.get("baseMods"):
        out += "\t\t\tbaseMods = {\n" + "".join(f"\t\t\t\t{m},\n" for m in spec["baseMods"]) + "\t\t\t},\n"
    return out


def set_index(t: str, set_id: str, stem: str, skill: str | None = None) -> tuple[str, int]:
    """The skill a #set belongs to in the .txt, and its 1-based index there."""
    txt = (SRC / "Export" / "Skills" / f"{stem}.txt").read_text(encoding="utf-8")
    pos = txt.index(f"#set {set_id}\n", txt.index(f"#skill {skill}\n") if skill else 0)
    skill = re.findall(r"#skill (\S+)", txt[:pos])[-1]
    start = txt.rindex(f"#skill {skill}", 0, pos)
    return skill, txt[start:pos].count("#set ") + 1


def patch_lua(stem: str, set_id: str, spec: dict) -> None:
    p = SRC / "Data" / "Skills" / f"{stem}.lua"
    t = p.read_text(encoding="utf-8")
    skill, idx = set_index(t, set_id, stem, spec.get("skill"))
    i = t.index(f'skills["{skill}"] = {{')
    j = t.find("\nskills[", i + 10)
    j = len(t) if j < 0 else j
    body = t[i:j]
    k = body.index(f"\n\t\t[{idx}] = {{\n")
    end = body.index("\t\t\tconstantStats = {", k)
    head = body[k:end]
    # drop any earlier statMap/baseFlags/baseMods of this set, keep label and effectiveness lines
    keep = re.split(r"\t\t\t(?:statMap|baseFlags|baseMods) = \{", head)[0]
    fields = lua_fields(spec)
    if spec.get("flags", [""])[0] == "auto":  # keep the flags upstream's exporter inferred (#flags auto ...)
        inferred = re.search(r"\t\t\tbaseFlags = \{\n.*?\t\t\t\},\n", head, re.S).group(0)
        fields = re.sub(r"\t\t\tbaseFlags = \{\n.*?\t\t\t\},\n", lambda _: inferred, fields, flags=re.S)
    body = body[:k] + keep + fields + body[end:]
    p.write_text(t[:i] + body + t[j:], encoding="utf-8", newline="\r\n")


if __name__ == "__main__":
    stem, set_id, spec_path = sys.argv[1:4]
    spec = json.loads(Path(spec_path).read_text(encoding="utf-8"))
    patch_txt(stem, set_id, spec)
    patch_lua(stem, set_id, spec)
    print(f"wired {stem}:{set_id}")
