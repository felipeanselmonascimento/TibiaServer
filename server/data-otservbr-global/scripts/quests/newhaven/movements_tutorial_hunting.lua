-- Dica de caca: dispara uma vez, quando o jogador cruza o portao em direcao aos
-- goblins. `sendTutorial(3)` e a mesma pagina que o oficial abre ali.

local tutorial = MoveEvent()

function tutorial.onStepIn(creature, item, position, fromPosition)
	local player = creature and creature:getPlayer()
	if not player then
		return true
	end

	if player:getStorageValue(Storage.Quest.U15_12.Newhaven.TutorialHunting) > 0 then
		player:sendTutorial(3)
		player:setStorageValue(Storage.Quest.U15_12.Newhaven.TutorialHunting, -1)
	end

	return true
end

tutorial:type("stepin")
tutorial:position(Position(32561, 32485, 7))
tutorial:position(Position(32562, 32485, 7))
tutorial:register()
