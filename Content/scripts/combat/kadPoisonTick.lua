local Base = require("battleEvent/battleEvent")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

--- Poison that worsens each round, shared by Poison to the Bone (Tears of Ashan), Venom (Egyptian), Corrosive Cloud and Mold Growth (Swarm) and Plague Strike (Death Valley).
--- Each mod carries its own copy; the copies must be identical.
--- The engine's own poison worsening only knows the original poison spell, hence this script. When the spell is cast it first gives a maximum health penalty,
--- then worsens by step% at the start of each round, capped at this bonus's val; when it expires or is dispelled everything is removed and maximum health returns.
---
--- All poisons that lower maximum health share the stacking group kadPoisonHealth; the engine only counts the strongest of them, so different poisons do not add up.
--- The script cannot see an overridden bonus (the engine filters by stacking group before handing bonuses to the script), so the progress is kept in this trigger's now:
---   its own bonus is visible: remove it and replace it with the worsened one;
---   overridden by another poison: add another, worsened bonus (only the strongest of the group counts, the old one stays and expires together with this trigger).
--- When the stronger poison expires, this one carries on from its own progress. Old bonuses revealed by a dispel are removed by kad-mechanics'
--- spells/kadDispelPoison and combat/kadPoisonClean.
---
--- Parameters:
---   spell     full spell name (with the mod prefix)
---   stacking  stacking group (kadPoisonHealth)
---   step      how much it worsens each round (%)
---   grow      how much step grows with each worsening, 0 if omitted
---   start     value when first cast, equal to step if omitted
---   now       current value tracked by the script itself, do not set it in the config
---   level     spell level recorded on the replacement bonus, 0 if omitted
---   icon      icon of the original maximum health bonus, omit if none
---   clamp     when true, clamps the remaining health of the first unit to the new cap (all Swarm toxins work this way)

function Script:onRoundStart(server, battle, unit, other, payload)
	if not unit:isAlive() or unit:isGhost() or unit:isInvincible() then return end

	local spell = self.spell
	local triggers = unit:getBonuses({type = "BATTLE_EVENT_TRIGGER"}):filter(function(b)
		return b:getSource() == ENUM.BonusSource.spellEffect and b:getSourceID() == spell
			and string.find(b:getSubtype() or "", "kadPoisonTick", 1, true) ~= nil
	end)
	if triggers:size() == 0 then return end
	local trigger = triggers:getBonus(1)
	local turns = trigger:getTurnsRemain()
	if turns <= 0 then return end

	local function group()
		return unit:getBonuses({type = "STACK_HEALTH"}):filter(function(b) return b:getStacking() == self.stacking end)
	end
	local function own()
		return group():filter(function(b)
			return b:getSource() == ENUM.BonusSource.spellEffect and b:getSourceID() == spell
		end)
	end
	-- None of the group is left: the maximum health penalty was removed by another effect, do not add it back
	if group():size() == 0 then return end

	local mine = own()
	local visible = mine:size() > 0
	local step = self.step or 10
	local shown = visible and mine:getBonus(1):getVal() or 0
	-- If poisoned again while overridden, the one shown may be the new, weaker one: use the recorded progress
	local current = visible and math.min(shown, -(self.now or 0)) or -(self.now or self.start or step)
	local nextValue = math.min(current, math.max(current - step, -(self.val or 0)))
	if visible and nextValue == shown and mine:getBonus(1):getTurnsRemain() >= turns then return end

	local oldHealth = unit:getMaxHealth()
	for _ = 1, 40 do
		if mine:size() == 0 then break end
		server:removeUnitBonuses(battle, unit, mine)
		mine = own()
	end
	server:addUnitBonus(battle, unit, {
		type = "STACK_HEALTH", valueType = "PERCENT_TO_ALL", val = nextValue,
		duration = "N_TURNS", turns = turns, stacking = self.stacking, icon = self.icon,
		sourceType = "SPELL_EFFECT", sourceID = spell, sourceSecondaryID = self.level or 0
	}, true)

	if nextValue < current then
		local subtype = trigger:getSubtype()
		server:removeUnitBonuses(battle, unit, triggers)
		server:addUnitBonus(battle, unit, {
			type = "BATTLE_EVENT_TRIGGER", subtype = subtype, val = self.val, hidden = true,
			duration = "N_TURNS", turns = turns,
			sourceType = "SPELL_EFFECT", sourceID = spell, sourceSecondaryID = self.level or 0,
			addInfo = {
				spell = spell, stacking = self.stacking, step = step + (self.grow or 0), grow = self.grow,
				start = self.start, now = -nextValue, level = self.level, icon = self.icon, clamp = self.clamp
			}
		}, true)
	end

	if self.clamp then
		local excess = unit:getFirstHPleft() - unit:getMaxHealth()
		if excess > 0 then
			local state = unit:copy()
			state:damage(excess)
			server:changeUnit(battle, state, -excess)
		end
	end

	-- During AI simulation (describeChanges is false) no animation and no log; no message either when another poison overrides this one and the cap did not change
	if server.describeChanges and not server:describeChanges() then return end
	local lost = oldHealth - unit:getMaxHealth()
	if lost > 0 then
		server:showBattleAnimation(battle, { { unit = unit } }, "SP11_", "POISON", 1.0, true)
		local count = unit:getCount()
		server:appendLog(battle, {
			append         = { count == 1 and "core.genrltxt.561" or "core.genrltxt.562" },
			replaceStrings = { unit:getCreature():getNameTextID(count) },
			replaceNumbers = { lost }
		})
	end
end

return Script
