-- !carpet (estilo RubinOT): empurra o tapete (item móvel) que está debaixo do
-- jogador um sqm na direção em que o personagem está olhando — decorar casa
-- sem precisar sair de cima do tapete.

local carpet = TalkAction("!carpet")

function carpet.onSay(player, words, param)
	if player:getExhaustion("carpet-move") > 0 then
		return true
	end
	player:setExhaustion("carpet-move", 1)

	local playerPos = player:getPosition()
	local tile = Tile(playerPos)
	if not tile then
		return true
	end

	-- o item móvel mais em cima da pilha (um item sólido não dividiria o tile
	-- com o jogador, então o que sobra é tapete/decoração de chão)
	local carpetItem
	local items = tile:getItems()
	if items then
		for _, item in ipairs(items) do
			if item:getType():isMovable() then
				carpetItem = item
			end
		end
	end

	if not carpetItem then
		player:sendCancelMessage("There is no carpet below you.")
		return true
	end

	-- getPosition() devolve uma cópia; getNextPosition muta no lugar
	local toPos = player:getPosition()
	toPos:getNextPosition(player:getDirection())
	local toTile = Tile(toPos)
	if not toTile or not carpetItem:moveTo(toPos) then
		player:sendCancelMessage("Sorry, not possible.")
		return true
	end

	playerPos:sendMagicEffect(CONST_ME_POFF)
	return true
end

carpet:groupType("normal")
carpet:register()
