-- Snakes of Plague of Serpents (attached by "leave" in spells/aomEgySummon.lua): at the start of each round the remaining rounds drop by one (the visible AOM_EGY_BURROW shows how many are left); at 0 they burrow back into the sand and leave.
-- The animation before leaving is not queued (no deferred); the unit is removed after it plays.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local left = (self.left or 1) - 1
	local mine = unit:getBonuses({ type = "BATTLE_EVENT_TRIGGER" }):filter(function(b) return b:getStacking() == "aomEgyBurrow" end)
	if mine:size() > 0 then server:removeUnitBonuses(battle, unit, mine) end
	G.drop(server, battle, unit, "AOM_EGY_BURROW")
	if left > 0 then
		G.add(server, battle, unit, { type = "BATTLE_EVENT_TRIGGER", subtype = "aom-egyptian:aomEgyBurrow", val = 1, hidden = true, stacking = "aomEgyBurrow", addInfo = { left = left } })
		G.add(server, battle, unit, { type = "AOM_EGY_BURROW", val = left })
		return
	end
	local nm = G.name(unit)
	G.anim(server, battle, { unit }, "aom/egy/fx/spSands.json", false)
	server:removeUnit(battle, unit)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 21, { nm }, {})
end
return Script
