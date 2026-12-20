-- Decay (Minions): at the start of each round, lose val% of current HP (at least 1).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local hp = math.max(1, math.floor(unit:getAvailableHealth() * (self.val or 10) / 100))
	G.anim(server, battle, { unit }, G.FX.rot, true)
	local nm = G.name(unit)      -- 2026-12-13 (QA14): take the name before the damage; refresh only in the real battle
	local d = G.hurt(server, battle, { { u = unit, hp = hp } })
	if G.real(server) then server:refreshBattleUnits(battle) end
	if d > 0 then G.log(server, battle, 8, { nm }, { d }) end
end
return Script
