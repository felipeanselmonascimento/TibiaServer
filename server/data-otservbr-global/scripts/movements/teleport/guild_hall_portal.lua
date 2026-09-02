-- Portal 4x4 do salao da guild (itens 49916..49931, x 32203..32206 / y 32282..32285
-- no z6): pisar em qualquer um dos 16 SQMs sobe para o mirante do z5.
-- Os tiles sao "bank" no appearances e nao tem unpass, por isso stepin e nao acao.
local destination = Position(32210, 32240, 5)

local area = {
	fromPos = { x = 32203, y = 32282, z = 6 },
	toPos = { x = 32206, y = 32285, z = 6 },
}

local guildHallPortal = MoveEvent()

function guildHallPortal.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	player:teleportTo(destination)
	position:sendMagicEffect(CONST_ME_TELEPORT)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

for x = area.fromPos.x, area.toPos.x do
	for y = area.fromPos.y, area.toPos.y do
		guildHallPortal:position({ x = x, y = y, z = area.fromPos.z })
	end
end

guildHallPortal:type("stepin")
guildHallPortal:register()

-- Volta: o tile do mirante (item 44027, "top"/avoid — tambem andavel) desce para
-- logo ABAIXO do bloco 4x4, senao o jogador cairia em cima do portal de subida e
-- voltaria na hora.
local guildHallPortalBack = MoveEvent()

function guildHallPortalBack.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local backDestination = Position(32204, 32286, 6)
	player:teleportTo(backDestination)
	position:sendMagicEffect(CONST_ME_TELEPORT)
	backDestination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

guildHallPortalBack:type("stepin")
guildHallPortalBack:position({ x = 32210, y = 32242, z = 5 })
guildHallPortalBack:register()
