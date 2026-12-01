-- Carry (three Roc forms): moves a friendly stack (the target) to the nearest empty hex next to the casting Roc.
--   Carry (with air shield) aomEgyCarryShield (Oracle Roc): the shield is the second effect in the spell table (timed, ranged damage taken -50%, 3 rounds), not here.
local Base = require("spells/spellEffect")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function hd(a, b)
	local y1, y2 = a:getY(), b:getY()
	local x1, x2 = a:getX() + math.floor(y1 / 2), b:getX() + math.floor(y2 / 2)
	local dx, dy = x2 - x1, y2 - y1
	if (dx >= 0 and dy >= 0) or (dx < 0 and dy < 0) then return math.max(math.abs(dx), math.abs(dy)) end
	return math.abs(dx) + math.abs(dy)
end
local function near(roc, h)      -- distance from the roc's hexes to hex h
	local rh, best = roc:getHexes(), 99
	for i = 1, rh:size() do best = math.min(best, hd(rh:at(i), h)) end
	return best
end
local function gap(roc, v)       -- distance between the two units
	local vh, best = v:getHexes(), 99
	for i = 1, vh:size() do best = math.min(best, near(roc, vh:at(i))) end
	return best
end
local function spot(battle, roc, v)       -- the free hex closest to the roc where the unit can stand
	local best, bd = nil, 99
	for _, h in ipairs(battle:getAllPossibleHexes()) do
		if h:isValid() and h:isAvailable() and battle:getUnitByPos(h, true) == nil and battle:isAccessibleForUnit(v, h) then
			local d = near(roc, h)
			if d >= 1 and d < bd then best, bd = h, d end
		end
	end
	return best
end
function Script:applicableTarget(mechanics, problem, target)
	if target == nil or #target == 0 or target[1].unit == nil then return false end
	local v, roc = target[1].unit, mechanics:getUnitCaster()
	if roc == nil or v:unitID() == roc:unitID() or v:getSide() ~= mechanics:getCasterSide() or v:isTurret() then return false end
	return true
end
function Script:apply(mechanics, server, target)
	local battle, roc = mechanics:getBattle(), mechanics:getUnitCaster()
	if roc == nil or target == nil or #target == 0 or target[1].unit == nil then return end
	local v = target[1].unit
	if gap(roc, v) > 1 then      -- the move last: nothing after it runs in a spell effect
		local h = spot(battle, roc, v)
		if h ~= nil then server:moveUnit(battle, v, h, true) end
	end
end
-- Carry: the cursor uses the engine's teleport cursor (S14)
--- The text copies the engine default (BattleSpellMechanics::describeTargetStep): on a unit "Cast X on Y" (core.genrltxt.27, Y singular or plural by count),
--- when it cannot be cast "Select a target for the spell" (23); on a hex "Cast X" (26); damage and healing estimates are appended as usual.
--- Steps (or modes) not listed in the table return nil and fall back to the engine default.
function Script:describeTargetStep(mechanics, partialTarget, hoveredHex)
	local CURSORS = { [1] = "combatTeleport" } -- step number -> cursor
	local AIM = { ["*"] = "creature" } -- target type of the first step (spell targetType)
	if hoveredHex == nil or not hoveredHex:isValid() or mechanics:isMassive() then return nil end
	local step = #partialTarget + 1
	local cursor = CURSORS[step]
	if cursor == nil then return nil end
	local spell = mechanics:getSpell()
	if step ~= 1 then return nil end
	local aim = AIM[spell:getJsonKey()] or AIM["*"]
	if aim ~= "creature" and aim ~= "location" then return nil end
	local spellName = spell:getNameTextID()
	if aim == "creature" then
		local battle = mechanics:getBattle()
		local unit = battle:getUnitByPos(hoveredHex, true) or battle:getUnitByPos(hoveredHex, false)
		local names = { spellName }
		if unit ~= nil then table.insert(names, unit:getCreature():getNameTextID(unit:getCount())) end
		return {
			cursor = cursor,
			text = { append = { "core.genrltxt.27" }, replaceStrings = names }, -- Cast %s on %s
			blockedText = { append = { "core.genrltxt.23" } },                  -- Select a target for the spell
			healthGainTextID = "vcmi.battleWindow.healValuePreview"
		}
	end
	return {
		cursor = cursor,
		text = { append = { "core.genrltxt.26" }, replaceStrings = { spellName } }, -- Cast %s
		healthGainTextID = "vcmi.battleWindow.healValuePreview"
	}
end

return Script
