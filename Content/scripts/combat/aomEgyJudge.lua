-- Judgement (faction skill two, S7): attached like Empowerment (BATTLE_EVENT_TRIGGER aomEgyJudge in the skill, inherited by the whole army); the level is read from the hidden AOM_EGY_JUDGE_LV 1-3.
--   Weighing of the heart: when a friendly level 1 or 2 stack (human units and their consecrated forms, excluding summoned units and clones) is wiped out, its heart is weighed once, success chance 20% / 35% / 50% (Soldier Monument AOM_EGY_MON_SOLDIER another +10%, grail Gate of Eternity AOM_EGY_GRAIL another +25%; level 2 units another +5%);
--     If it passes, it returns as Mummies at the start of the next round (summoned, leave after battle), count = half the original stack's total HP ÷ Mummy HP, no minimum (HP short of one unit is kept and added to the next stack's);
--     First Aid combo (AOM_EGY_JUDGE_AID) 25% more; Empowerment combo (Empowerment learned, AOM_EGY_EMPOWER_LV): the returning stack is empowered that round (at the Empowerment level).
--     When the Pharaoh Monument is built, a wiped-out Pharaoh's Guard is taken over by the Son of Osiris revival and is not weighed.
--   Minions: enemy living units killed by friendly myth units (AOM_EGY_MYTH) have a 10% / 15% / 20% chance that one third of the killed HP becomes Minions (Necromancy combo AOM_EGY_JUDGE_NECRO another +50%);
--     summoned when this stack's action ends, and merged into the Minion stack already on the field (as with Curse of the Mummy).
-- Pending Mummies are recorded on this side's lowest-ID living stack (hidden AOM_EGY_JUDGE_HP, storing HP).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
local function boost(u)      -- Chance added by Insight (0 without Insight installed)
	local ok, v = pcall(function() return u:getBonusesValue({ type = "CHANGECHANCE_BOOST" }) end)
	return ok and v or 0
end
Script.__index = Script

local MUMMY, MINION = "aom-egyptian:aomEgyMummy", "aom-egyptian:aomEgyMinion"
local RATE, RAISE = { 20, 35, 50 }, { 10, 15, 20 }
local function lv(u) return math.min(3, u:getBonusesValue({ type = "AOM_EGY_JUDGE_LV" })) end
local function leaderOf(battle, side)
	local best = nil
	for _, x in ipairs(battle:getUnitsIf(function(x) return x:isAlive() and not x:isGhost() and not x:isTurret() and x:getSide() == side end)) do
		if best == nil or x:unitID() < best:unitID() then best = x end
	end
	return best
end
local function man(u) return u:creatureLevel() <= 2 and not u:hasBonuses({ type = "AOM_EGY_MYTH" }) and not u:isClone() and not u:copy():isSummoned() and not u:isTurret()
	and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end

function Script:onDeath(server, battle, unit, other)
	if unit:isAlive() or unit:isGhost() or not man(unit) then return end
	if unit:hasBonuses({ type = "AOM_EGY_AFTERLIFE" }) and not unit:hasBonuses({ type = "AOM_EGY_AFTERLIFE_USED" }) then return end      -- Gate of the Afterlife takes over first (grail spell, aomEgyAfterlife.lua)
	if unit:hasBonuses({ type = "AOM_EGY_MON_PHARAOH" }) and unit:getCreature():getJsonKey():find("aomEgyPharaoh") then return end      -- Pharaoh's Guard with the Pharaoh Monument: taken over by the Son of Osiris revival
	local l = lv(unit)
	local rate = (l > 0 and RATE[l] or 0) + (unit:hasBonuses({ type = "AOM_EGY_MON_SOLDIER" }) and 10 or 0) + (unit:hasBonuses({ type = "AOM_EGY_GRAIL" }) and 25 or 0)
	if rate > 0 then rate = rate + 5 * (unit:creatureLevel() - 1) end      -- Yu 2026-11-30: higher creature level makes it easier (level 2 +5%)
	if rate <= 0 or not G.real(server) then return end
	local hp = unit:getBaseAmount() * unit:getMaxHealth() / 2
	if unit:hasBonuses({ type = "AOM_EGY_JUDGE_AID" }) then hp = hp * 1.25 end
	local host = leaderOf(battle, unit:getSide())
	rate = rate * (1 + boost(unit) / 100)      -- Insight (changechanceskill)
	if server:rngInt(1, 100) > rate then
		G.log(server, battle, 18, { G.name(unit) }, {})
		return
	end
	if host == nil then return end
	local have = host:getBonusesValue({ type = "AOM_EGY_JUDGE_HP" })
	G.drop(server, battle, host, "AOM_EGY_JUDGE_HP"); G.add(server, battle, host, { type = "AOM_EGY_JUDGE_HP", val = math.floor(have + hp), hidden = true })
	G.log(server, battle, 17, { G.name(unit) }, {})
