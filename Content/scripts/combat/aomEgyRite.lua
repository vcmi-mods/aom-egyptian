-- Rite (Temple Priest): at the start of each round, heals the most injured (most HP lost) friendly living stack on the field by val HP per Priest (can resurrect dead individuals, up to the original count).
-- Priest Monument (AOM_EGY_MON_PRIEST, S8): healing +50%.
-- The original Priest heals at range and need not be adjacent to the ally; it does nothing when no friendly stack is injured.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() then return end
	local hp = unit:getCount() * (self.val or 4)
	if unit:hasBonuses({ type = "AOM_EGY_MON_PRIEST" }) then hp = math.floor(hp * 1.5) end
	if hp <= 0 then return end
	local best, lost = nil, 0
	for _, v in ipairs(battle:getUnitsIf(function(v) return G.ally(battle, unit, v) and v:isLiving() and not v:isTurret() end)) do
		local l = v:getBaseAmount() * v:getMaxHealth() - v:getAvailableHealth()
		if l > lost then best, lost = v, l end
	end
	if best == nil then return end
	-- 2026-12-13 (QA14): play the animation and write the battle log only if something was actually restored; refresh only in the real battle
	if (server:healUnit(battle, best, math.min(hp, lost), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent) or 0) <= 0 then return end
	G.anim(server, battle, { best }, G.FX.heal, true); if G.real(server) then server:refreshBattleUnits(battle) end
	G.log(server, battle, 5, { G.name(unit), G.name(best) }, {})
end
return Script
