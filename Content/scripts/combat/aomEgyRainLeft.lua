-- Lingering rain of Rain of the Nile (attached by spells/aomEgyRain.lua): restores val HP at the start of each round, removed after left rounds.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	local mine = unit:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b) return b:getStacking() == "aomEgyRainLeft" end)
	if mine:size() > 0 then server:removeUnitBonuses(battle, unit, mine) end
	if not unit:isAlive() or unit:isGhost() then return end
	local val, left = self.val or 0, (self.left or 1) - 1
	if val > 0 then
		server:healUnit(battle, unit, val, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
		G.anim(server, battle, { unit }, "aom/egy/fx/spRainHeal.json", true); server:refreshBattleUnits(battle)
		if G.leader(battle, unit) then G.log(server, battle, 13, {}, { val }) end
	end
	if left > 0 then
		server:addUnitBonus(battle, unit, { type = "BATTLE_EVENT_TRIGGER", subtype = "aomEgyRainLeft", val = val, hidden = true, stacking = "aomEgyRainLeft",
			sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = left, val = val } }, false)
	end
end
return Script
