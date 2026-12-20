-- Gate of the Afterlife (grail spell, S11, Yu 2026-11-30): the Gate of Eternity atop the Great Pyramid of Giza opens and golden light sweeps over the battlefield (full-field animation).
--   Each friendly stack (except summoned units, clones, war machines and arrow towers), the first time in this battle it is wiped out, revives in place once: count = count at battle start × (40% + power × 2%), at most 100%; after reviving Attack and Defense +2.
--   Once per battle (per side). The actual revival is in combat/aomEgyAfterlife.lua.
local Base = require("spells/spellEffect")
local Sac = require("spells/aomEgyCommon")
local P = require("lib/kadAiProxy")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local DONE, MARK = "AOM_EGY_AFTERLIFE_DONE", "AOM_EGY_AFTERLIFE"
local function used(mechanics)
	local side = mechanics:getCasterSide()
	return #mechanics:getBattle():getUnitsIf(function(u) return u:getSide() == side and u:hasBonuses({ type = DONE }) end) > 0
end
local function hosts(mechanics)
	local side = mechanics:getCasterSide()
	return mechanics:getBattle():getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and not u:isTurret()
		and not u:hasBonuses({ type = "SIEGE_WEAPON" }) and not u:copy():isSummoned() and not u:isClone() end)
end
function Script:applicableGeneral(mechanics, problem)
	if used(mechanics) or #hosts(mechanics) == 0 then problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget) return false end
	return true
end
function Script:applicableTarget(mechanics, problem, target) return true end
function Script:transformTarget(mechanics, aimPoint, spellTarget)
	local out = {}
	for _, u in ipairs(hosts(mechanics)) do out[#out + 1] = { unit = u, hex = u:getPosition() } end
	return out
end
function Script:adjustAffectedHexes(mechanics, hexes, spellTarget) return hexes end
function Script:apply(mechanics, server, target)
	local battle = mechanics:getBattle()
	if used(mechanics) then return end
	if not Sac.real(server) then      -- AI simulation: Defense +3 for every friendly stack (three rounds), so the AI recognizes the weight of this spell
		for _, d in ipairs(target) do if d.unit then P.buff(server, battle, d.unit, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 3, turns = 3 }) end end
		return
	end
	if self.screen then      -- Full-field animation: 8th cell of the bottom row (y = 10) (full-field image 820×1012, battlefield in the top-left corner, tool/screen_fx.py)
		local arr = battle:getAllPossibleHexes()
		for i = 1, arr:size() do
			local h = arr:at(i)
			if h:getY() == 10 and h:getX() == 8 then server:showBattleAnimation(battle, { { hex = h } }, self.screen, "", 1.0, false) break end
		end
	end
	local pct = math.min(100, math.floor(mechanics:applySpecificSpellBonus(mechanics:getEffectValue())))
	local n = 0
	for _, d in ipairs(target) do
		local u = d.unit
		if u and u:isAlive() then
			server:addUnitBonus(battle, u, { type = DONE, val = 1, hidden = true, duration = ENUM.BonusDuration.oneBattle, sourceType = ENUM.BonusSource.other,
				valueType = ENUM.BonusValueType.baseNumber }, false)
			server:addUnitBonus(battle, u, { type = MARK, val = pct, hidden = true, duration = ENUM.BonusDuration.oneBattle, sourceType = ENUM.BonusSource.other,
				valueType = ENUM.BonusValueType.baseNumber, stacking = "aomEgyAfterlifeMark" }, false)
			server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aom-egyptian:aomEgyAfterlife", val = 1, hidden = true, duration = ENUM.BonusDuration.oneBattle,
				sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, stacking = "aomEgyAfterlife" }, false)
			n = n + 1
		end
	end
	if self.animation and #target > 0 then server:showBattleAnimation(battle, target, self.animation, "", 1.0, true) end
	server:refreshBattleUnits(battle)
	server:appendLog(battle, { append = { "core.bonus.AOM_EGY_LOG.description.25" }, replaceStrings = {}, replaceNumbers = { n, pct } })
end
return Script
