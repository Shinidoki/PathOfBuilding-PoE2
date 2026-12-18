# Workshop fork: development log

A fork of PoB-PoE2, used by a private build workshop until an
official PoB release computes the 1.0 skills we play. This file is about developing the fork: what is
wired, what was calibrated, what we found, what is open. Build decisions and play-test results live in
the workshop's build status; general workshop state in its own status file.

Update this file whenever the fork changes or something is learned about it. Remove items once resolved.

Last updated: 2026-12-18.

## Where

- Repo: origin github.com/Shinidoki/PathOfBuilding-PoE2.
- Base: upstream `dev` at `63297b1` (2026-12-11), which has the full 1.0 data export (gems, supports,
  item bases, uniques, tree) but most new skills unwired (empty `baseFlags`, unmapped stats).
  Merged since: upstream `dev` `76a451c` (2026-12-12, merge `8ba8089`), no conflicts, numbers unchanged;
  upstream `dev` `3d6df1a` = release 0.26.0 (2026-12-15): one conflict (`CalcActiveSkill.lua`, `createMinionSkills`:
  our Squire branch kept, upstream's `resolveStatSetIndex` put into the non-Squire branch). Hits, crit, accuracy
  and the Squire panel unchanged; Bloodied Blade and Sand Scour speed now from upstream's `additionalAttackTime`
  (our calibrations dropped, see Calibrations); Lead the Crusade's damage now applies (Open, item 4).
  Upstream left a debug `ConPrintf("minionTypes: …")` in `CalcPerform.lua`: noise in script output, harmless.
  Upstream `dev` `1871953` (2026-12-18, merge `239125d`): upstream now infers `baseFlags` from skill data (#2750,
  `#flags auto` in the `.txt`). Conflicts only in our wired sets' flags (act_str, other, sup_dex): ours kept, with our
  statMaps and baseMods. All tooltips of the test character and two endgame plans and the Squire panel unchanged,
  except the item-granted Sword Slash, which now gets upstream's inferred attack/melee/area flags (melee modifiers
  apply: +29% hit on the test character). Upstream also added AGENTS.md/CLAUDE.md (its contribution rules).
- Remotes: `origin` is this fork; `upstream` is PathOfBuildingCommunity/PathOfBuilding-PoE2 (push disabled).
- Work branch: **`workshop/knight-1.0`**. Never push without asking the owner.
- The repo is a public fork: no personal names and no local paths in its files or commit messages.
- Commits: `0a7eb3a` Worldcutter, Bloodied Blade, main-hand attack time; `d821fec` sword skill flags,
  Brutality, tooltip calibration; `70446a1` tooltip.lua; `bfb3a09` Bloodied Blade Explosion melee;
  `3487ba9` Buried Blade, Combo Finisher, Galvanising Blades, Overchannel; `3d663e6` Summon Squire;
  `b12a76e` Engage Explosion and Intimidate Shockwave melee, tooltip.lua node names.

## How to

- **Merge upstream:** `git fetch upstream`, then on the work branch `git merge upstream/dev`. Before and after,
  run `tooltip.lua` on the test character's groups and `squire.lua` (below) and diff the output, and rebuild
  the workshop's stages; every calibrated tooltip must stay the same. If upstream rewires a skill we wired,
  keep whichever matches the in-game tooltips and regenerate `src/Data/Skills/*.lua` with `wire.py`.

