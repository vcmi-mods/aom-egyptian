-- Lord of Beasts (Set's specialty): at the start of round 1, summons a stack of Beasts of Set (summoned, gone after battle). The hero's bonus passes to the whole army; the lowest-ID stack of this side summons once.
--   The kind depends on the battlefield terrain (AOM_EGY_TERRAIN_HERO, same values as the Pharaoh's Guard's AOM_EGY_TERRAIN): waterside Crocodile, grass Hyena, everything else (desert, rough etc.) Hyena; from hero level 10 the big beasts (Hippo, Rhino, Elephant).
--   Count = hero level (AOM_EGY_HEROLV) × val HP ÷ beast HP (at least 1); with Set's Pact (AOM_EGY_SET_PACT) the beast goes up one tier.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local P = "aom-egyptian:"
local SMALL = { [1] = "aomEgyCrocodileOfSet", [2] = "aomEgyHyenaOfSet", [0] = "aomEgyHyenaOfSet" }
local BIG = { [1] = "aomEgyHippoOfSet", [2] = "aomEgyRhinoOfSet", [0] = "aomEgyElephantOfSet" }
local UP = { aomEgyHyenaOfSet = "aomEgyRhinoOfSet", aomEgyCrocodileOfSet = "aomEgyHippoOfSet", aomEgyRhinoOfSet = "aomEgyElephantOfSet", aomEgyHippoOfSet = "aomEgyElephantOfSet" }
local DONE = "AOM_EGY_SETLORD_DONE"
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or unit:hasBonuses({ type = DONE }) or not G.leader(battle, unit) then return end
	local side = unit:getSide()
	for _, u in ipairs(battle:getUnitsIf(function(u) return u:isAlive() and u:getSide() == side end)) do G.add(server, battle, u, { type = DONE, val = 1, hidden = true }) end
	local lv = math.max(1, unit:getBonusesValue({ type = "AOM_EGY_HEROLV" }))
	local terr = unit:getBonusesValue({ type = "AOM_EGY_TERRAIN_HERO" })      -- The Pharaoh's Guard's own is AOM_EGY_TERRAIN; what Set heroes pass to the whole army is AOM_EGY_TERRAIN_HERO (bonuses of the same type add up, and out of range no beast is found)
	if terr ~= 1 and terr ~= 2 then terr = 0 end
	local id = (lv >= (self.big or 10)) and BIG[terr] or SMALL[terr]
	if unit:hasBonuses({ type = "AOM_EGY_SET_PACT" }) then id = UP[id] or id end
	local c = LIBRARY:getCreatureByName(P .. id)
	if c == nil then return end
	local count = math.max(1, math.floor(lv * (self.val or 40) / c:getMaxHealth()))
	local pos = battle:getAvailableHex(c, side)
	if not pos or not pos:isValid() then return end
	server:addUnit(battle, { count = count, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then G.anim(server, battle, { u }, G.FX.beasts, true) end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 12, { c:getNameTextID(count) }, { count })
end
-- Round 1: at the start of round 1 the engine only fires onBattleStart; onRoundStart fires from round 2 on, so this also runs once when the battle starts.
Script.onBattleStart = Script.onRoundStart
return Script
