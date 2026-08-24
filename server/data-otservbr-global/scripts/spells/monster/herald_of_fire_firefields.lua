-- Herald of Fire (Targuna, missao Burning Heat): telegraph + fire fields.
-- Portado do crystalserver (herald_of_fire_firefields.lua), com duas adaptacoes:
--  - a grade deles era hardcoded na arena DELES (z15); aqui e RELATIVA ao boss
--    (5x5, um ponto a cada 2 sqm), entao funciona na nossa arena do Crimson
--    Court (z14) ou onde o boss estiver;
--  - o efeito de telegraph deles (53557) nao existe no nosso appearances
--    (efeitos vao ate 407) — usamos CONST_ME_FIREAREA.
local FIRE_FIELD_ID = 2118
local FIRE_FIELD_IDS = { 2118, 2119, 2120 }
local TELEGRAPH_DELAY = 1500 -- ms entre o aviso e o campo nascer

local function spawnField(pos)
	local tile = Tile(pos)
	if not tile then
		return
	end
	-- refresh: remove o campo anterior antes de criar o novo
	for _, id in ipairs(FIRE_FIELD_IDS) do
		local old = tile:getItemById(id)
		if old then
			old:remove()
		end
	end
	local field = Game.createItem(FIRE_FIELD_ID, 1, pos)
	if field then
		field:decay()
	end
end

local spell = Spell("instant")

function spell.onCastSpell(creature, var)
	local c = creature:getPosition()
	for dx = -4, 4, 2 do
		for dy = -4, 4, 2 do
			local pos = Position(c.x + dx, c.y + dy, c.z)
			local tile = Tile(pos)
			if tile and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) then
				pos:sendMagicEffect(CONST_ME_FIREAREA)
				addEvent(spawnField, TELEGRAPH_DELAY, pos)
			end
		end
	end
	return true
end

spell:name("heraldoffirefields")
spell:words("###targunaheraldfields")
spell:needLearn(true)
spell:isSelfTarget(true)
spell:cooldown(8000)
spell:register()