- **Wire a stat set:** write `workshop/specs/<set id>.json` (`flags`, `statMap`, `baseMods`, `note`),
  then `python -I workshop/wire.py <file stem, e.g. act_str> <set id> workshop/specs/<set id>.json`
  (`"flags": ["auto"]`, or `["auto", "-channelRelease"]` etc., keeps upstream's inferred flags)
  from the fork root. It writes both `src/Export/Skills/<stem>.txt` (source of truth for upstream
  merges) and the generated `src/Data/Skills/<stem>.lua`, keeping CRLF. Set ids: `#set` lines in the
  `.txt`. When several skills share a set id (Buried Blade's zap set), add `"skill": "<skill id>"` to the
  spec and give the spec file its own name (`TriggeredBladePillarZapPlayer_RainOfSteel.json`). Generic stats go into `src/Data/SkillStatMap.lua` instead.
- **Find unmapped stats:** `python -I workshop/unmapped.py . <skill id> ...`.
- **Compare with in-game tooltips:** from `src`,
  `<PoB's LuaJIT> ../workshop/tooltip.lua <build.xml> <group> ...`
  prints per-hit ranges by damage type, average hit, speed, crit, accuracy and the MORE/INC damage mods
  for every stat set of the given socket groups; `5.2` reads group 5's second skill (Earthrend's Buried Blade). It switches off enemy mitigation and the config ticks
  poe.ninja's import sets (banner planted, crit/hit recently, enemy bleeding/chilled/ignited).
- **Compare the Squire with its in-game panel:** from `src`,
  `<PoB's LuaJIT> ../workshop/squire.lua <build.xml> <squire items.txt> [character level] [skills used]`
  (prints every stat set of each Squire skill) adds the Squire's items (in-game copies separated by `=====`) as an item set "Squire" and prints its
  level, defences, attributes and each skill's hit. Pass 0 skills used: the panel is read out of combat.
- **Give the Squire gear in PoB:** Summon Squire has its own item set, picked like Manifest Weapon's (the
  minion item set dropdown when Summon Squire is the main skill; saved as `skillMinionItemSet` on the gem).
  Default: the first item set, i.e. your own gear.
- **Get the test character:** run the fork's PoB (`runtime\Path{space}of{space}Building-PoE2.exe`,
  dev mode: settings, OAuth token and builds stay in `src`, all git-ignored), Import/Export Build →
  Authorize with Path of Exile → realm PoE2 → character → import tree and items/skills → save. Build:
  `src\Builds\1.0\<character>.xml`. The raw API answer of the last download is
  `src\poe_api_response.json` (git-ignored); a failed request's status, headers and body go to
  `src\poe_api_error.txt` (git-ignored; `Classes/PoEAPI.lua`, `97aa14b`). Don't use poe.ninja's code: it drops the 1.0 weapon and gems.
- **The workshop runs on the fork** for every build (2026-12-12, until an official PoB release covers
  1.0): its build server reads this repo through a data folder that links to it. The shim detects the
  fork and skips its own Squire layer and support patches. Uncommitted fork changes are live for the
  workshop at once.

## State per skill (Knight build)

