-- Extra damage: after attacking, every enemy stack that was hit takes an additional val% of this damage.
--   once = true: only adds it on the first active attack of each battle (the pounce of the three Anubite forms)
--   every = n: adds it on every n-th active attack (the venom tail of the three Scorpion Man forms: the third attack is the stinger)
--   spell: when adding it, also casts this spell on the living targets hit (venom tail: strong poison aomEgyVenom, losing twice as much per round as normal poison, with twice the cap)
--   log: battle log line (1 pounce, 2 venom tail)
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED, COUNT = "AOM_EGY_POUNCE_USED", "AOM_EGY_STING_COUNT"
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or not payload.targets or payload.isCounter or (payload.attackIndex or 0) > 0 then return end
	if self.once then
		if unit:hasBonuses({ type = USED }) then return end
		G.add(server, battle, unit, { type = USED, val = 1, hidden = true })
	end
	if self.every then
		local n = unit:getBonusesValue({ type = COUNT }) + 1
		G.drop(server, battle, unit, COUNT)
		if n < self.every then G.add(server, battle, unit, { type = COUNT, val = n, hidden = true }); return end
	end
	local hits = {}
	for _, t in ipairs(payload.targets) do
		local u = t.unit
		if G.foe(battle, unit, u) and (t.damage or 0) > 0 and not u:isInvincible() then
			hits[#hits + 1] = { u = u, hp = math.max(1, math.floor(t.damage * (self.val or 30) / 100)) }
		end
	end
	if #hits == 0 then return end
	local us, kills = {}, false
	for _, h in ipairs(hits) do us[#us + 1] = h.u; if h.hp >= h.u:getAvailableHealth() then kills = true end end
	G.anim(server, battle, us, self.every and G.FX.sting or G.FX.hit, not kills)
	local total = G.hurt(server, battle, hits)
	if total > 0 then G.log(server, battle, self.log or 1, { G.name(unit) }, { total }) end
	if self.spell and G.real(server) then
		local sp = LIBRARY:getSpellByName(self.spell)
		local alive = {}
		for _, h in ipairs(hits) do if h.u:isAlive() and h.u:isLiving() then alive[#alive + 1] = h.u end end
		if sp ~= nil and #alive > 0 then server:castSpell(battle, unit, sp, alive, 0) end
	end
end
return Script
