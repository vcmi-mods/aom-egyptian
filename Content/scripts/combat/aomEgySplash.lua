-- Splash: after each active attack, other enemy stacks adjacent to the main target (not hit by this strike) take val% of this strike's damage.
-- Ra-Horus's sun disc (log 3), War Elephant's trample (log 4).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or payload.isCounter or (payload.attackIndex or 0) > 0 then return end
	local main = payload.targets and payload.targets[1]
	if not main or not main.unit or (main.damage or 0) <= 0 then return end
	local hit = {}
	for _, t in ipairs(payload.targets) do if t.unit then hit[t.unit:unitID()] = true end end
	local hp = math.max(1, math.floor(main.damage * (self.val or 30) / 100))
	local vs = G.within(battle, main.unit, 1, function(v) return battle:isHostile(unit, v) and not hit[v:unitID()] and not v:isInvincible() end)
	if #vs == 0 then return end
	G.anim(server, battle, vs, (self.log or 3) == 4 and G.FX.trample or G.FX.sun, true)
	local list = {}
	for _, v in ipairs(vs) do list[#list + 1] = { u = v, hp = hp } end
	local total = G.hurt(server, battle, list)
	if total > 0 then G.log(server, battle, self.log or 3, { G.name(unit) }, { #vs, total }) end
end
return Script
