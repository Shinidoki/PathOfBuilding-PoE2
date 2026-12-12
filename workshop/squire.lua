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


-- Compare the Squire with the in-game Squire panel. The game's API has no Squire gear, so its items come
-- from a text file (in-game item copies separated by "=====") and become an item set "Squire".
-- usage (cwd = PoB src): luajit ../workshop/squire.lua <build.xml> <squire items.txt> [character level] [skills used]
-- Enemy mitigation and poe.ninja's config ticks are off, as in tooltip.lua. The panel is read out of combat, where
-- the Squire has used no skill in the past 8 s: pass 0 as skills used to compare hits with it.
local f = io.open(arg[1], "r"); local xml = f:read("*a"); f:close()
dofile("HeadlessWrapper.lua")
loadBuildFromXML(xml)
if arg[3] then build.characterLevel = tonumber(arg[3]) end
local input = build.configTab.input
input.enemyIsBoss, input.enemyArmour, input.enemyPhysicalReduction = "None", 0, 0
for _, k in ipairs({"bannerPlanted","conditionBeenHitRecently","conditionCritRecently","conditionEnemyBleeding","conditionEnemyChilled","conditionEnemyIgnited"}) do input[k] = false end
if arg[4] then input.multiplierSquireSkillsUsed = tonumber(arg[4]) end
build.configTab:BuildModList()
local itemsTab = build.itemsTab
local set = itemsTab:NewItemSet(nil, "Squire")
local prev = itemsTab.activeItemSetId
itemsTab:SetActiveItemSet(set.id)
local raw = io.open(arg[2], "r"):read("*a")
for text in (raw .. "\n=====\n"):gmatch("(.-)\n=====\n") do
  local before = {}
  for id in pairs(itemsTab.items) do before[id] = true end
  itemsTab:CreateDisplayItemFromRaw(text)
  itemsTab:AddDisplayItem(true)
  for id, it in pairs(itemsTab.items) do
    if not before[id] then itemsTab.slots[it:GetPrimarySlot()]:SetSelItemId(id) end
  end
end
itemsTab:SetActiveItemSet(prev)
local g, gem -- the Summon Squire group that has gems socketed with it
for i, sg in ipairs(build.skillsTab.socketGroupList) do
  if sg.gemList[1] and sg.gemList[1].skillId == "SquireCompanionPlayer" and #sg.gemList > 1 then g, gem = i, sg.gemList[1] end
end
assert(g, "no Summon Squire group with socketed gems")
gem.skillMinionItemSet, gem.skillMinionItemSetCalcs = set.id, set.id
build.mainSocketGroup = g
for i = 1, 20 do
  gem.skillMinionSkill, gem.skillMinionSkillCalcs = i, i
  build.buildFlag = true; runCallback("OnFrame")
  local m = build.calcsTab.mainEnv.minion
  if not m or i > #m.activeSkillList then break end
  local o = build.calcsTab.mainOutput.Minion
  if i == 1 then
    print(string.format("Squire level %d | life %s regen %.1f ES %s armour %s evasion %s | res F/C/L/Ch %s/%s/%s/%s | Str/Dex/Int %s/%s/%s",
      m.level, o.Life, o.LifeRegenRecovery or 0, o.EnergyShield, o.Armour, o.Evasion, o.FireResist, o.ColdResist, o.LightningResist, o.ChaosResist, o.Str, o.Dex, o.Int))
  end
  local ae = m.mainSkill.activeEffect
  local id, src = ae.grantedEffect.id
  for _, gi in ipairs(build.skillsTab.socketGroupList[g].gemList) do -- the socketed gem the stat set is stored on
    for _, ge in ipairs(gi.gemData and gi.gemData.grantedEffectList or {}) do if ge.id == id then src = gi end end
  end
  for s = 1, #ae.grantedEffect.statSets do -- every tab of the skill (Engage: Engage, Explosion)
    src.statSet = src.statSet or {}; src.statSetCalcs = src.statSetCalcs or {}
    src.statSet[id], src.statSetCalcs[id], src.statSet.index, src.statSetCalcs.index = s, s, s, s
    build.buildFlag = true; runCallback("OnFrame")
    o = build.calcsTab.mainOutput.Minion
    local mh = o.MainHand or o
    print(string.format("== %s [%s] gem level %d | hit %s-%s avg %.2f | APS %.3f | crit %.1f | DPS %.1f",
      ae.grantedEffect.name, ae.grantedEffect.statSets[s].label or s, ae.level, tostring(mh.TotalMin), tostring(mh.TotalMax), mh.AverageHit or 0, o.Speed or 0, o.CritChance or 0, o.TotalDPS or 0))
  end
end
