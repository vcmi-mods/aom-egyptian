-- Rain of the Nile (Ra's rain, S7): all friendly units (except war machines) immediately restore spell power HP, then once more at the start of each of the next "turns" - 1 rounds (combat/aomEgyRain).
-- Patron affinity: one more round (the +25% damage and healing comes from the hero specialty's SPECIFIC_SPELL_DAMAGE, already included in applySpecificSpellBonus).
-- The fire damage reduction during the rain is the second effect in the spell table (aomEgyTimed), not here.
local Base = require("spells/spellEffect")
local Sac = require("spells/aomEgyCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function ours(mechanics)
	local side = mechanics:getCasterSide()
	return mechanics:getBattle():getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and not u:isTurret()
		and not u:hasBonuses({ type = "SIEGE_WEAPON" }) end)
end
function Script:applicableGeneral(mechanics, problem)
	if #ours(mechanics) > 0 then return true end
	problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget)
	return false
end
function Script:applicableTarget(mechanics, problem, target) return true end
function Script:transformTarget(mechanics, aimPoint, spellTarget)
	local out = {}
	for _, u in ipairs(ours(mechanics)) do out[#out + 1] = { unit = u, hex = u:getPosition() } end
	return out
end
function Script:adjustAffectedHexes(mechanics, hexes, spellTarget) return hexes end
function Script:apply(mechanics, server, target)
	local battle = mechanics:getBattle()
	local val = mechanics:applySpecificSpellBonus(mechanics:getEffectValue())
	local left = (self.turns or 3) - 1 + (Sac.favoured(self, mechanics) and 1 or 0) + Sac.monTurns(mechanics)
	local list = {}
	for _, d in ipairs(target) do
		local u = d.unit
		if u and u:isAlive() then
			server:healUnit(battle, u, val, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
			list[#list + 1] = { unit = u }
			if Sac.real(server) and left > 0 then
				local old = u:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b) return b:getStacking() == "aomEgyRainLeft" end)
				if old:size() > 0 then server:removeUnitBonuses(battle, u, old) end
				server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aom-egyptian:aomEgyRainLeft", val = val, hidden = true, stacking = "aomEgyRainLeft",
					sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = left, val = val } }, false)
			end
		end
	end
	if self.animation and Sac.real(server) and #list > 0 then server:showBattleAnimation(battle, list, self.animation, "", 1.0, true) end
	if Sac.real(server) then server:refreshBattleUnits(battle) end
end
return Script
