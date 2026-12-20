-- Egyptian god power damage effect: the core damage plus a few extras (S7)
--   "filter" / "mass" (see aomEgyCommon)
--   "minKill": true   kills at least one unit per stack (Divine Bolt)
--   "row": true       target a hex and hit the enemies on that whole row (same horizontal line) (Withering Tide); "plant": n damage x n to plants (kad's KAD_PLANT)
--   "falloff": {1, 0.5, 0.2}  centered on the target hex, 0 / 1 / 2 hexes away take this much; "ally": 0.05 allies take only this much (Earthquake)
--   "walls": n        in sieges each wall section within 2 hexes takes n siege damage (Earthquake)
--   "meteor": n, "priority": k  n meteors, first hitting the k stacks with the most total HP, the rest falling in turn on enemy stacks; with "walls" every wall section is hit too (Meteor)
--   "stun": 1 / n    surviving enemies cannot retaliate this round; with n > 1 also Speed -n (Locust Swarm 1, Falcon Tornado 2)
local Base = require("spells/damage")
local Sac = require("spells/aomEgyCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function aimOf(aimPoint)
	for _, d in ipairs(aimPoint or {}) do
		if d.hex and d.hex:isValid() then return d.hex end
	end
	return nil
end
local function isPlant(u)
	local ok, v = pcall(function() return u:hasBonuses({ type = "KAD_PLANT" }) end)
	return ok and v
end

function Script:damageForTarget(targetIndex, mechanics, unit)
	local d = Base.damageForTarget(self, targetIndex, mechanics, unit)
	if self._mul and self._mul[unit:unitID()] then d = math.floor(d * self._mul[unit:unitID()]) end
	if self.plant and isPlant(unit) then d = d * self.plant end
	if self._boost and self._boost > 0 then d = math.floor(d * (100 + self._boost) / 100) end
	if self.minKill then d = math.max(d, unit:getFirstHPleft()) end
	return d
end
function Script:isValidTarget(mechanics, unit)
	if self.filter and not Sac.passes(self.filter, unit) then return false end
	return Base.isValidTarget(self, mechanics, unit)
end
function Script:transformTarget(mechanics, aimPoint, spellTarget)
	if self.mass then return Sac.massTarget(self, mechanics, self.mass) end
	local hex = aimOf(aimPoint)
	if (self.row or self.falloff) and hex then
		local battle, side, out = mechanics:getBattle(), mechanics:getCasterSide(), {}
		self._mul = {}
		for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and not u:isTurret() and Sac.passes(self.filter, u) end)) do
			local foe = u:getSide() ~= side
			if self.row then
				local hs, on = u:getHexes(), false
				for i = 1, hs:size() do if hs:at(i):getY() == hex:getY() then on = true end end
				if on and foe then out[#out + 1] = { unit = u, hex = u:getPosition() } end
			else
				local dist = Sac.unitDistance(u, hex:getX(), hex:getY())
				local f = self.falloff[dist + 1]
				if f then
					self._mul[u:unitID()] = f * (foe and 1 or (self.ally or 1))
					out[#out + 1] = { unit = u, hex = u:getPosition() }
				end
			end
		end
		self._aim = { hex:getX(), hex:getY() }
		return out
	end
	if self.meteor then      -- Meteor: meteor meteors, first hitting the priority stacks with the most total HP, the rest falling randomly on enemy stacks; each stack's damage = one meteor's damage × number of hits
		local battle, side, out = mechanics:getBattle(), mechanics:getCasterSide(), {}
		local foes = battle:getUnitsIf(function(u) return u:isAlive() and not u:isTurret() and u:getSide() ~= side and Sac.passes(self.filter, u) end)
		if #foes == 0 then return out end
		table.sort(foes, function(a, b) return a:getAvailableHealth() > b:getAvailableHealth() end)
		local hits = {}
		for i = 1, math.min(self.priority or 3, #foes) do hits[i] = 1 end
		local rest = self.meteor - math.min(self.priority or 3, #foes)
		for k = 1, rest do local i = (k - 1) % #foes + 1; hits[i] = (hits[i] or 0) + 1 end      -- Deterministic round-robin assignment (the AI simulation matches the real cast)
		self._mul = {}
		for i, u in ipairs(foes) do
			if (hits[i] or 0) > 0 then self._mul[u:unitID()] = hits[i]; out[#out + 1] = { unit = u, hex = u:getPosition() } end
		end
		self._aim = nil
		return out
	end
	self._mul = nil
	return Base.transformTarget(self, mechanics, aimPoint, spellTarget)
end
function Script:apply(mechanics, server, target)
	self._boost = Sac.prayBoost(mechanics, server)
	Base.apply(self, mechanics, server, target)
	self._boost = 0
	if self.stun and server:describeChanges() then      -- Locust Swarm, Falcon Tornado: surviving enemies cannot retaliate this round (Falcon Tornado also Speed -2)
		local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
		for _, d in ipairs(target) do
			local u = d.unit
			if u and u:isAlive() and not u:isTurret() and u:getSide() ~= side then
				server:addUnitBonus(battle, u, { type = "NO_RETALIATION", val = 0, sourceType = ENUM.BonusSource.spellEffect, sourceID = mechanics:getSpell():getJsonKey(), sourceSecondaryID = mechanics:getEffectLevel(),
					valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.nTurns, turns = 1 }, false)
				if self.stun > 1 then
					server:addUnitBonus(battle, u, { type = "STACKS_SPEED", val = -self.stun, sourceType = ENUM.BonusSource.spellEffect, sourceID = mechanics:getSpell():getJsonKey(), sourceSecondaryID = mechanics:getEffectLevel(),
						valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.nTurns, turns = 1 }, false)
				end
			end
		end
	end
	if self.walls and server:describeChanges() then
		local battle = mechanics:getBattle()
		if battle:getDefendedTown() ~= nil then
			for _, name in ipairs({ "keep", "bottomTower", "bottomWall", "belowGate", "overGate", "upperWall", "upperTower", "gate" }) do
				local p = ENUM.WallPart[name]
				if p ~= nil and battle:isWallPartAttackable(p) and (battle:getWallState(p) or 0) > 0 then
					local h = battle:wallPartToBattleHex(p)
					if h and h:isValid() and (self._aim == nil or Sac.distance(h:getX(), h:getY(), self._aim[1], self._aim[2]) <= 2) then server:catapultAttack(battle, nil, p, self.walls) end
				end
			end
		end
	end
end

--- Cursor and status bar text while choosing a target: engine default (checklist section 11, "hover while choosing a target")
--- Texts copy the engine defaults: on a unit "Cast X on Y" (core.genrltxt.27), when it cannot be cast "Select spell target" (23); on a hex "Cast X" (26); damage and healing estimates are appended as usual.
local HOVER_CURSOR = {
	["aom-egyptian:aomEgyLocust"] = { "aomEgyCursorStrike", "location" },
	["aom-egyptian:aomEgyTornado"] = { "aomEgyCursorStrike", "location" },
	["aom-shenzhou:aomRlGpTornado"] = { "aomEgyCursorStrike", "location" },
}
local baseDescribe = Script.describeTargetStep
function Script:describeTargetStep(mechanics, partialTarget, hoveredHex)
	local spell = mechanics:getSpell()
	local entry = HOVER_CURSOR[spell:getJsonKey()]
	if entry == nil or #partialTarget ~= 0 or hoveredHex == nil or not hoveredHex:isValid() or mechanics:isMassive() then
		if baseDescribe ~= nil then return baseDescribe(self, mechanics, partialTarget, hoveredHex) end
		return nil
	end
	local spellName = spell:getNameTextID()
	if entry[2] == "creature" then
		local battle = mechanics:getBattle()
		local unit = battle:getUnitByPos(hoveredHex, true) or battle:getUnitByPos(hoveredHex, false)
		local names = { spellName }
		if unit ~= nil then table.insert(names, unit:getCreature():getNameTextID(unit:getCount())) end
		return {
			cursor = entry[1],
			text = { append = { "core.genrltxt.27" }, replaceStrings = names },
			blockedText = { append = { "core.genrltxt.23" } },
			healthGainTextID = "vcmi.battleWindow.healValuePreview"
		}
	end
	return {
		cursor = entry[1],
		text = { append = { "core.genrltxt.26" }, replaceStrings = { spellName } },
		healthGainTextID = "vcmi.battleWindow.healValuePreview"
	}
end

return Script
