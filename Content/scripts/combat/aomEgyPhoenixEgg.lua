-- Phoenix egg of the Temple of the Benu (S8): the egg the hero collected at the temple (ONE_BATTLE trigger on the hero, inherited by the whole army) hatches at the start of round val (default 3),
-- summoning a stack of Phoenixes (summoned, leave after battle), count = hero level ÷ 5, at least 1 (hero level read from AOM_EGY_EGG_LV).
-- The round count is recorded on every stack (AOM_EGY_EGG_ROUND); only this side's representative (the lowest-ID stack) hatches it once, after which the whole army records AOM_EGY_EGG_DONE.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local PHOENIX = "aom-egyptian:aomEgyPhoenix"
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or unit:isTurret() or unit:hasBonuses({ type = "AOM_EGY_EGG_DONE" }) then return end
	local r = unit:getBonusesValue({ type = "AOM_EGY_EGG_ROUND" }) + 1
	G.drop(server, battle, unit, "AOM_EGY_EGG_ROUND"); G.add(server, battle, unit, { type = "AOM_EGY_EGG_ROUND", val = r, hidden = true })
	if r < (self.val or 3) or not G.leader(battle, unit) then return end
	local side = unit:getSide()
	for _, u in ipairs(battle:getUnitsIf(function(x) return x:isAlive() and not x:isGhost() and x:getSide() == side end)) do
		G.add(server, battle, u, { type = "AOM_EGY_EGG_DONE", val = 1, hidden = true })
	end
	local c = LIBRARY:getCreatureByName(PHOENIX)
	if c == nil then return end
	local count = math.max(1, math.floor(unit:getBonusesValue({ type = "AOM_EGY_EGG_LV" }) / 5))
	local pos = battle:getAvailableHex(c, side)
	if not pos or not pos:isValid() then return end
	server:addUnit(battle, { count = count, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then
		G.add(server, battle, u, { type = "AOM_EGY_EGG_DONE", val = 1, hidden = true })
		G.anim(server, battle, { u }, G.FX.sun, true)
	end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 22, { c:getNameTextID(count) }, { count })
end
-- Round 1: at the start of round 1 the engine only fires onBattleStart; onRoundStart fires from round 2 on, so this also runs once when the battle starts.
Script.onBattleStart = Script.onRoundStart
return Script
