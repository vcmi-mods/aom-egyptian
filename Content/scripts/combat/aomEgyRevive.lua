-- Son of Osiris (Pharaoh's Guard): when the whole stack dies, it revives once as Sons of Osiris, count = total HP of the original stack × val% ÷ Son of Osiris HP (at least 1).
-- Judgement Expert (AOM_EGY_JUDGE_LV 3): if the revived stack dies again, it can revive once more (AOM_EGY_REVIVED counts the times).
-- Grail Gate of Eternity (AOM_EGY_GRAIL, S8): unlimited revivals.
-- Requires the Pharaoh Monument built in town (AOM_EGY_MON_PHARAOH on the hero or the unit). No revival if the count is short of one (S16 audit: no minimum). The revived stack is summoned and leaves after battle.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local OSIRIS = "aom-egyptian:aomEgySonOfOsiris"
-- Never add units in the middle of attack resolution (checklist: the mobile version crashes, Norse Einheriar round 597): on death only record how many to revive, and add them after this action ends (onActionFinished).
local PENDING = {}
local function key(battle, unit) return unit:unitID() end
function Script:onAfterAttacked(server, battle, unit, attacker, payload)
	if unit:isAlive() or unit:isClone() then return end
	if unit:hasBonuses({ type = "AOM_EGY_AFTERLIFE" }) and not unit:hasBonuses({ type = "AOM_EGY_AFTERLIFE_USED" }) then return end      -- Gate of the Afterlife takes over first (grail spell, aomEgyAfterlife.lua)
	local again = unit:getBonusesValue({ type = "AOM_EGY_REVIVED" })      -- Judgement Expert: a revived Son of Osiris that dies again can revive once more
	local grail = unit:hasBonuses({ type = "AOM_EGY_GRAIL" })
	if unit:copy():isSummoned() and not grail and not (again == 1 and unit:getBonusesValue({ type = "AOM_EGY_JUDGE_LV" }) >= 3) then return end
	if not unit:hasBonuses({ type = "AOM_EGY_MON_PHARAOH" }) then return end
	local c = LIBRARY:getCreatureByName(OSIRIS)
	if c == nil then return end
	local raw = math.floor(unit:getBaseAmount() * unit:getMaxHealth() * (self.val or 50) / 100 / c:getMaxHealth())
	if raw < 1 then return end      -- No minimum: no revival when short of one
	PENDING[key(battle, unit)] = { count = raw, side = unit:getSide(), again = again, grail = grail }
end
function Script:onActionFinished(server, battle, unit, other)
	local k = key(battle, unit); local p = PENDING[k]
	if p == nil then return end
	PENDING[k] = nil
	local c = LIBRARY:getCreatureByName(OSIRIS)
	local pos = battle:getAvailableHex(c, p.side)
	if not pos or not pos:isValid() then return end
	server:addUnit(battle, { count = p.count, type = c, side = p.side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then
		G.anim(server, battle, { u }, G.FX.osiris, true)
		G.add(server, battle, u, { type = "AOM_EGY_REVIVED", val = p.again + 1, hidden = true })
		if p.again == 0 or p.grail then G.add(server, battle, u, { type = "BATTLE_EVENT_TRIGGER", subtype = "aom-egyptian:aomEgyRevive", val = self.val or 50, hidden = true, stacking = "aomEgyRevive" }) end
	end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 10, { c:getNameTextID(p.count) }, { p.count })
end
return Script
