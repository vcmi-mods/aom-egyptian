-- Buhen Stele: a patch of the engine's spells/catapult (appended to the patches of core:catapult in scripts.json, the same way as the Aztec wall guard).
-- While the defending side has a living stack with AOM_EGY_WALLGUARD (given by the Buhen Stele at the start of the battle, see combat/aomEgyRelic.lua),
-- siege shots fired by stacks can not damage the walls or the gate and are wasted; the hero's Earthquake (mass cast) is not affected.
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local GUARD = "AOM_EGY_WALLGUARD"

local function guarded(battle, side)
	local ok, list = pcall(function()
		return battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() ~= side and u:hasBonuses({ type = GUARD }) end)
	end)
	return ok and #list > 0 and list[1] or nil
end

function Script:apply(mechanics, server, target)
	local attacker = mechanics:getUnitCaster()
	if attacker ~= nil and not mechanics:isMassive() then
		if guarded(mechanics:getBattle(), attacker:getSide()) ~= nil then
			server:appendLog(mechanics:getBattle(), { append = { "core.bonus." .. GUARD .. ".description.100001" },
				replaceStrings = { attacker:getCreature():getNameTextID(attacker:getCount()) } })
			return
		end
	end
	return Base.apply(self, mechanics, server, target)
end

return Script
