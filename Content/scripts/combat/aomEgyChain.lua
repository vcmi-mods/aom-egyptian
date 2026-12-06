-- Chain Lightning (Son of Osiris): after shooting, lightning jumps from the target to another enemy stack within 3 hexes, then jumps once more, halving the damage each jump (val% is the first jump).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.ranged or payload.isCounter or (payload.attackIndex or 0) > 0 then return end
	local main = payload.targets and payload.targets[1]
	if not main or not main.unit or (main.damage or 0) <= 0 then return end
	local done, from, hp, list, us = { [main.unit:unitID()] = true }, main.unit, main.damage * (self.val or 50) / 100, {}, {}
	for jump = 1, (self.jumps or 2) do
		local best, bd = nil, 99
		for _, v in ipairs(G.within(battle, from, 3, function(v) return battle:isHostile(unit, v) and not done[v:unitID()] and not v:isInvincible() and not G.immune(v, "air") end)) do
			local d = G.dist(from, v)
			if d < bd then best, bd = v, d end
		end
		if best == nil or hp < 1 then break end
		done[best:unitID()] = true; list[#list + 1] = { u = best, hp = math.floor(hp) }; us[#us + 1] = best
		from, hp = best, hp / 2
	end
	if #list == 0 then return end
	G.anim(server, battle, us, G.FX.bolt, true)
	local total = G.hurt(server, battle, list)
	if total > 0 then G.log(server, battle, 6, { G.name(unit) }, { #list, total }) end
end
return Script
