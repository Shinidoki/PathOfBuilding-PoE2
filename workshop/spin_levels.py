"""Readied Spin's level table: baseMultiplier = 2B - 1 (B = the Base set's value), see specs/ChargedSlashReadyStancePlayer.json.
Run from the fork root: python -I workshop/spin_levels.py. Idempotent: it recomputes from the Base set each time."""
import re
from pathlib import Path

p = Path("src/Data/Skills/act_str.lua")
t = p.read_bytes().decode("utf-8")
start = t.index('skills["ChargedSlashPlayer"]')
spin = t.index('label = "Readied Spin"', start)
nxt = t.index("label = ", spin + 10)
row = re.compile(r"\[(\d+)\] = \{ baseMultiplier = ([\d.]+),")
base = {int(m[1]): float(m[2]) for m in row.finditer(t, start, spin)}  # skill-level table, as Base uses it
assert base[13] == 1.44 and base[4] == 0.86, base.get(13)
block = row.sub(lambda m: f"[{m[1]}] = {{ baseMultiplier = {round(2 * base[int(m[1])] - 1, 4)},", t[spin:nxt])
p.write_bytes((t[:spin] + block + t[nxt:]).encode("utf-8"))
assert "baseMultiplier = 1.88," in block and "baseMultiplier = 0.72," in block  # gem 13 and 4
print("Readied Spin levels set to 2B-1")
