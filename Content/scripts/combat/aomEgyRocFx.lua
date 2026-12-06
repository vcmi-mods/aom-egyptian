-- Roc attack effects (decided in S3, S5 was visuals only, added by Yu 2026-11-30): the Roc beats its wings and casts; after a melee hit an effect appears on the target, damage unchanged.
--   Roc fx 1 falling boulders, Sandstorm Roc fx 2 hot sandstorm, Oracle Roc fx 3 djinn fire (addInfo.fx). Not on retaliation.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local FX = { [1] = "aom/egy/fx/stRocBoulder.json", [2] = "aom/egy/fx/stRocSand.json", [3] = "aom/egy/fx/stRocFire.json" }
function Script:onAfterAttack(server, battle, unit, other, payload)
	if not payload or payload.isCounter or (payload.attackIndex or 0) > 0 then return end
	if not G.real(server) then return end
	local fx = FX[self.fx or 1]
	local hit = {}
	for _, t in ipairs(payload.targets or {}) do if t.unit and t.unit:isAlive() then hit[#hit + 1] = t.unit end end
	if #hit == 0 then return end
	G.anim(server, battle, hit, fx, true)
	server:refreshBattleUnits(battle)
end
return Script
