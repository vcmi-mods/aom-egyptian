-- Shared part of the Egyptian god power spells (S7, adapted from the Greek version).
--   Patron affinity: the casting hero's patron god (hidden AOM_EGY_GOD, inherited by the whole army: 1 Ra, 2 Isis, 3 Set) is in the effect's "gods" list.
--     Damage, healing and summoning +25% come from the hero specialty's SPECIFIC_SPELL_DAMAGE; statuses lasting one more round come from here.
local M = {}

local function own(battle, side)
	return battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side end)
end
local function maxOf(units, t)
	local v = 0
	for _, u in ipairs(units) do v = math.max(v, u:getBonusesValue({ type = t })) end
	return v
end
M.own, M.maxOf = own, maxOf

function M.sideMax(battle, side, t) return maxOf(own(battle, side), t) end

function M.favoured(effect, mechanics)
	if not mechanics:getHeroCaster() or not effect.gods then return false end
	local g = maxOf(own(mechanics:getBattle(), mechanics:getCasterSide()), "AOM_EGY_GOD")
	for _, want in ipairs(effect.gods) do
		if want == g then return true end
	end
	return false
end

--- Monument to the Gods (S8): when the casting hero's side has the hidden AOM_EGY_MON_GODS, round-based god powers last 1 more round (stacks with patron affinity)
function M.monTurns(mechanics)
	if not mechanics:getHeroCaster() then return 0 end
	return maxOf(own(mechanics:getBattle(), mechanics:getCasterSide()), "AOM_EGY_MON_GODS") > 0 and 1 or 0
end

--- Egypt has no "Lasting Miracles": the hook stays, miracles don't get extra rounds
function M.relicLevel(battle, side) return 0 end
function M.relicExtra(battle, side, earth) return 0 end

local LIVING_NOT = { "NON_LIVING", "MECHANICAL", "UNDEAD", "SIEGE_WEAPON" }
function M.passes(filter, unit)
	if filter == nil then return not unit:hasBonuses({ type = "SIEGE_WEAPON" }) end
	if filter == "living" then
		for _, t in ipairs(LIVING_NOT) do if unit:hasBonuses({ type = t }) then return false end end
		return true
	elseif filter == "notFlying" then
		return not unit:hasBonuses({ type = "FLYING" }) and not unit:hasBonuses({ type = "SIEGE_WEAPON" })
	elseif filter == "notSeventh" then      -- S14: not on commanders either (Earth Monster and Butterfly Purge are nearly instant kills)
		return unit:creatureLevel() < 7 and not unit:hasBonuses({ type = "SIEGE_WEAPON" }) and not unit:isTurret() and not unit:isCommander()
	elseif filter == "turret" then      -- Plague spreading: arrow towers in a siege
		return unit:isTurret()
	elseif filter == "human" then      -- Bronze: human and myth units (excluding war machines); the pig transformation does not target hero units
		return not unit:hasBonuses({ type = "SIEGE_WEAPON" }) and not unit:isTurret()
	elseif filter == "pig" then
		return unit:creatureLevel() < 7 and not unit:isCommander() and not unit:isTurret() and not unit:hasBonuses({ type = "SIEGE_WEAPON" })
			and not unit:hasBonuses({ type = "AOM_EGY_HERO" }) and not unit:hasBonuses({ type = "AOM_EGY_PIG_BACK" })
	elseif filter == "big" then      -- Night of the Eclipse: units of level 3 and above (myth units)
		return unit:creatureLevel() >= 3 and not unit:hasBonuses({ type = "SIEGE_WEAPON" }) and not unit:isTurret()
	elseif filter == "man" then      -- Demigod: friendly level 1 and 2 units (human units and consecrated forms), excluding summoned units and clones
		return unit:creatureLevel() <= 2 and not unit:isTurret() and not unit:hasBonuses({ type = "SIEGE_WEAPON" }) and not unit:isClone() and not unit:copy():isSummoned()
			and not unit:hasBonuses({ type = "AOM_EGY_MYTH" })
	elseif filter == "sleepable" then      -- S14: Coyote Lullaby (hypnosis-type control): not on mind-immune stacks, commanders or war machines
		return not unit:hasBonuses({ type = "MIND_IMMUNITY" }) and not unit:isCommander() and not unit:hasBonuses({ type = "SIEGE_WEAPON" }) and not unit:isTurret()
	end
	return true
end
function M.massTarget(effect, mechanics, which)
	local battle, side, out = mechanics:getBattle(), mechanics:getCasterSide(), {}
	for _, u in ipairs(battle:getUnitsIf(function(u)
		if not u:isAlive() then return false end
		if which == "own" and u:getSide() ~= side then return false end
		if which == "enemy" and u:getSide() == side then return false end
		return M.passes(effect.filter, u) and effect:isValidTarget(mechanics, u) and effect:isReceptive(mechanics, u)
	end)) do
		out[#out + 1] = { unit = u, hex = u:getPosition() }
	end
	return out
end

--- steps between two hexes (same algorithm as the engine's BattleHex::getDistance)
function M.distance(x1, y1, x2, y2)
	local a1, a2 = x1 + math.floor(y1 / 2), x2 + math.floor(y2 / 2)
	local dx, dy = a2 - a1, y2 - y1
	if (dx >= 0 and dy >= 0) or (dx < 0 and dy < 0) then return math.max(math.abs(dx), math.abs(dy)) end
	return math.abs(dx) + math.abs(dy)
end
function M.unitDistance(u, x, y)
	local p = u:getPosition()
	local best = M.distance(p:getX(), p:getY(), x, y)
	if u:getCreature():isDoubleWide() then
		local q = u:getSide() == ENUM.BattleSide.attacker and p:copyToWest() or p:copyToEast()
		if q:isValid() then best = math.min(best, M.distance(q:getX(), q:getY(), x, y)) end
	end
	return best
end
--- Egypt has no temple prayer: the hook stays, returns 0
function M.prayBoost(mechanics, server) return 0 end
function M.real(server) return not server.describeChanges or server:describeChanges() end
--- The hidden CHANGECHANCE_BOOST from Prediction (changechanceskill) (raise in percent 20/50/100, 0 if not installed) scales the chance proportionally, up to 100 (S14, like h6Lib.chance)
function M.boosted(unit, base)
	local ok, v = pcall(function() return unit:getBonusesValue({ type = "CHANGECHANCE_BOOST" }) end)
	if not ok or type(v) ~= "number" or v < 0 then v = 0 end
	return math.min(100, math.floor((base or 0) * (100 + v) / 100))
end

return M
