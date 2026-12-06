-- Quicksand Serpent (commander summon, S11, Yu 2026-11-30):
--   {Sand Ambush} its first attack gets no retaliation (BLOCKS_RETALIATION for the whole battle on entry, removed after the action of the first attack ends, recorded as AOM_EGY_AMBUSH_USED);
--   {Constrict} enemies bitten by it that survive get Speed -val this round (default 2).
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local USED = "AOM_EGY_AMBUSH_USED"
local function arm(server, battle, unit)
	if not unit:isAlive() or unit:hasBonuses({ type = USED }) or unit:hasBonuses({ type = "BLOCKS_RETALIATION" }) then return end
	G.add(server, battle, unit, { type = "BLOCKS_RETALIATION", val = 0, tag = "aomEgyAmbush" })
end
function Script:onBattleSetup(server, battle, unit) arm(server, battle, unit) end
function Script:onBattleStart(server, battle, unit) arm(server, battle, unit) end
function Script:onAfterAttack(server, battle, unit, other, payload)
	if (payload and payload.isCounter) or not G.real(server) then return end
	if not unit:hasBonuses({ type = USED }) then
		G.add(server, battle, unit, { type = USED, val = 1, hidden = true })      -- the retaliation check comes after this event: the block is taken off when the action ends
	end
	local hit = {}
	for _, t in ipairs((payload and payload.targets) or {}) do
		local v = t.unit
		if v and v:isAlive() and not v:isGhost() and battle:isHostile(unit, v) then
			G.add(server, battle, v, { type = "STACKS_SPEED", val = -(self.val or 2), turns = 1, tag = "aomEgyCoil" })
			G.log(server, battle, 27, { G.name(v) }, { self.val or 2 })
			hit[#hit + 1] = v
		end
	end
	if #hit > 0 then G.anim(server, battle, hit, "aom/egy/fx/spSands.json", true); server:refreshBattleUnits(battle) end      -- sand swirls round the bitten
end
function Script:onActionFinished(server, battle, unit, other)
	if unit:hasBonuses({ type = USED }) and unit:hasBonuses({ type = "BLOCKS_RETALIATION" }) and G.real(server) then G.drop(server, battle, unit, "BLOCKS_RETALIATION") end
end
return Script