end
function Script:onRoundStart(server, battle, unit)
	local have = unit:getBonusesValue({ type = "AOM_EGY_JUDGE_HP" })
	if have <= 0 or not unit:isAlive() then return end
	local c = LIBRARY:getCreatureByName(MUMMY)
	if c == nil then return end
	local n = math.floor(have / c:getMaxHealth())
	if n < 1 then return end      -- No minimum: anything short of one unit is kept
	G.drop(server, battle, unit, "AOM_EGY_JUDGE_HP")
	local rest = have - n * c:getMaxHealth()
	if rest > 0 then G.add(server, battle, unit, { type = "AOM_EGY_JUDGE_HP", val = math.floor(rest), hidden = true }) end
	local side = unit:getSide()
	local pos = battle:getAvailableHex(c, side)
	if not pos or not pos:isValid() then return end
	server:addUnit(battle, { count = n, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then
		G.anim(server, battle, { u }, G.FX.minion, true)
		if unit:getBonusesValue({ type = "AOM_EGY_EMPOWER_LV" }) > 0 then      -- Empowerment combo: counts once Empowerment is learned
			local E = require("aom-egyptian:combat/aomEgyEmpower")
			local el = math.max(1, math.min(3, unit:getBonusesValue({ type = "AOM_EGY_EMPOWER_LV" })))
			local T = { { 2, 0 }, { 3, 1 }, { 4, 1 } }
			E.empower(server, battle, u, T[el][1], T[el][2], false)
		end
	end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 19, { c:getNameTextID(n) }, { n })
end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.targets or not unit:hasBonuses({ type = "AOM_EGY_MYTH" }) then return end
	local l = lv(unit)
	if l <= 0 then return end
	local gain = 0
	for _, t in ipairs(payload.targets) do
		local v = t.unit
		if v and battle:isHostile(unit, v) and (t.killed or 0) > 0 and v:isLiving() and not v:copy():isSummoned() then
			gain = gain + t.killed * v:getMaxHealth() / 3
		end
	end
	if gain <= 0 or not G.real(server) or server:rngInt(1, 100) > RAISE[l] * (1 + boost(unit) / 100) then return end
	if unit:hasBonuses({ type = "AOM_EGY_JUDGE_NECRO" }) then gain = gain * 1.5 end
	local cur = unit:getBonusesValue({ type = "AOM_EGY_JUDGEHP" })
	G.drop(server, battle, unit, "AOM_EGY_JUDGEHP"); G.add(server, battle, unit, { type = "AOM_EGY_JUDGEHP", val = math.floor(cur + gain), hidden = true })
end
function Script:onActionFinished(server, battle, unit, actor)
	local have = unit:getBonusesValue({ type = "AOM_EGY_JUDGEHP" })
	if have <= 0 or not unit:isAlive() then return end
	local c = LIBRARY:getCreatureByName(MINION)
	if c == nil then return end
	local n = math.floor(have / c:getMaxHealth())
	if n < 1 then return end
	G.drop(server, battle, unit, "AOM_EGY_JUDGEHP")
	local side = unit:getSide()
	local old = battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and u:getCreature():getJsonKey() == MINION and u:copy():isSummoned() end)
	local pos, count = nil, n
	if #old > 0 then pos, count = old[1]:getPosition(), n + old[1]:getCount(); server:removeUnit(battle, old[1])
	else pos = battle:getAvailableHex(c, side); if not pos or not pos:isValid() then return end end
	server:addUnit(battle, { count = count, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then G.anim(server, battle, { u }, G.FX.minion, true) end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 20, { G.name(unit), c:getNameTextID(n) }, { n })
end
return Script