| Skill / support | Wired | Checked against game |
|---|---|---|
| Worldcutter (Strike, Blood, Sand) | flags (upstream's since 2026-12-18: Blood-Enhanced is Blood Ground only, its hit is the Strike's); 150% more per Stage after the first, config "# of Stages on release" (`worldcutterStages`, default 3); own 2.67 s attack time; Sand-Enhanced takes melee modifiers; a skill's own DoT no longer takes melee modifiers (`CalcOffence.lua`, unless `dotIsMelee`; only Blood Ground has one) | partly (gem level 13 = 11+2, Combo Finisher II, Brutality II, Concentrated Area; 2026-12-12): Strike = Blood-Enhanced hit, Strike/Sand hit ratio 6.96 exact (fork was 9.8 without melee), durations 10.56 s / 1.58 s exact. Blood Ground is an area DoT (`dotIsArea`, 2026-12-13: Concentrated Area's 30% more applies). **Re-import 2026-12-13 (L44, real weapon and tree): hit exact** (phys 743.2–1384.8, fire 21.7–37.8, Sand wall 106.7–198.8 = game 743–1385 / 22–38 / 107–199; avg 1148.4 vs 1148.7), **Blood Ground exact** (64.4/s = base × 1.24 ring × 1.30 Concentrated Area). Accuracy 1124 vs game 1125 (L44, 2026-12-13). **Open: attack time 2.469 s vs game 2.44 s** (fork: 2.666 s base / 1.08 from gloves 7%, tree 3+3, Singular Purpose −5; the game needs about +9.3%). All speed lines on tree and items parse, no weapon-set nodes, no unmapped speed stat on the gem or its supports; cause unknown; not the Squire (2.44 s in town too) and not a missing global attack speed (Seething Metal's 0.77 s matches +8%), so likely Worldcutter's own base time (2.633 s would fit). Parked |
| Bloodied Blade Strikes | flags; speed from upstream's `additionalAttackTime` (+0.5 s on the weapon's base time; our ×0.5625 calibration dropped 2026-12-15) | exact (gem level 9; gem level 13 on 2026-12-13: 404–754 / 12–21, avg 625.27, 1.16 s with Rapid Attacks II and 28% inc, 1.47 s with 1% inc) |
| Bloodied Blade Explosion | flags incl. melee; speed as Strikes | exact (gem level 13: 493–918 / 14–25, avg 761.25; bleeding 147.9–275.4) |
| Charged Slash Base / Readied Spin / Projectiles | flags; Spin damage 2B − 1 per level (`spin_levels.py`) | exact (gem levels 4, 10, 13; 2026-12-13 supported and unsupported, attack times 0.67 / 1.28 / 0.77 s) |
| Sand Scour Strike / Sand Disks | flags incl. melee for disks; speed from upstream's `additionalAttackTime` (+0.25 s; our −23% dropped 2026-12-15) | exact (gem level 5) |
| Earthrend (Fissures, Earthrend) | flags only | Fissures exact (gem level 10; gem level 12 with Galvanising Blades I + Lightning Attunement, 2026-12-13: 145–270 / 6–10 / 39–72, avg 284.55, 0.70 s); the "Earthrend" set has no in-game tab |
| Buried Blade (Eruption, Charged Blades; Earthrend's 2nd skill) | flags; eruption melee + area, zap attack only (`attack_is_not_melee_override`) | exact (gem level 10; gem level 12 on 2026-12-13: Eruption 122–227 / 5–8 / 33–61 avg 239.4, zap 2–3 fire / 65–120 lightning avg 99.75) |
| Bloodied Blade bleeding (Explosion) | upstream 1.0 bleed: 30% of the hit per second, 8 s on monsters | exact range 105.9–197.4 |
| Engage (Engage, Explosion) | flags; Explosion melee (2026-12-12) | exact on the player side (gem level 8): Engage 184–342, Explosion 290–539 avg 437.3; on the Squire (panel in the hideout): Engage 33–68 avg 54.54, Explosion 53–108 avg 86.94 |
| Skewer | flags only | no |
| Brutality I/II | gain 25% / 30% of damage as physical, 50% less elemental (`SkillStatMap.lua`) | II exact via Bloodied Blade |
| Concentrated Area, Lightning Attunement, Elemental Penetration | already mapped upstream | via Bloodied Blade / Charged Slash |
| Combo Finisher I/II | 40% / 50% more, always (the skill waits for Combo) | no |
| Galvanising Blades I/II | 3% / 4% more melee weapon damage per blade, config "# of Buried Blades in your Presence", up to 5; buff on you and minions | I exact (2026-12-13, 3 blades in the hideout: Charged Slash Base 645–1198, avg 967.58; fork 967.6; additive 9%, not 1.03³) |
| Overchannel | 15% more damage (+ area stat) behind config tick "Channelled long enough for Overchannel?"; empowering the next skill not modelled | no |
| Seething Metal (Floating Sword Projectile, the gem's 2nd skill) | flags attack, projectile, area; shown per hit (`showAverage`): the rate is the blade supply (one Buried Blade in presence → one sword every 2 s, stored up to 6/7/8), fired by a Ready Stance skill (2026-12-12) | **exact** (gem level 4, no supports, L44 import, 2026-12-13): phys 201–376, fire 15–27, avg 325.0 (game 324.98), 0.772 s (game 0.77 s, 1.3/s), crit 5%. Not checked: impact radius 1.1 m, ignite. Its 0.77 s fits the fork's +8% attack speed, so Worldcutter's 1.2% time gap is in Worldcutter itself (its 2.666 s base?), not a missing global speed mod |
| **1.0 sword skills, first pass (2026-12-12, `1296615`)** — flags from skill types, per-set notes in `workshop/specs/`; no tooltip checked yet | | |
| Haemorrhage (Normal Strikes, Final Strike, Explosion) | attack, melee, area; Explosion per hit and only on a Bleeding enemy (−100% more without the enemy condition) | no. Rupture (200%/400% of the hit's physical damage as "Ruptured" bleeding) not modelled: meaning unknown |
| Perforate (Strikes, Drill, Blood Waves, Sand Disks) | attack, melee, area; Drill: +100% more area with a two-handed weapon; Drill, Blood Waves, Sand Disks per hit | no. Drill hit count per use unknown (a hit every 0.15 s over 3.2 m); hidden "150% more / 15% less attack speed" lines of the Final Strike not applied |
| Rending Dash | attack, melee, area; cooldown from the data | no. Wind Blade activation, Blood Loss consumption, Frenzy Charges on kill not modelled |
| Echoing Strikes | config "# of afterimages hitting the target" (`echoingStrikesAfterimages`): Strike skills deal 100% more per afterimage. Burst for the next Strike only | no. Data: 1 afterimage + 1 per Frenzy Charge consumed, afterimage damage +0% final (poe2db agrees on the count). Whether they hit the same target is unknown |
| Blade Plunge (Plunge, Explosion, Lightning Bolts, Blood Ground, Sand Disks) | attack, melee, area; Bolts and Blood Ground use upstream's flags since 2026-12-18 (Bolts melee; Blood Ground DoT only, `hit = false`); Explosion 150% more behind config "Buried Blades primed?" (`conditionBladePlungePrimed`) | no. Its Buried Blades reuse Earthrend's wired `TriggeredBladePillarPlayer` |
| Cyclone (Cyclone, Sand-Enhanced, Blood-Enhanced) | attack, melee, area; stance sets per hit | no |
| Slicing Winds (Wind Wave) | attack, area (not melee), per hit | no. Buff's added physical damage not mapped (level values 1–4 look too small: unclear scaling) |
| Blade Conduit | attack, area (no Melee skill type) | no |
| Eviscerate | attack, melee, area, per strike | no. Flickers (3 per Frenzy Charge, 5% more each, 480% more attack speed) not modelled |
| Rain of Steel (+ its Buried Blades, `TriggeredBladePillarPlayerHighLimit`) | swords: attack, projectile, area; blades as Earthrend's | no. Glory (40, from Heavy Stuns) not modelled |
| Sandblast (Sand Disk) | attack, melee, area; a hit every 0.15 s (`hitTimeOverride`), so its DPS is while the disk is up | no. Glory uptime (100 Glory, 1 per attack hit, half from uniques) not modelled |
| Shock and Awe (Charged Bolts) | attack, projectile, per bolt | no. Buff's added lightning and the trigger rate (on melee hit, 0.1 s cooldown, 3 uses) not modelled |
| Impaling Blade I/II/III (triggered sword) | attack, melee, area; 5 s cooldown from the data | no. Impale (II/III) not modelled |
| Blade Eruption (its Buried Blade) | as Earthrend's eruption and zap | no. Trigger rate (5% per hit, at most every 0.15 s) not modelled |
| Open Wound I/II | `support_physical_damage_taken_while_bleeding_+%` → enemy debuff, 15% increased physical damage taken while Bleeding (`SkillStatMap.lua`; any Bleeding counts) | no |
| **1.0 supports and spirit gems, second pass (2026-12-12, `c38a828`)** — one block in `SkillStatMap.lua` ("1.0 support and spirit stats"), no tooltip checked | | |
| Elemental Confluence; Charge Inhibitor (any charge, `varList`); Heavy Projectiles I/II; Compressed Duration I/II (damage 0 in 1.0, duration −30%); Mobility, Rage I–III (damage 0 in 1.0); Swift Affliction I/II (damaging-ailment magnitude); Searing Flame III; Meginord's Pride; Ahuana's Aid (penalty only: Ancestral Boost gives Strikes targets, no single-target damage); Multitrap, Chain Reaction, Long Fuse I/II, Planned Fuse; Innervate; "more damage vs Unique" (Armour Implosion, Battershout) | unconditional or on existing PoB conditions | no. Elemental Confluence's per-ailment bonus multiplies per ailment (1.05^n, `shortcut:`) |
| Retaliate I/II, Cadence, Overpowering Fury, Practical Magic I/II, Uhtred's Rite | behind config: "Do you have Heavy Stun buildup?", "# of Cadence stacks" (max 6), "Have you Heavy Stunned an enemy Recently?", Life Flask active | no |
| Sitting Duck, Pin II, Uruk's Smelting | enemy debuffs on existing conditions (Pinned, Fully Broken Armour) | no |
| Herald of Blood (spirit) | buff: increased bleeding magnitude (Act 4 stage, gem 13: Bloodied Blade Explosion bleed 1,143 → 1,360) | no |
| Jagged Edge (spirit) | added physical per shard to melee attacks, config "# of Jagged Edge shards" (shards come from extracting Impales, not modelled) | no |
| Dread Banner (spirit) | planted aura: + max elemental resistances (gem 13: +4) | no. Its ailment-threshold line not mapped |
| Charge Regulation, Leylines (spirit), Overwhelming Presence (spirit) | crit with a Power Charge; more damage on a Leyline (config); enemy stun and ailment threshold (aura debuff) | no |
| Still unmapped | `workshop/unmapped-1.0.md` lists every support and spirit gem with unmapped stats and their in-game text (generated; 432 gems, 202 with a damage or defence line, mostly mechanics PoB lacks: Glory, Combo, kills, aftershocks, Pin build-up, Remnants, Jagged Ground, sand-disk-only bonuses) | |
| Not wired: Gladiator's Prowess (dual wield only), Blood Rage (no damage; Rage → Frenzy Charges, set charges in config), Arcane Parry, the item-granted sword skills (tier 0; Sword Slash has upstream's inferred flags since 2026-12-18), supports Cleaving/Defensive Stance, Compound Fracture, Bloodthirst, Wind Blades, Sharpened Blades, Frenzied Slicing, Quench, Vampirism (Subjugation is mapped upstream in its own statMap) | | |
| War Banner (planted) | upstream maps 25% more attack damage and accuracy; the fork adds the aura's 25% increased attack speed (`base_skill_buff_banner_attack_speed_+%_to_apply`, `SkillStatMap.lua`, 2026-12-12) | no |
| Summon Squire (`SquireCompanionPlayer`) | minion `SquireCompanion` (poe2db, workshop entry), own item set, all 10 slots; gems socketed with it become its skills (`minionSkillsFromSocketedGems`, CalcSetup → `createMinionSkills`) at gem level + the Squire's own gear's gem levels (not yours: 2026-12-13); stats: +6 all attributes per level, +25/+50 per socketed gem, 80% less damage taken, +30% elemental res, level − 1, 20% more per skill used (config, 0 allowed); 20% life regen from the panel | defences, attributes, level exact; Engage 33–68 avg 54.54 exact (L27, gem 8, 0 skills used) |
| Intimidate Shockwave | flags attack, melee, area (2026-12-12) | player side exact: 117–218 phys + 9–16 fire, avg 189.9, 0.74 s (the older 113–211 was a stale read). The **Squire panel shows the same player-side values** for the Squire's Intimidate (your crit, accuracy, Armour Break, your sword's fire), while the fork computes the Squire's shockwave with its own weapon (23–47). Open: does the Squire's Intimidate empower *your* attacks? |

## Calibrations (cause unknown, one data point each)

From in-game tooltips 2026-12-12 (character L28, Ritual Sword 1.20 APS, 13% increased attack speed;
targets in the workshop's tooltip notes). Recheck with a
second data point (other level, weapon or attack speed): if a calibration is really a fixed time or an
additive increase, the multiplier will drift.
- Bloodied Blade and Sand Scour speed: **resolved 2026-12-15** by upstream 0.26.0 (#2812): the skills add a fixed
  time to the weapon's base attack time (Bloodied Blade 0.5 s, Sand Scour 0.25 s), then speed modifiers apply.
  Without our calibrations it gives Bloodied Blade 1.311 s (L28 point, game 1.30), 1.157 s (L44, game 1.16; at 1% inc
  this is 1.47 s = game) and Sand Scour 0.959 s (game 0.96). Our constant multipliers fitted these points but drift
  with weapon speed: on the L77 character (faster sword) upstream gives 1.183 s / 1.026 s where ours gave 1.127 / 0.994 s.
- Charged Slash Readied Spin: 19% above Base in game, both 124% of base in data → `Damage MORE 19`. **Replaced 2026-12-13:** the Spin hits with **2B − 1** where Base hits with B (B = the gem's Attack Damage % of base, equal for both sets in the data), i.e. its bonus over 100% counts twice. Fits gem level 4 (game Spin/Base 267.23/319.2 = 0.837; fork 267.2/319.2), 10 (1.191 on 12-12; fork 1.194) and 13 (698.25/534.45 unsupported, 1160.25/888.3 supported; fork 698.2 and 1160.2, 905.0 DPS = game 905). Written into the set's level table by `workshop/spin_levels.py` (re-run after a skill re-export; the .txt has no level table). Not the supports and not Ready Stance (both ruled out by tooltips).
- Bloodied Blade: **one hit per use.** The tooltip's DPS is average hit × attacks per second, and the
  data's only extra hit is "additional main hand Hit while Dual Wielding". (`0a7eb3a` had 2 hits.)

## Findings

- A Squire's socketed gems need the player's attributes (game, 2026-12-13: Sniper's Mark gem level 10
  on the Squire asks for 65 Dex). `CalcSetup.lua` had left them out of `requirementsTableGems`; now
  counted (ReqDex 65 on the L52 import, exact).
- PoB's per-hit ranges (`MainHand.PhysicalMin` etc.) include enemy armour; in-game tooltips don't.
  Compare with enemy armour 0 and no boss. Armour also makes one big hit lose less than two small ones.
- PoB applied a skill's own `attackTime` only to the off hand; the main hand now uses it too
  (`CalcOffence.lua`). Changes every main-hand skill with its own attack time (Supercharged Slam,
  Perfect Draw, sword Parry): not checked.
- Config `count` placeholders (`defaultPlaceholderState`) are applied as values when the box is empty.
- 1.0 removed the 0.5 two-handed sword names (Ancient Greatblade, Keen/Iron Greatsword, Blessed
  Claymore); armour bases from our stages still exist. Rippled Longsword and Bastard Sword are in.
- **Character panel vs fork (2026-12-13, L44, Act 3 town):** life 1085, mana 324, armour 1906, attributes 106/93/22, mana regen 13 match once the import's config ticks the quest rewards (Candlemass +20 life; resists 69/24/9/8 at −20 with Beira, Sisters of Garukhan and Blackjaw; Dennis confirmed all Act 1–3 rewards, so the wiki's Act 3 penalty −20 holds). A character import has no quest rewards ticked. Spirit is quest-only too. Small gaps left: evasion 33 vs 30, movement speed +4.5% vs +5%.
- **Squire panel in the hideout (2026-12-13):** only the Squire's Earthrend Fissures tab uses the Squire's own stats (crit 5.5%, Armour Break 14, no accuracy line). Its Buried Blade tabs and Intimidate's Shockwave tab show your accuracy (1125) and Armour Break 15, so they are computed with your stats, like the gem tooltip in your own panel. Fissures 43–68 (phys 16–31, fire 14–19, cold 13–18), avg 58.55, 83.73 DPS: **exact** with the Squire's current gear (`playtest/squire-items-2026-12-13.txt` in the build folder) once the Squire's gems stopped taking *your* gear's +2 to melee skills: they take the Squire's own (its 12-12 sword had +2 too, which hid this; Engage's level 8 then came from the Squire's sword). Open: Squire Fissures rate 1.408/s vs game 1.43/s (−1.5%).
- **Squire stats panel (2026-12-13, hideout, Squire level 43):** life 676, regen 142.9, Str/Dex/Int 157/141/66, resists 30/30/69/0 exact with Skewer socketed (each socketed gem adds its attributes); armour 869 vs 867, evasion 518 vs 516. The Squire's Skewer tab shows no Damage section, only Armour Break 14; the data makes Skewer a hit (fork 128–202 on the Squire), so whether it deals damage is open.
- **Wave of Justice (Honourbound Blade) takes melee modifiers** (2026-12-13): the export had no flags; with attack/melee/area the fork gives 407–759 phys, 31–55 fire, avg 657.3 = game.
- **War Banner (2026-12-13, gem with Prolonged Duration I):** game duration 17.16 s = 10 s × 1.32 (tree) × 1.30; radius 5.4 m; 25% more attack damage, 50% increased accuracy, 25% increased attack speed, Glory 100% of monster power per attack hit. The fork applies all three buffs; its duration was 18.48 s because upstream's parse of "Buffs on you expire 10% slower" (Prolonged Assault) raised every Buff skill's duration, banners included. Banners are now excluded (`ModParser.lua` + `ModCache.lua`): 17.19 s (tick rounding).
- **Skewer socketed on the Squire breaks GGG's character API** (Dennis's bisect, 2026-12-13): `/character/poe2/<name>` answers HTTP 500 `{"error":{"code":4,"message":"Internal error"}}` while Skewer is in a Squire skill slot; with it removed the import works. Import without it, then add Skewer to the Summon Squire group by hand (same gem level as the other Squire gems).
- The PoE API character answer has no Squire equipment (only the Summon Squire gem with Engage and
  Intimidate). Squire gear is entered by hand.
- **A Squire gem's tooltip in your own skill panel is computed as if you used it** (your weapon, tree and
  gem levels): Engage 184–342 and Explosion 290–539 come out exact on the player in the fork. The game's
  Intimidate shockwave 113–211 was such a tooltip, so it was never a target for the Squire's 23–47.
  Calibrate Squire skills only on the Squire panel.
- **The Squire panel shows your own stats in town** (the Squire does not spawn there); read it in the hideout or
  a map. In the hideout its Engage tabs are the Squire's, but its Intimidate Shockwave tab is your own
  (2026-12-12).
- Two Engage tooltips exist. The gem tooltip in your skill panel (184–342) uses *your* weapon and stats
  (accuracy 704, your sword's Armour Break). The Squire panel (33–68) uses the Squire's: calibrate on that.
- The Squire panel shows hits without its "20% more per different skill used in 8 s" (it has used none
  out of combat): 33–68 = weapon × 1.04 × (1 + 15% − 0) exactly, no 20%.
- Not modelled: Toughness ("combined life +%" goes to Toughness, not life; your minion life nodes still
  raise its life here), supports on its skills (PoB applies the group's supports, if any), Squire AI.
- Bleeding changed in 1.0 (patch notes l.1050–1052): 30% of the hit's physical damage per second (was 15%),
  8 s on monsters (players and minions keep 5 s). Upstream `dev` has both (`BleedingHitDamagePercentPerMinute`
  1800, `BaseBleedingDuration` 8); PoB 0.25.0, the workshop's engine, still has 15% / 5 s.
- Only the strongest bleed counts; PoB's bleed DPS (238.7 on the test character's Explosion) is above the tooltip's
  average because it rolls toward the top of the range when hits overlap and includes crits. The tooltip's
  range is per hit, no crit.
- Galvanising Blades counts blades in presence, not within 2 m (`shortcut:` comment in `SkillStatMap.lua`).
  The Squire would get the buff but not the blade count (the multiplier lives on the player).
- Data files use CRLF; write them with `newline="\r\n"` (wire.py does).

## 1.0 campaign data (Acts 5-6)

- `src/Data/QuestRewards.lua`: 0.5's Interludes (its "Act 5" and "Act 6") replaced by the 1.0 Acts 5-6
  (2026-12-12; public campaign trackers): Act 5 Restoring the Supply (5% life, area 55), Dear Veronica (+2,
  56), The Blighted (+40 Spirit, 58), Pleasure and Pain (+2, 59; the boss is disputed between sources);
  Act 6 Oriana (+2, 63), The Beast (+2, 64). PoB adds an act's points once the character level reaches the
  highest area level of that act's point quests (`Build.lua`). Upstream still has 0.5 data; on a merge,
  keep ours until upstream ships 1.0 Acts 5-6. Not checked in game. Act 4's Isle of Kin reward is also
  disputed (points or +10% lightning resistance); unchanged here.
- **Character import keeps the build's quest rewards (2026-12-14, `src/Classes/ImportTab.lua`).** The import
  re-derives every reward from the character's `quest_stats` and used to switch off each one it could not
  match; one import of the test character came in with all nine yes/no rewards off and every choice reward
  at None. Rewards are permanent, so the import now only adds them: an unmatched yes/no reward or choice keeps
  the build's own setting. Caveat: importing a different, less advanced character into a build keeps that
  build's rewards. The +Spirit disambiguation table named 0.5's Lythara (+40); now The Blighted (1.0 Act 5,
  +40), so a 40/70/100 total ticks it. Tests: `spec/System/TestImportTab_spec.lua` (new "keeps the build's
  rewards…"; the quest tests start from a build with no rewards). Four older quest tests still name 0.5's
  Seven Pillars, which the 1.0 data no longer has: they fail since the Acts 5-6 change and need 1.0 cases.

## Open, in order

1. Squire in the PoB window: check the minion item set and minion skill dropdowns (only headless
   runs so far). Intimidate on the Squire: the game shows its shockwave with your stats. Find out in game
   whether the Squire's warcry empowers your melee attacks (buff on you, shockwaves from your hits); if so,
   model the shockwave as yours, not the Squire's.
2. Optional cleanup: the workshop shim's `SWORD_GEMS`, Squire layer and support patches now only serve PoB
   0.25.0 (on the fork they step aside, server `2f97ee2`). Delete them with their tests once no build needs
   the sword skills on 0.25.0.
3. When upstream PoB wires these skills: merge, compare with our numbers, drop our versions.
   **Upstream's inferred flags adopted 2026-12-18** (#2750, `#flags auto`) on every wired set; all specs say
   `"flags": ["auto", ...]`, our statMaps and baseMods stay. A probe build (the test character plus one group per
   wired gem, 71 stat sets) gave identical numbers on all but three sets, which changed with the switch (owner's
   call, to match upstream): **Worldcutter Blood-Enhanced** and **Blade Plunge Blood Ground** are DoT only
   (`hit = false`: the hit belongs to the base set; in game the Blood-Enhanced tab shows the Strike's hit, i.e.
   Blood Stance = the normal Strike + Blood Ground, so read the hit on Strike), and **Blade Plunge Lightning Bolts**
   takes melee modifiers (+30% hit; not checked in game). Worldcutter Strike's `channelRelease` changes nothing (probe).
4. Lead the Crusade (Knight, node 52121): **damage resolved 2026-12-15** by upstream (#2806): with config
   "# of nearby Rare or Unique Enemies" = 1 (`multiplierNearbyRareOrUniqueEnemies`) the L90 endgame plan's Worldcutter
   goes 83,677 → 96,657 (+15.5%, as our custom mod). Its "15% less Damage taken" line does not move TotalEHP: not checked
   whether it applies. The Glory line still does not parse.
5. Squire gear that acts on "Allies in your Presence" (Leer Cast's 50% increased damage, an ally sceptre's added
   damage and resistances) does not reach the player: no change with the item in the Squire's item set
   (2026-12-13). In game, Lochtonial Caress's charge sharing from the Squire does reach the player. Model the Squire's
   presence auras on the player, as PoB does for aura-granting minions.
