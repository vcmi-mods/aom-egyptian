-- Uraeus (grand prize of the Treasure Vault trial, S7): next to each friendly stack (except war machines, arrow towers and summoned units) summons a stack of Wadjets (summoned, leave after battle), spell power snakes in total, split evenly among the stacks (the remainder goes to the first stacks, S16 audit); once per battle (per side).
--   The Wadjets' own abilities (ranged, venom lowers the target's Defense and poisons) are in the creature table.
local Base = require("spells/spellEffect")
local Sac = require("spells/aomEgyCommon")
local P = require("lib/kadAiProxy")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local SNAKE, DONE = "aom-egyptian:aomEgyWadjet", "AOM_EGY_URAEUS_DONE"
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
	local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
	if used(mechanics) then return end
	if not Sac.real(server) then      -- AI simulation: Attack +3 for every friendly stack (three rounds), so the AI recognizes the weight of this spell
		for _, d in ipairs(target) do if d.unit then P.buff(server, battle, d.unit, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 3, turns = 3 }) end end
		return
	end
	-- Full-field animation: 8th cell of the bottom row (y = 10) (full-field image 820×1012, battlefield in the top-left corner, tool/screen_fx.py); no deferred, the Wadjets appear after it plays
	if self.screen then
		local arr = battle:getAllPossibleHexes()
		for i = 1, arr:size() do
			local h = arr:at(i)
			if h:getY() == 10 and h:getX() == 8 then server:showBattleAnimation(battle, { { hex = h } }, self.screen, "", 1.0, false) break end
		end
	end
	local snake = LIBRARY:getCreatureByName(SNAKE)
	local total = math.max(1, math.floor(mechanics:applySpecificSpellBonus(mechanics:getEffectValue())))
	local alive = {}
	for _, d in ipairs(target) do if d.unit and d.unit:isAlive() then alive[#alive + 1] = d.unit end end
	local made, list, sum = 0, {}, 0
	for i, u in ipairs(alive) do
		local n = math.floor(total / #alive) + ((i <= total % #alive) and 1 or 0)
		if n > 0 then
			local p = battle:getAvailableHex(snake, side, u:getPosition())
			if p and p:isValid() then
				server:addUnit(battle, { count = n, type = snake, side = side, position = p, summoned = true })
				local nu = battle:getUnitByPos(p, true)
				if nu then
					made = made + 1; sum = sum + n; list[#list + 1] = { unit = nu }
					server:addUnitBonus(battle, nu, { type = DONE, val = 1, hidden = true, duration = ENUM.BonusDuration.oneBattle,
						sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber }, false)
				end
			end
		end
	end
	if self.animation and #list > 0 then server:showBattleAnimation(battle, list, self.animation, "", 1.0, true) end
	server:refreshBattleUnits(battle)
	server:appendLog(battle, { append = { "core.bonus.AOM_EGY_LOG.description.15" }, replaceStrings = {}, replaceNumbers = { made, sum } })
end
return Script
