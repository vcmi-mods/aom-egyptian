-- Battle effects of the Plans of the Great Pyramid pieces. addInfo.mode:
--   buhen  Buhen Stele: when a siege battle starts, every own stack gets AOM_EGY_WALLGUARD for val rounds; meanwhile the siege shots of enemy stacks can not damage the walls or the gate (spells/aomEgyWallGuard.lua).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local GUARD = "AOM_EGY_WALLGUARD"

function Script:onBattleStart(server, battle, unit)
	if self.mode ~= "buhen" then return end
	if not unit:isAlive() or unit:isTurret() or not battle:hasFortifications() or unit:getSide() ~= ENUM.BattleSide.defender then return end
	if unit:hasBonuses({ type = GUARD }) then return end
	local n = self.val or 2
	G.add(server, battle, unit, { type = GUARD, val = n, turns = n, hidden = true })
	local first = true      -- Write the battle log line only once: the stack with the lowest id
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == unit:getSide() and not u:isTurret() end)) do
		if u:unitID() < unit:unitID() then first = false end
	end
	if first and G.real(server) then
		server:appendLog(battle, { append = { "core.bonus." .. GUARD .. ".description.100002" }, replaceNumbers = { n } })
	end
	server:refreshBattleUnits(battle)
end

return Script
