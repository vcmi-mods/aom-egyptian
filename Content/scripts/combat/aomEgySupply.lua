-- Caravan Supply (commander, caravan leader Harkhuf, S11, Yu 2026-11-30):
--   At the start of each round, refills the ammunition of the friendly shooter stack with the least ammo left (adds SHOTS like an Ammo Cart, restoring every arrow fired) and restores val% of the stack's HP.
--   Ammo left = total SHOTS - shots fired; shots fired are tracked by this script itself: at battle start every friendly shooter stack gets a val=0 copy of this trigger, which records AOM_EGY_SHOTS_USED for every shot (including ranged retaliation).
--   When no shooter has fired yet, it instead heals the shooter stack with the largest proportion of HP lost.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED = "AOM_EGY_SHOTS_USED"
local function shooters(battle, side)
	return battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and u:isShooter() and not u:isTurret() end)
end

function Script:onBattleStart(server, battle, unit)
	if (self.val or 0) <= 0 or not G.real(server) then return end
	for _, u in ipairs(shooters(battle, unit:getSide())) do
		if not u:hasBonuses({ type = "AOM_EGY_SUPPLY_TRACK" }) then
			G.add(server, battle, u, { type = "AOM_EGY_SUPPLY_TRACK", val = 1, hidden = true })
			server:addUnitBonus(battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aom-egyptian:aomEgySupply", val = 0, hidden = true, duration = ENUM.BonusDuration.oneBattle,
				valueType = ENUM.BonusValueType.baseNumber, sourceType = ENUM.BonusSource.other, sourceID = "aomEgySupplyTrack", stacking = "aomEgySupplyTrack" }, false)
		end
	end
end

-- Bookkeeping: only recorded on the val=0 copy of the trigger
function Script:onAfterAttack(server, battle, unit, other, payload)
	if (self.val or 0) ~= 0 or not payload or not payload.ranged or not G.real(server) then return end
	local n = unit:getBonusesValue({ type = USED }) + 1      -- The engine only keeps one copy of an identical bonus: read the old value and replace it with the new total
	G.drop(server, battle, unit, USED)
	G.add(server, battle, unit, { type = USED, val = n, hidden = true })
end

function Script:onRoundStart(server, battle, unit)
	if (self.val or 0) <= 0 or not unit:isAlive() or unit:isGhost() or not G.real(server) then return end
	local best, low, hurt, worst = nil, nil, nil, 2
	for _, u in ipairs(shooters(battle, unit:getSide())) do
		if not u:copy():isSummoned() then
			local used = u:getBonusesValue({ type = USED })
			if used > 0 then
				local left = u:getBonusesValue({ type = "SHOTS" }) - used
				if low == nil or left < low then low = left; best = u end
			end
			local full = u:getBaseAmount() * u:getMaxHealth()
			local r = full > 0 and u:getAvailableHealth() / full or 1
			if r < worst then worst = r; hurt = u end
		end
	end
	local t = best or hurt
	if t == nil then return end
	local refill = best and best:getBonusesValue({ type = USED }) or 0
	if refill > 0 then
		local k = t:getBonusesValue({ type = "AOM_EGY_AMMO_N" }) + 1   -- Each supply uses a different source, so it is not treated as the same bonus as the previous supply
		G.drop(server, battle, t, "AOM_EGY_AMMO_N")
		G.add(server, battle, t, { type = "AOM_EGY_AMMO_N", val = k, hidden = true })
		G.add(server, battle, t, { type = "SHOTS", val = refill, hidden = true, tag = "aomEgyAmmo" .. k })
		G.drop(server, battle, t, USED)
	end
	local hp = math.max(1, math.floor(t:getBaseAmount() * t:getMaxHealth() * self.val / 100))
	server:healUnit(battle, t, hp, ENUM.HealLevel.heal, ENUM.HealPower.permanent)
	G.anim(server, battle, { t }, G.FX.heal, true)
	server:refreshBattleUnits(battle)
	if refill > 0 then G.log(server, battle, 26, { G.name(t) }, { refill }) else G.log(server, battle, 28, { G.name(t) }, {}) end
end
return Script
