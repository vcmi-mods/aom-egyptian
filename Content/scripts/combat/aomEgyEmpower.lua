-- Empowerment (faction skill one, S7): at the start of each round, the hero automatically empowers the friendly stacks with the most total HP (excluding war machines and arrow towers): Attack and Defense +a, Speed +s, for 1 round.
-- Attached via: Egyptian class heroes' specialties carry BATTLE_EVENT_TRIGGER aomEgyEmpower (inherited by the whole army) and the hidden AOM_EGY_PHARAOH; skill level read from the hidden AOM_EGY_EMPOWER_LV 1-3:
--   Skill not learned: every other round (rounds 1, 3, 5...) empowers 1 stack, +1; Basic 1 stack +2; Advanced 1 stack +3, Speed +1; Expert 2 stacks +4, Speed +1.
--   Pharaoh Monument (AOM_EGY_MON_PHARAOH) and Night of the Eclipse (AOM_EGY_ECLIPSE) each empower 1 more stack; Tactics combo (AOM_EGY_EMP_TACT) 1 more stack in the first round.
--   Combos: an empowered Pharaoh's Guard gets another +1 Attack and Defense; Leadership (AOM_EGY_EMP_LEAD): empowered stacks get Morale +1.
-- Resolved only once per round: by this side's lowest-ID living stack (aomEgyLib.leader); the round number is recorded on the hidden AOM_EGY_EMP_ROUND.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local TABLE = { [0] = { 1, 1, 0 }, [1] = { 1, 2, 0 }, [2] = { 1, 3, 1 }, [3] = { 2, 4, 1 } }
local PHARAOH_GUARD = { ["aomEgyPharaoh"] = true }
local M = {}
function M.empower(server, battle, u, a, s, lead)
	local st = "aomEgyEmpower"
	local plus = u:getCreature():getJsonKey():find("aomEgyPharaoh$") and 1 or 0      -- Pharaoh's Guard and its kad copies (kadMini_aom_egyptian_aomEgyPharaoh etc.)
	G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = a + plus, turns = 1, tag = st })
	G.add(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = a + plus, turns = 1, tag = st })
	if s > 0 then G.add(server, battle, u, { type = "STACKS_SPEED", val = s, turns = 1, tag = st }) end
	if lead then G.add(server, battle, u, { type = "MORALE", val = 1, turns = 1, tag = st }) end
	G.add(server, battle, u, { type = "AOM_EGY_EMPOWERED", val = a + plus, turns = 1, tag = st })
	return a + plus
end
Script.empower = M.empower
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or not G.leader(battle, unit) then return end
	if unit:getBonusesValue({ type = "AOM_EGY_PHARAOH" }) <= 0 and unit:getBonusesValue({ type = "AOM_EGY_EMPOWER_LV" }) <= 0 then return end
	-- The round number is recorded on every living stack of this side, so counting continues when the representative dies and is replaced (S16 audit)
	local mine = battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == unit:getSide() end)
	local round = 0
	for _, u in ipairs(mine) do round = math.max(round, u:getBonusesValue({ type = "AOM_EGY_EMP_ROUND" })) end
	round = round + 1
	for _, u in ipairs(mine) do G.drop(server, battle, u, "AOM_EGY_EMP_ROUND"); G.add(server, battle, u, { type = "AOM_EGY_EMP_ROUND", val = round, hidden = true }) end
	local lv = math.min(3, unit:getBonusesValue({ type = "AOM_EGY_EMPOWER_LV" }))
	if lv == 0 and round % 2 == 0 then return end
	local n, a, s = TABLE[lv][1], TABLE[lv][2], TABLE[lv][3]
	if unit:getBonusesValue({ type = "AOM_EGY_MON_PHARAOH" }) > 0 then n = n + 1 end
	if unit:getBonusesValue({ type = "AOM_EGY_ECLIPSE" }) > 0 then n = n + 1 end
	if round == 1 and unit:getBonusesValue({ type = "AOM_EGY_EMP_TACT" }) > 0 then n = n + 1 end
	local lead = unit:getBonusesValue({ type = "AOM_EGY_EMP_LEAD" }) > 0
	local side = unit:getSide()
	local list = battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and not u:isTurret() and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)
	table.sort(list, function(x, y) return x:getAvailableHealth() > y:getAvailableHealth() end)
	local done = {}
	for i = 1, math.min(n, #list) do
		local v = M.empower(server, battle, list[i], a, s, lead)
		done[#done + 1] = list[i]
		G.log(server, battle, 16, { G.name(list[i]) }, { v })
	end
	if #done > 0 then G.anim(server, battle, done, "aom/egy/fx/stEmpower.json", true); if G.real(server) then server:refreshBattleUnits(battle) end end      -- 2026-12-13 (QA14): refresh only in the real battle
end
-- Round 1: at the start of round 1 the engine only fires onBattleStart; onRoundStart fires from round 2 on, so this also runs once when the battle starts.
Script.onBattleStart = Script.onRoundStart
return Script
