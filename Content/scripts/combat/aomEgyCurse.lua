-- Curse of the Mummy: enemy living units killed by Mummies (not summoned, undead or mechanical): val% of the dead HP becomes Minions joining this side (summoned, gone after battle; merged into the stack already summoned on the field).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local MINION, STORE = "aom-egyptian:aomEgyMinion", "AOM_EGY_CURSEHP"
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.targets then return end
	local gain = 0
	for _, t in ipairs(payload.targets) do
		local v = t.unit
		if v and battle:isHostile(unit, v) and (t.killed or 0) > 0 and v:isLiving() and not v:copy():isSummoned() then
			gain = gain + t.killed * v:getMaxHealth() * (self.val or 20) / 100
		end
	end
	if gain > 0 then
		local cur = unit:getBonusesValue({ type = STORE })
		G.drop(server, battle, unit, STORE)
		G.add(server, battle, unit, { type = STORE, val = math.floor(cur + gain), hidden = true })
	end
end
function Script:onActionFinished(server, battle, unit, actor)
	local have = unit:getBonusesValue({ type = STORE })
	if have <= 0 or not unit:isAlive() then return end
	local c = LIBRARY:getCreatureByName(MINION)
	if c == nil then return end
	local n = math.floor(have / c:getMaxHealth())
	if n < 1 then return end
	G.drop(server, battle, unit, STORE)
	if have - n * c:getMaxHealth() > 0 then G.add(server, battle, unit, { type = STORE, val = have - n * c:getMaxHealth(), hidden = true }) end
	local side = unit:getSide()
	local old = battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side and u:getCreature():getJsonKey() == MINION and u:copy():isSummoned() end)
	local pos, count = nil, n
	if #old > 0 then pos, count = old[1]:getPosition(), n + old[1]:getCount(); server:removeUnit(battle, old[1])
	else pos = battle:getAvailableHex(c, side); if not pos or not pos:isValid() then return end end
	server:addUnit(battle, { count = count, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then G.anim(server, battle, { u }, G.FX.minion, true) end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 7, { G.name(unit), c:getNameTextID(n) }, { n })
end
return Script
