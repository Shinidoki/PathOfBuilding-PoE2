-- Compare with in-game tooltips: per-hit ranges, speed and multipliers per stat set, enemy mitigation and
-- poe.ninja config conditions off. Run from src: <PoB's LuaJIT> ../workshop/tooltip.lua <build.xml> <group[.skill]> [...]
package.path = "./?.lua;./?/init.lua;../runtime/lua/?.lua;../runtime/lua/?/init.lua;" .. package.path
package.preload["lua-utf8"] = function()
	local u = {}
	for _, k in ipairs({ "find", "gmatch", "gsub", "match", "sub", "reverse",
		"len", "char", "byte", "upper", "lower", "rep", "format" }) do
		u[k] = string[k]
	end
	u.offset = function(s, n, i) return (i or 1) + (n or 0) end
	u.next = function(s, i)
		i = (i or 0) + 1; if i > #s then return nil end; return i, s:byte(i)
	end
	u.charpos = function(s, i) return i or 1 end
	u.width = function() return 1 end
	return u
end

-- usage: luajit tooltip.lua <build.xml> [group ...]   (cwd = PoB src); prints per-hit ranges per stat set
local f = io.open(arg[1], "r"); local xml = f:read("*a"); f:close()
dofile("HeadlessWrapper.lua")
loadBuildFromXML(xml)
build.configTab.input.enemyIsBoss = "None"; build.configTab.input.enemyArmour = 0; build.configTab.input.enemyPhysicalReduction = 0
for _, k in ipairs({"bannerPlanted","conditionBeenHitRecently","conditionCritRecently","conditionEnemyBleeding","conditionEnemyChilled","conditionEnemyIgnited"}) do build.configTab.input[k] = false end
build.configTab:BuildModList()
local function r(x) return x and string.format("%.1f", x) or "-" end
local groups = {}
for k = 2, 20 do if arg[k] then groups[#groups + 1] = arg[k] end end -- "5" or "5.2" (group 5, its 2nd skill)
local list = build.skillsTab.socketGroupList
for _, ga in ipairs(groups) do
  local g, a = ga:match("^(%d+)%.?(%d*)$"); g, a = tonumber(g), tonumber(a) or 1
  local sg = list[g]
  build.mainSocketGroup = g; sg.mainActiveSkill = a
  build.buildFlag = true; runCallback("OnFrame")
  local ae = sg.displaySkillList[a].activeEffect
  local gem, id = ae.srcInstance, ae.grantedEffect.id
  for set = 1, #ae.grantedEffect.statSets do
    gem.statSet = gem.statSet or {}; gem.statSetCalcs = gem.statSetCalcs or {}
    gem.statSet[id], gem.statSetCalcs[id] = set, set
    gem.statSet.index, gem.statSetCalcs.index = set, set
    build.buildFlag = true; runCallback("OnFrame")
    local out = build.calcsTab.mainOutput
    local mh = out.MainHand or out
    local sk = build.calcsTab.mainEnv.player.mainSkill
    io.stdout:write(string.format("== %s [%s] gem level %s\n", ae.grantedEffect.name, ae.grantedEffect.statSets[set].label, tostring(sk.activeEffect.level)))
    for _, t in ipairs({"Physical","Fire","Cold","Lightning","Chaos"}) do
      if (mh[t.."Max"] or 0) > 0 then io.stdout:write(string.format("   %-9s %s - %s\n", t, r(mh[t.."Min"]), r(mh[t.."Max"]))) end
    end
    io.stdout:write(string.format("   total %s - %s | AverageHit %s AverageDamage %s | Speed %s (time %s s) | crit %s | acc %s | TotalDPS %s | pen L %s F %s\n",
      r(mh.TotalMin), r(mh.TotalMax), r(mh.AverageHit), r(out.AverageDamage), string.format("%.3f", out.Speed or 0), out.Speed and string.format("%.3f", 1/out.Speed) or "-", r(out.CritChance), r(out.Accuracy or mh.Accuracy), r(out.TotalDPS), tostring(mh.LightningPenetration), tostring(mh.FirePenetration)))
    if (out.TotalDot or 0) > 0 or out.Duration then
      io.stdout:write(string.format("   dot %s/s (phys %s) | duration %s s\n", r(out.TotalDot), r(out.PhysicalDot), r(out.Duration)))
    end
    local cfg = sk.weapon1Cfg or sk.skillCfg
    for _, mt in ipairs({"MORE", "INC"}) do
      for _, m in ipairs(sk.skillModList:Tabulate(mt, cfg, "Damage", "PhysicalDamage", "ElementalDamage", "LightningDamage", "FireDamage")) do
        local id = tonumber(tostring(m.mod.source):match("^Tree:(%d+)$") or "")
        local node = id and (build.spec.nodes[id] or build.spec.tree.nodes[id])
        -- switchable (class) notables have no dn/sd on the node; the mod flags still say what it is
        io.stdout:write(string.format("      %s %s %s  [%s%s] flags %s\n", mt, m.mod.name, tostring(m.value), tostring(m.mod.source),
          node and (" " .. (node.dn or "") .. ": " .. table.concat(node.sd or {}, " / ")) or "", tostring(m.mod.flags)))
      end
    end
  end
end
