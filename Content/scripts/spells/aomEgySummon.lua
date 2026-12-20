-- Egyptian god power summon effect: the core summon plus five extras (adapted from the Aztec version)
--   "pool": ["creature", ...] each cast summons one of them at random (Great Hunt); otherwise "id" is summoned
--   "once": true summoned only once per battle (Nidhogg): cannot be cast again once we have summoned this creature (alive or dead)
--   "minCount": n summon at least n (Nidhogg: at least one, more with higher power)
--   "animation": animation  an entry animation played on the summoned stack (the original god power entry effect)
local Base = require("spells/summon")
local Sac = require("spells/aomEgyCommon")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:summonedCreatureAmount(mechanics)
	local n = self:rawAmount(mechanics)
	if self._boost and self._boost > 0 then n = math.floor(n * (100 + self._boost) / 100) end
	return n
end
function Script:rawAmount(mechanics)
	return math.max(self.minCount or 0, Base.summonedCreatureAmount(self, mechanics))
end

local function already(self, mechanics)
	local battle, side, key = mechanics:getBattle(), mechanics:getCasterSide(), LIBRARY:getCreatureByName(self.id):getJsonKey()
	return #battle:getUnitsIf(function(u) return u:getSide() == side and u:getCreature():getJsonKey() == key end) > 0
end

function Script:applicableGeneral(mechanics, problem)
	if (self.once and already(self, mechanics)) then
		problem:addStandard(mechanics, ENUM.SpellCastProblem.noAppropriateTarget)
		return false
	end
	return Base.applicableGeneral(self, mechanics, problem)
end

--   "leave": n  the summoned stack leaves after n rounds (Plague of Serpents: snakes burrow back into the sand; combat/aomEgyBurrow), one more round with patron affinity
local function burrow(self, mechanics, server, id)
	if not self.leave or not server:describeChanges() then return end
	local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
	local key = LIBRARY:getCreatureByName(id):getJsonKey()
	local left = self.leave + (Sac.favoured(self, mechanics) and 1 or 0) + Sac.monTurns(mechanics)
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and u:getCreature():getJsonKey() == key
		and not u:hasBonuses({ type = "AOM_EGY_BURROW" }) end)) do      -- Only for units newly summoned this time (those already on the field keep their own round count)
		local old = u:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b) return b:getStacking() == "aomEgyBurrow" end)
		if old:size() > 0 then server:removeUnitBonuses(battle, u, old) end
		server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aom-egyptian:aomEgyBurrow", val = 1, hidden = true, stacking = "aomEgyBurrow",
			sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber, duration = ENUM.BonusDuration.oneBattle, addInfo = { left = left } }, false)
		local mark = u:getBonuses({ type = "AOM_EGY_BURROW" }); if mark:size() > 0 then server:removeUnitBonuses(battle, u, mark) end
		server:addUnitBonus(battle, u, { type = "AOM_EGY_BURROW", val = left, sourceType = ENUM.BonusSource.other, valueType = ENUM.BonusValueType.baseNumber,
			duration = ENUM.BonusDuration.oneBattle }, false)
	end
end
local function appear(self, mechanics, server, id)
	if not self.animation or not server:describeChanges() then return end
	local battle, side = mechanics:getBattle(), mechanics:getCasterSide()
	local key = LIBRARY:getCreatureByName(id):getJsonKey()
	local list = {}
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and u:getCreature():getJsonKey() == key end)) do
		table.insert(list, { unit = u })
	end
	if #list > 0 then server:showBattleAnimation(battle, list, self.animation, "", 1.0, true) server:refreshBattleUnits(battle) end
end

function Script:apply(mechanics, server, target)
	self._boost = Sac.prayBoost(mechanics, server)
	if self.pool and #self.pool > 0 then
		local default = self.id
		self.id = self.pool[server:rngInt(1, #self.pool)]
		if self.id ~= default then
			-- the hex the engine picked for the default creature may not fit another one (one-hex vs two-hex), so search again
			target = Base.transformTarget(self, mechanics, {}, {})
		end
		Base.apply(self, mechanics, server, target)
		appear(self, mechanics, server, self.id)
		self.id = default
		return
	end
	Base.apply(self, mechanics, server, target)
	burrow(self, mechanics, server, self.id)
	appear(self, mechanics, server, self.id)
end

return Script
