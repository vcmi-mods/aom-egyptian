-- Monument to the Gods (S8): at the start of each round, units carrying this trigger restore val% of the stack's maximum HP (default 5%; can resurrect dead individuals; arrow towers excluded).
-- The whole army carries it, each applying its own; the battle log line is reported once by this side's representative (the stack with the lowest ID).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or unit:isTurret() then return end
	local pct = self.val or 5
	if G.leader(battle, unit) then G.log(server, battle, 23, {}, { pct }) end
	local lost = unit:getBaseAmount() * unit:getMaxHealth() - unit:getAvailableHealth()
	if lost <= 0 then return end
	local hp = math.min(lost, math.max(1, math.floor(unit:getBaseAmount() * unit:getMaxHealth() * pct / 100)))
	-- 2026-12-13 (QA14): play the animation only if something was actually restored; refresh only in the real battle
	if (server:healUnit(battle, unit, hp, ENUM.HealLevel.resurrect, ENUM.HealPower.permanent) or 0) <= 0 then return end
	G.anim(server, battle, { unit }, G.FX.heal, true); if G.real(server) then server:refreshBattleUnits(battle) end
end
return Script
