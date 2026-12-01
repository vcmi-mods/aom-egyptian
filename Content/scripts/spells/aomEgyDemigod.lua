-- Demigod (Osiris, S7): turns one friendly level 1 or 2 stack (human units and consecrated forms) into Sons of Osiris until the end of battle; once per battle (per side).
--   Count: original stack's total HP × spell power ÷ 4 % ÷ HP of one Son of Osiris, at least 1 (S16 audit) (spell power = power × power + levelPower, including affinity).
--   Works like the Greek pig transformation: the original stack leaves the field and a stack of Sons of Osiris is placed in its spot (summoned, leaves after battle); the original stack does not come back (the original god power is also a permanent transformation).
local Base = require("spells/spellEffect")
local Sac = require("spells/aomEgyCommon")
local P = require("lib/kadAiProxy")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local SON, DONE = "aom-egyptian:aomEgySonOfOsiris", "AOM_EGY_DEMIGOD_DONE"
local function used(mechanics)
	local side = mechanics:getCasterSide()
	return #mechanics:getBattle():getUnitsIf(function(u) return u:getSide() == side and u:hasBonuses({ type = DONE }) end) > 0
end
function Script:isValidTarget(mechanics, unit)
	return unit:isAlive() and unit:getSide() == mechanics:getCasterSide() and Sac.passes("man", unit)
end
function Script:applicableGeneral(mechanics, problem)
	if used(mechanics) then problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget) return false end
	return true
end
function Script:applicableTarget(mechanics, problem, target)
	for _, d in ipairs(target) do
		local u = d.unit or (d.hex and mechanics:getBattle():getUnitByPos(d.hex, true))
		if u and self:isValidTarget(mechanics, u) then return true end
	end
	problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget)
	return false
end
function Script:apply(mechanics, server, target)
	local battle = mechanics:getBattle()
	for _, d in ipairs(target) do
		local u = d.unit or (d.hex and battle:getUnitByPos(d.hex, true))
		if u and self:isValidTarget(mechanics, u) and not used(mechanics) then
			local son = LIBRARY:getCreatureByName(SON)
			local pct = mechanics:applySpecificSpellBonus(mechanics:getEffectValue()) / 4
			local n = math.max(1, math.floor(u:getAvailableHealth() * pct / 100 / math.max(1, son:getMaxHealth())))
			if P.trial(server) then P.buff(server, battle, u, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 10, turns = 3 }) return end
			local side, pos, nm = u:getSide(), u:getPosition(), u:getCreature():getNameTextID(u:getCount())
			server:removeUnit(battle, u)
			local p = pos
			if p == nil or not p:isValid() or battle:getUnitByPos(p, true) ~= nil then p = battle:getAvailableHex(son, side, pos) end
			server:addUnit(battle, { count = n, type = son, side = side, position = p, summoned = true })
			local nu = battle:getUnitByPos(p, true)
			if nu then
				server:addUnitBonus(battle, nu, { type = DONE, val = 1, hidden = true, duration = ENUM.BonusDuration.oneBattle,
					sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber }, false)
				if self.animation then server:showBattleAnimation(battle, { { unit = nu } }, self.animation, "", 1.0, true) end
			end
			server:refreshBattleUnits(battle)
			server:appendLog(battle, { append = { "core.bonus.AOM_EGY_LOG.description.14" }, replaceStrings = { nm }, replaceNumbers = { n } })
			return
		end
	end
end
return Script
