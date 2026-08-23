-- O altar de vocacao da Newhaven: pisou aqui, escolhe a classe.
--
-- A janela e do nosso client (modules/game_vocationselection, opcode 117), com a
-- arte e o layout do client oficial. O crystalserver, de onde veio o resto do
-- port, manda um `sendTutorial(2)` e fica 60 segundos esperando a vocacao mudar
-- — mas nada NAQUELE datapack troca a vocacao, entao o jogador ficava parado no
-- altar, sem classe e sem kit. Aqui quem fecha o ciclo e o
-- creaturescripts_vocation_opcode.lua, que recebe a escolha e aplica.

local selectVocation = MoveEvent()

function selectVocation.onStepIn(creature, item, position, fromPosition)
	local player = creature and creature:getPlayer()
	if not player then
		return true
	end

	player:teleportTo(Newhaven.vocationPosition)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

	if player:getVocation():getBaseId() == VOCATION.BASE_ID.NONE then
		NewhavenOpenVocationWindow(player)
	else
		Newhaven.giveStarterItems(player)
	end

	-- Os marcadores oficiais da ilha, para o jogador achar loja/banco/barca sem
	-- perguntar. Sao os mesmos do datapack do crystalserver.
	player:addMapMark(Position(32554, 32507, 7), MAPMARK_BAG, "Avriel's Shop")
	player:addMapMark(Position(32570, 32503, 7), MAPMARK_STAR, "Spells")
	player:addMapMark(Position(32553, 32497, 7), MAPMARK_FLAG, "Ferry House")
	player:addMapMark(Position(32567, 32490, 7), MAPMARK_DOLLAR, "Bank")
	player:addMapMark(Position(32595, 32458, 7), MAPMARK_SWORD, "Corrupted Mines")
	player:addMapMark(Position(32526, 32430, 7), MAPMARK_SWORD, "Muglex Clan Camp")

	player:setStorageValue(Storage.Quest.U15_12.Newhaven.Citizen, 1)
	player:setStorageValue(Storage.Quest.U15_12.Newhaven.TutorialHunting, 1)
	player:setStorageValue(Storage.Quest.U15_12.Newhaven.LootTheCorruptor, 1)

	return true
end

selectVocation:type("stepin")
selectVocation:position(Position(32538, 32514, 7))
selectVocation:register()
