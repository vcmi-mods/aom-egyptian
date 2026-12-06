-- Camel Fear (Camel Rider): horses fear camels. At the start of each round and after each move of the Camel Riders, adjacent enemy cavalry (kad mounted marker KAD_MOUNTED) get Attack -val until the next round.
-- No effect without kad-mechanics (the engine does not know KAD_MOUNTED). Written like the Greek adjacency bonus aomGreAura.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local function mounted(v)
	local ok, r = pcall(function() return v:hasBonuses({ type = "KAD_MOUNTED" }) end)
	return ok and r
end
local function apply(self, server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local st = "aomEgyCamelFear"
	for _, v in ipairs(G.around(battle, unit, function(v) return G.foe(battle, unit, v) and mounted(v) end)) do
		local fresh = not v:hasBonuses({ type = "AOM_EGY_FEARED" })      -- the battle log says it once per battle
		G.add(server, battle, v, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = -(self.val or 2), turns = 1, tag = st })
		if fresh then G.add(server, battle, v, { type = "AOM_EGY_FEARED", val = 1, hidden = true }) end
		if fresh then G.log(server, battle, 11, { G.name(v) }, { self.val or 2 }) end
	end
end
function Script:onBattleStart(server, battle, unit) apply(self, server, battle, unit) end
function Script:onRoundStart(server, battle, unit) apply(self, server, battle, unit) end
function Script:onAfterMove(server, battle, unit) apply(self, server, battle, unit) end
return Script
