-- Gate of the Afterlife (grail spell, S11): when cast, each friendly stack (except summoned units, clones, war machines and arrow towers) gets this trigger and the hidden marker AOM_EGY_AFTERLIFE (val = revive percentage).
--   The first time in this battle the whole stack dies, it is revived in place, count = the stack's count at battle start × val% (at least 1); revived units stay in the army (permanent revival).
--   After reviving, Attack and Defense +2 until the end of battle; each stack revives only once (AOM_EGY_AFTERLIFE_USED). If it dies again, Judgement and Son of Osiris apply as usual.
local Base = require("battleEvent/battleEvent")
local G = require("aom-egyptian:combat/aomEgyLib")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local MARK, USED = "AOM_EGY_AFTERLIFE", "AOM_EGY_AFTERLIFE_USED"
function Script:onDeath(server, battle, unit, other)
	if unit:isAlive() or unit:isGhost() or unit:isClone() or unit:hasBonuses({ type = USED }) or not unit:hasBonuses({ type = MARK }) then return end
	if not G.real(server) then return end
	local pct = math.min(100, math.max(1, unit:getBonusesValue({ type = MARK })))
	local n = math.max(1, math.floor(unit:getBaseAmount() * pct / 100))
	G.add(server, battle, unit, { type = USED, val = 1, hidden = true })
	server:healUnit(battle, unit, n * unit:getMaxHealth(), ENUM.HealLevel.resurrect, ENUM.HealPower.permanent)
	if not unit:isAlive() then return end
	G.add(server, battle, unit, { type = "PRIMARY_SKILL", subtype = "primarySkill.attack", val = 2, tag = "aomEgyAfterlifeAtk" })
	G.add(server, battle, unit, { type = "PRIMARY_SKILL", subtype = "primarySkill.defence", val = 2, tag = "aomEgyAfterlifeDef" })
	G.anim(server, battle, { unit }, G.FX.osiris, true)
	server:refreshBattleUnits(battle)
	G.log(server, battle, 24, { G.name(unit) }, { unit:getCount() })
end
return Script
