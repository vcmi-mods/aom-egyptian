-- Beasts of Set (Pharaoh's Guard): at the start of round 1, summons a stack of Beasts of Set (summoned, gone after battle).
--   The kind depends on the battlefield terrain (hidden marker AOM_EGY_TERRAIN, put on the Pharaoh's Guards with terrain limiters: 1 water and swamp, 2 grass, 3 dirt and snow, 4 rough, subterranean and lava, none = desert and other terrains)
--   and on the number of Pharaoh's Guards on this side (big beasts from big guards up): water Crocodile / Hippo; grass Gazelle / Rhino; dirt and snow Giraffe / Rhino; rough, subterranean and lava Baboon / Elephant; desert etc. Hyena / Elephant.
--   Count = total HP of friendly Pharaoh's Guards × val% ÷ beast HP (at least 1); if the leading hero's patron god is Set (AOM_EGY_GOD_SET), another +50%.
--   Both the small and the big beast are computed, and the one with the higher value (aiValue × count) is taken (S16 audit: the gap at exactly big units).
--   Set's Pact (AOM_EGY_SET_PACT on the hero): value +25% and one tier up (Hyena, Gazelle, Baboon and Giraffe → Rhino, Crocodile → Hippo, Rhino and Hippo → Elephant), count converted by value; Elephants don't go up further, count +25% instead.
--   Several Pharaoh's Guard stacks on one side summon only once (by the lowest-ID stack).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local P = "aom-egyptian:"
local SMALL = { [1] = "aomEgyCrocodileOfSet", [2] = "aomEgyGazelleOfSet", [3] = "aomEgyGiraffeOfSet", [4] = "aomEgyBaboonOfSet", [0] = "aomEgyHyenaOfSet" }
local BIG = { [1] = "aomEgyHippoOfSet", [2] = "aomEgyRhinoOfSet", [3] = "aomEgyRhinoOfSet", [4] = "aomEgyElephantOfSet", [0] = "aomEgyElephantOfSet" }
local UP = { aomEgyHyenaOfSet = "aomEgyRhinoOfSet", aomEgyGazelleOfSet = "aomEgyRhinoOfSet", aomEgyBaboonOfSet = "aomEgyRhinoOfSet", aomEgyGiraffeOfSet = "aomEgyRhinoOfSet", aomEgyCrocodileOfSet = "aomEgyHippoOfSet", aomEgyRhinoOfSet = "aomEgyElephantOfSet", aomEgyHippoOfSet = "aomEgyElephantOfSet" }
local DONE = "AOM_EGY_BEASTS_DONE"
function Script:onRoundStart(server, battle, unit)
	if not unit:isAlive() or unit:isGhost() or unit:hasBonuses({ type = DONE }) then return end
	local side, key = unit:getSide(), unit:getCreature():getJsonKey()
	local guards = battle:getUnitsIf(function(u) return u:isAlive() and not u:isGhost() and u:getSide() == side and u:getCreature():getJsonKey() == key end)
	for _, u in ipairs(guards) do if u:unitID() < unit:unitID() then return end end
	local n, hp = 0, 0
	for _, u in ipairs(guards) do n = n + u:getCount(); hp = hp + u:getAvailableHealth(); G.add(server, battle, u, { type = DONE, val = 1, hidden = true }) end
	local terr = unit:getBonusesValue({ type = "AOM_EGY_TERRAIN" })      -- The Pharaoh's Guard's own is AOM_EGY_TERRAIN; what Set heroes pass to the whole army is AOM_EGY_TERRAIN_HERO (bonuses of the same type add up, and out of range no beast is found)
	if SMALL[terr] == nil then terr = 0 end
	local pct = (self.val or 50) * (unit:hasBonuses({ type = "AOM_EGY_GOD_SET" }) and 1.5 or 1)
	local c, count, best = nil, 0, -1
	for _, id in ipairs({ SMALL[terr], BIG[terr] }) do
		local x = LIBRARY:getCreatureByName(P .. id)
		if x then
			local k = math.floor(hp * pct / 100 / x:getMaxHealth())
			if k > 0 and k * x:getAIValue() > best then c, count, best = x, k, k * x:getAIValue() end
		end
	end
	if c == nil then c, count = LIBRARY:getCreatureByName(P .. SMALL[terr]), 1; if c == nil then return end; best = c:getAIValue() end      -- At least one small beast when short of one
	if unit:hasBonuses({ type = "AOM_EGY_SET_PACT" }) then
		local key2 = c:getJsonKey():gsub("^.*:", "")
		local up = UP[key2] and LIBRARY:getCreatureByName(P .. UP[key2])
		if up then count = math.max(1, math.floor(best * 1.25 / up:getAIValue())); c = up else count = math.floor(count * 1.25) end
	end
	local pos = battle:getAvailableHex(c, side)
	if not pos or not pos:isValid() then return end
	server:addUnit(battle, { count = count, type = c, side = side, position = pos, summoned = true })
	local u = battle:getUnitByPos(pos, true)
	if u then G.anim(server, battle, { u }, G.FX.beasts, true) end
	server:refreshBattleUnits(battle)
	G.log(server, battle, 9, { G.name(unit), c:getNameTextID(count) }, { count })
end
-- Round 1: at the start of round 1 the engine only fires onBattleStart; onRoundStart fires from round 2 on, so this also runs once when the battle starts.
Script.onBattleStart = Script.onRoundStart
return Script
