"""List the stats of skills/supports that PoB does not map (no entry in SkillStatMap.lua or the set's own statMap).
Usage (from the fork root): python -I workshop/unmapped.py . <skill id> [skill id ...]
is_area_damage and display_/AI stats show up too; they are harmless."""
import re, sys, pathlib
root = pathlib.Path(sys.argv[1]) / "src/Data"
statmap = (root / "SkillStatMap.lua").read_text(encoding="utf-8")
known = set(re.findall(r'^\["([^"]+)"\]\s*=', statmap, re.M))
text = "".join(p.read_text(encoding="utf-8") for p in (root / "Skills").glob("*.lua"))
ids = sys.argv[2:]
for sid in ids:
    m = re.search(r'skills\["%s"\] = \{(.*?)\n\}' % sid, text, re.S)
    if not m: print(sid, "NOT FOUND"); continue
    body = m.group(1)
    sets = re.split(r'\n\t\t\[\d+\] = \{\n\t\t\tlabel', body)[1:]
    print(f"== {sid}")
    for s in sets:
        label = re.match(r'\s*=\s*"([^"]*)"', s).group(1)
        flags = re.search(r'baseFlags = \{(.*?)\}', s, re.S)
        flags = re.findall(r'(\w+) = true', flags.group(1)) if flags else []
        local = set(re.findall(r'\["([^"]+)"\]\s*=\s*\{', (re.search(r'statMap = \{(.*?)\n\t\t\t\},', s, re.S) or [None,""])[1] if re.search(r'statMap = \{', s) else ""))
        cs = re.findall(r'\{ "([^"]+)", [-\d.]+ \}', s)
        st = re.findall(r'^\t\t\t\t"([^"]+)",', s, re.M)
        unk = [x for x in cs + st if x not in known and x not in local]
        print(f"  [{label}] flags={flags or 'NONE'} stats={len(cs+st)} unknown={len(unk)}: {', '.join(unk)}")
