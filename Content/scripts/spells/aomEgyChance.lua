-- Night of the Eclipse's "spell chance +pct%" (S7, Yu 2026-11-30: borrowing Insight changechanceskill's approach):
--   Insight adds, for each "cast on attack" ability (SPELL_AFTER_ATTACK / SPELL_BEFORE_ATTACK), a PERCENT_TO_ALL bonus of the same type and spell, raising the chance proportionally;
--   here, for each friendly stack (picked by filter), the same bonus is added to each of these abilities it already has, for "turns" rounds (one more with patron affinity);
--   also adds Insight's hidden CHANGECHANCE_BOOST (script-based chance abilities read it themselves, aomEgyCommon.boosted); skipped when Insight is not installed in the collection.
local Base = require("spells/spellEffect")
local Sac = require("spells/aomEgyCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local KINDS = { "SPELL_AFTER_ATTACK", "SPELL_BEFORE_ATTACK" }
local function ours(self, mechanics)
	local side = mechanics:getCasterSide()
	return mechanics:getBattle():getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and Sac.passes(self.filter, u) end)
end
function Script:applicableGeneral(mechanics, problem)
	if #ours(self, mechanics) > 0 then return true end
	problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget)
	return false
end
function Script:applicableTarget(mechanics, problem, target) return true end
function Script:transformTarget(mechanics, aimPoint, spellTarget)
	local out = {}
	for _, u in ipairs(ours(self, mechanics)) do out[#out + 1] = { unit = u, hex = u:getPosition() } end
	return out
end
function Script:adjustAffectedHexes(mechanics, hexes, spellTarget) return hexes end
function Script:apply(mechanics, server, target)
	if not Sac.real(server) then return end
	local battle, key = mechanics:getBattle(), mechanics:getSpell():getJsonKey()
	local pct, turns = self.pct or 20, (self.turns or 3) + (Sac.favoured(self, mechanics) and 1 or 0) + Sac.monTurns(mechanics)
	for _, d in ipairs(target) do
		local u = d.unit
		if u and u:isAlive() then
			local seen = {}
			for _, t in ipairs(KINDS) do
				u:getBonuses({ type = t }):filter(function(b)
					local st = b:getSubtype()
					if b:getValType() ~= ENUM.BonusValueType.percentToAll and not seen[t .. st] then seen[t .. st] = true end
					return false
				end)
			end
			for k, _ in pairs(seen) do
				local t, st = k:match("^(SPELL_[A-Z_]+_ATTACK)(.*)$")
				server:addUnitBonus(battle, u, { type = t, subtype = st, val = pct, valueType = ENUM.BonusValueType.percentToAll, duration = ENUM.BonusDuration.nTurns,
					turns = turns, sourceType = ENUM.BonusSource.spellEffect, sourceID = key, sourceSecondaryID = mechanics:getEffectLevel() }, false)
			end
			pcall(function()
				server:addUnitBonus(battle, u, { type = "CHANGECHANCE_BOOST", val = pct, hidden = true, valueType = ENUM.BonusValueType.baseNumber,
					duration = ENUM.BonusDuration.nTurns, turns = turns, sourceType = ENUM.BonusSource.spellEffect, sourceID = key, sourceSecondaryID = mechanics:getEffectLevel() }, false)
			end)
		end
	end
end
return Script
