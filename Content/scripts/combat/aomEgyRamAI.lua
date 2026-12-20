-- Wall-breaking AI (Scarab, Siege Tower; adapted from the Aztec Otomi version): modeled on the Norse portable ram's combat/aomNorRamAI.lua. The engine's battle AI cannot find a path to the enemy while the walls are intact,
-- so it keeps waiting and defending and never reaches the wall; therefore in a siege, on the attacking side, when not controlled by a human, at the start of each round it moves for the AI toward the nearest wall position it can ram (at most as many steps as its speed);
-- once at the wall, the AI casts the wall breaker itself on its turn (in the AI's simulation the spell is converted into damage to enemies, see spells/aomEgyRam.lua). The player's own units are unaffected.
local Base = require("battleEvent/battleEvent")
local Ram = require("spells/aomEgyRam")
local Script = setmetatable({}, {__index = Base})
Script.__index = Script

local R = setmetatable({ canAttackGate = true, canAttackTowers = true, canAttackKeep = true }, { __index = Ram })
local PARTS = { ENUM.WallPart.gate, ENUM.WallPart.belowGate, ENUM.WallPart.overGate, ENUM.WallPart.bottomWall, ENUM.WallPart.upperWall,
	ENUM.WallPart.bottomTower, ENUM.WallPart.upperTower, ENUM.WallPart.keep }

local function key(h) return h:getX() .. "," .. h:getY() end
local function goodSpot(battle, hex)
	for _, part in ipairs(PARTS) do
		if battle:isWallPartAttackable(part) and R:canHexAttackWallPart(battle, hex, part) then return true end
	end
	return false
end

function Script:onRoundStart(server, battle, unit, other)
	if not unit:isAlive() or not battle:hasFortifications() or unit:getSide() ~= ENUM.BattleSide.attacker then return end
	if GAME and GAME.playerIsHuman and GAME:playerIsHuman(battle:getUnitController(unit)) then return end
	if R:adjacentPart(battle, unit) ~= nil then return end      -- next to the wall: the battle AI casts Breach Strike itself in the ram's turn
	-- breadth-first walk over accessible hexes, up to the unit's speed
	local speed = math.max(1, unit:getMovementRange())      -- 2026-12-13 (QA14): hexes the unit can actually move this round (STACKS_SPEED ignores bind and the like)
	local start = unit:getPosition()
	local seen, frontier, goal = { [key(start)] = true }, { start }, nil
	for _ = 1, speed do
		local nextF = {}
		for _, h in ipairs(frontier) do
			for _, n in ipairs({ h:copyToEast(), h:copyToNorthEast(), h:copyToSouthEast(), h:copyToWest(), h:copyToNorthWest(), h:copyToSouthWest() }) do
				if n:isValid() and n:isAvailable() and not seen[key(n)] then
					seen[key(n)] = true
					if battle:isAccessibleForUnit(unit, n) then
						if goodSpot(battle, n) then goal = n break end
						table.insert(nextF, n)
					end
				end
			end
			if goal then break end
		end
		if goal then break end
		frontier = nextF
	end
	if goal == nil then      -- not reachable this round: step toward the nearest wall-side spot as the crow flies
		local best, bd = nil, 1e9
		for _, h in ipairs(frontier) do
			local d = math.abs(h:getX() - 9) + math.abs(h:getY() - 5) * 0.5
			if d < bd then best, bd = h, d end
		end
		goal = best
	end
	if goal ~= nil and key(goal) ~= key(start) then server:moveUnit(battle, unit, goal, false) end
end

-- Round 1: at the start of round 1 the engine only fires onBattleStart; onRoundStart fires from round 2 on, so this also runs once when the battle starts.
Script.onBattleStart = Script.onRoundStart
return Script
